package fu.tripsense.tripservice.expense.service;

import fu.tripsense.tripservice.client.UserPublicProfileClient;
import fu.tripsense.tripservice.enums.TripStatus;
import fu.tripsense.tripservice.exception.*;
import fu.tripsense.tripservice.expense.dto.ExpenseCollaborationDtos.*;
import fu.tripsense.tripservice.expense.dto.TripExpenseCommentEvent;
import fu.tripsense.tripservice.expense.entity.*;
import fu.tripsense.tripservice.expense.enums.ExpenseVisibility;
import fu.tripsense.tripservice.expense.repository.*;
import fu.tripsense.tripservice.service.CollaborationRealtime;
import java.time.Instant;
import java.util.*;
import lombok.RequiredArgsConstructor;
import org.springframework.data.domain.*;
import org.springframework.data.jpa.domain.Specification;
import org.springframework.data.redis.core.StringRedisTemplate;
import org.springframework.data.redis.core.script.DefaultRedisScript;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.transaction.support.TransactionTemplate;

@Service
@RequiredArgsConstructor
public class ExpenseCommentService {
  private final ExpenseLedgerService ledgerService;
  private final TripExpenseCommentRepository comments;
  private final TripExpenseRepository expenses;
  private final UserPublicProfileClient profiles;
  private final CollaborationRealtime realtime;
  private final StringRedisTemplate redis;
  private final TransactionTemplate transactionTemplate;

  private static final DefaultRedisScript<Long> RATE_LIMIT = new DefaultRedisScript<>(
      "local n=redis.call('INCR',KEYS[1]); if n==1 then redis.call('EXPIRE',KEYS[1],60) end; return n", Long.class);

  public CommentPage list(UUID userId, UUID tripId, UUID expenseId, String cursor, int limit) {
    ledgerService.requireTripAccess(userId, tripId);
    requireSharedExpense(tripId, expenseId, false);
    ExpenseRequestSupport.Cursor after = ExpenseRequestSupport.parse(cursor);
    int size = Math.min(Math.max(limit, 1), 50);
    Specification<TripExpenseComment> spec = (root, query, cb) -> {
      var predicate = cb.and(cb.equal(root.get("tripId"), tripId), expenseId == null
          ? cb.isNull(root.get("expenseId")) : cb.equal(root.get("expenseId"), expenseId));
      if (after != null) predicate = cb.and(predicate, cb.or(cb.greaterThan(root.get("createdAt"), after.time()),
          cb.and(cb.equal(root.get("createdAt"), after.time()), cb.greaterThan(root.get("id"), after.id()))));
      return predicate;
    };
    List<TripExpenseComment> rows = comments.findAll(spec, PageRequest.of(0, size + 1, Sort.by("createdAt", "id"))).getContent();
    List<TripExpenseComment> page = rows.subList(0, Math.min(size, rows.size()));
    String next = rows.size() > size ? ExpenseRequestSupport.cursor(page.getLast().getCreatedAt(), page.getLast().getId()) : null;
    // Profile I/O is outside the financial transaction and its row locks.
    return new CommentPage(hydrate(userId, tripId, page), next);
  }

  public CommentDto create(UUID userId, UUID tripId, UUID expenseId, CreateCommentRequest request) {
    UUID id = transactionTemplate.execute(status -> {
      var access = ledgerService.requireTripWriteAccess(userId, tripId);
      String content = clean(request.content());
      String hash = ExpenseRequestSupport.hash(String.valueOf(expenseId) + "\n" + content);
      Optional<TripExpenseComment> duplicate = comments.findByTripIdAndAuthorUserIdAndClientRequestId(tripId, userId, request.clientRequestId());
      if (duplicate.isPresent()) {
        if (!duplicate.get().getRequestHash().equals(hash)) throw new ConflictException("IDEMPOTENCY_KEY_REUSED", "Request key was already used");
        requireSharedExpense(tripId, expenseId, false);
        return duplicate.get().getId();
      }
      requireWritable(access.trip().getStatus(), access.tripArchived());
      requireSharedExpense(tripId, expenseId, true);
      rateLimit(userId, tripId);
      TripExpenseComment comment = comments.saveAndFlush(TripExpenseComment.builder()
          .id(UUID.randomUUID()).tripId(tripId).expenseId(expenseId).authorUserId(userId)
          .clientRequestId(request.clientRequestId()).requestHash(hash).content(content).createdAt(Instant.now()).build());
      audit(userId, tripId, comment.getId(), "COMMENT_CREATED");
      realtime.publishExpenseCommentAfterCommit(TripExpenseCommentEvent.changed(tripId, expenseId, comment.getId(), "CREATED"));
      return comment.getId();
    });
    return hydrate(userId, tripId, List.of(requireComment(tripId, id))).getFirst();
  }

  public CommentDto update(UUID userId, UUID tripId, UUID commentId, UpdateCommentRequest request) {
    transactionTemplate.executeWithoutResult(status -> {
      var access = ledgerService.requireTripWriteAccess(userId, tripId);
      requireWritable(access.trip().getStatus(), access.tripArchived());
      TripExpenseComment comment = requireComment(tripId, commentId);
      requireSharedExpense(tripId, comment.getExpenseId(), true);
      if (!userId.equals(comment.getAuthorUserId())) throw new ForbiddenException("EXPENSE_FORBIDDEN", "Only the author can edit a comment");
      checkVersion(comment, request.version());
      if (comment.getDeletedAt() != null) throw new NotFoundException("COMMENT_NOT_FOUND", "Comment not found");
      rateLimit(userId, tripId);
      comment.setContent(clean(request.content()));
      comment.setEditedAt(Instant.now());
      comments.saveAndFlush(comment);
      audit(userId, tripId, commentId, "COMMENT_UPDATED");
      realtime.publishExpenseCommentAfterCommit(TripExpenseCommentEvent.changed(tripId, comment.getExpenseId(), commentId, "UPDATED"));
    });
    return hydrate(userId, tripId, List.of(requireComment(tripId, commentId))).getFirst();
  }

  public void delete(UUID userId, UUID tripId, UUID commentId, Long version) {
    transactionTemplate.executeWithoutResult(status -> {
      var access = ledgerService.requireTripWriteAccess(userId, tripId);
      requireWritable(access.trip().getStatus(), access.tripArchived());
      TripExpenseComment comment = requireComment(tripId, commentId);
      requireSharedExpense(tripId, comment.getExpenseId(), true);
      if (!access.isOwner() && !userId.equals(comment.getAuthorUserId())) throw new ForbiddenException("EXPENSE_FORBIDDEN", "Not allowed to delete this comment");
      checkVersion(comment, version);
      if (comment.getDeletedAt() != null) return;
      comment.setContent(null);
      comment.setDeletedAt(Instant.now());
      comment.setDeletedByUserId(userId);
      comments.saveAndFlush(comment);
      audit(userId, tripId, commentId, "COMMENT_DELETED");
      realtime.publishExpenseCommentAfterCommit(TripExpenseCommentEvent.changed(tripId, comment.getExpenseId(), commentId, "DELETED"));
    });
  }

  private List<CommentDto> hydrate(UUID userId, UUID tripId, List<TripExpenseComment> rows) {
    var access = ledgerService.requireTripAccess(userId, tripId);
    var authors = profiles.fetchPublicProfiles(rows.stream().map(TripExpenseComment::getAuthorUserId).distinct().toList());
    Set<UUID> deletedParents = new HashSet<>();
    expenses.findAllById(rows.stream().map(TripExpenseComment::getExpenseId).filter(Objects::nonNull).distinct().toList())
        .stream().filter(e -> e.getDeletedAt() != null).forEach(e -> deletedParents.add(e.getId()));
    return rows.stream().map(c -> {
      var profile = authors.get(c.getAuthorUserId());
      boolean deleted = c.getDeletedAt() != null;
      boolean writable = !access.tripArchived() && !deleted && !deletedParents.contains(c.getExpenseId());
      return new CommentDto(c.getId(), c.getExpenseId(), new Author(c.getAuthorUserId(),
          profile != null && profile.displayName() != null && !profile.displayName().isBlank() ? profile.displayName() : "Member",
          profile != null ? profile.avatarUrl() : null), deleted ? null : c.getContent(), c.getVersion(), deleted,
          c.getCreatedAt(), c.getEditedAt(), writable && userId.equals(c.getAuthorUserId()),
          writable && (access.isOwner() || userId.equals(c.getAuthorUserId())));
    }).toList();
  }

  private TripExpenseComment requireComment(UUID tripId, UUID id) {
    return comments.findByIdAndTripId(id, tripId).orElseThrow(() -> new NotFoundException("COMMENT_NOT_FOUND", "Comment not found"));
  }

  private void requireSharedExpense(UUID tripId, UUID expenseId, boolean writable) {
    if (expenseId == null) return;
    var expense = expenses.findByIdAndTripId(expenseId, tripId)
        .filter(e -> e.getVisibility() == ExpenseVisibility.GROUP)
        .orElseThrow(() -> new NotFoundException("EXPENSE_NOT_FOUND", "Expense not found"));
    if (writable && expense.getDeletedAt() != null) throw new ConflictException("LEDGER_READ_ONLY", "Deleted expense discussion is read-only");
  }

  private static void requireWritable(TripStatus status, boolean archived) {
    if (archived || status == TripStatus.ARCHIVED) throw new ConflictException("LEDGER_READ_ONLY", "Archived discussion is read-only");
  }
  private static String clean(String value) {
    String result = value == null ? "" : value.strip();
    if (result.isEmpty() || result.length() > 1000) throw new ValidationException("COMMENT_INVALID_INPUT", "Comment must contain 1 to 1000 characters");
    return result;
  }
  private static void checkVersion(TripExpenseComment comment, Long version) {
    if (version == null || !version.equals(comment.getVersion())) throw new ConflictException("COMMENT_VERSION_CONFLICT", "Comment has changed");
  }
  private void rateLimit(UUID userId, UUID tripId) {
    Long count;
    try { count = redis.execute(RATE_LIMIT, List.of("expense-comment-rate:" + userId + ":" + tripId)); }
    catch (RuntimeException unavailable) {
      throw new TripServiceException("COMMENT_TEMPORARILY_UNAVAILABLE", "Please retry commenting shortly", HttpStatus.SERVICE_UNAVAILABLE);
    }
    if (count == null || count > 10) throw new TripServiceException("COMMENT_RATE_LIMITED", "Please wait before commenting again", HttpStatus.TOO_MANY_REQUESTS);
  }
  private void audit(UUID userId, UUID tripId, UUID commentId, String action) {
    ledgerService.recordAudit(tripId, userId, action, "COMMENT", commentId, false, Map.of());
  }
}
