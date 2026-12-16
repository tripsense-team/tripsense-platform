package fu.tripsense.tripservice.service.impl;

import fu.tripsense.tripservice.client.TripInvitationEmailClient;
import fu.tripsense.tripservice.client.UserPublicProfileClient;
import fu.tripsense.tripservice.client.UserPublicProfileClient.PublicProfileSummary;
import fu.tripsense.tripservice.dto.request.InviteTripMemberRequest;
import fu.tripsense.tripservice.dto.request.UpdateMemberRoleRequest;
import fu.tripsense.tripservice.dto.response.TripCollaborationSummaryResponse;
import fu.tripsense.tripservice.dto.response.TripInvitationPreviewResponse;
import fu.tripsense.tripservice.dto.response.TripInvitationResponse;
import fu.tripsense.tripservice.dto.response.TripMemberResponse;
import fu.tripsense.tripservice.entity.Trip;
import fu.tripsense.tripservice.entity.TripInvitation;
import fu.tripsense.tripservice.entity.TripMember;
import fu.tripsense.tripservice.enums.CollaborationChangeType;
import fu.tripsense.tripservice.enums.TripInvitationStatus;
import fu.tripsense.tripservice.enums.TripMemberRole;
import fu.tripsense.tripservice.enums.TripStatus;
import fu.tripsense.tripservice.exception.ConflictException;
import fu.tripsense.tripservice.exception.ForbiddenException;
import fu.tripsense.tripservice.exception.NotFoundException;
import fu.tripsense.tripservice.exception.ValidationException;
import fu.tripsense.tripservice.expense.service.ExpenseLedgerService;
import fu.tripsense.tripservice.repository.TripInvitationRepository;
import fu.tripsense.tripservice.repository.TripMemberRepository;
import fu.tripsense.tripservice.repository.TripRepository;
import fu.tripsense.tripservice.service.CollaborationChangeService;
import fu.tripsense.tripservice.service.TripCollaborationService;
import java.time.Instant;
import java.time.temporal.ChronoUnit;
import java.util.*;
import lombok.extern.slf4j.Slf4j;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.cache.annotation.CacheEvict;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
@Slf4j
public class TripCollaborationServiceImpl implements TripCollaborationService {

  private static final int INVITATION_EXPIRY_DAYS = 7;

  private final TripRepository tripRepository;
  private final TripMemberRepository tripMemberRepository;
  private final TripInvitationRepository tripInvitationRepository;
  private final CollaborationChangeService collaborationChangeService;
  private final TripInvitationEmailClient invitationEmailClient;
  private final UserPublicProfileClient userPublicProfileClient;
  private final ExpenseLedgerService expenseLedgerService;

  public TripCollaborationServiceImpl(
      TripRepository tripRepository,
      TripMemberRepository tripMemberRepository,
      TripInvitationRepository tripInvitationRepository,
      CollaborationChangeService collaborationChangeService,
      TripInvitationEmailClient invitationEmailClient) {
    this(
        tripRepository,
        tripMemberRepository,
        tripInvitationRepository,
        collaborationChangeService,
        invitationEmailClient,
        null,
        null);
  }

  public TripCollaborationServiceImpl(
      TripRepository tripRepository,
      TripMemberRepository tripMemberRepository,
      TripInvitationRepository tripInvitationRepository,
      CollaborationChangeService collaborationChangeService,
      TripInvitationEmailClient invitationEmailClient,
      UserPublicProfileClient userPublicProfileClient) {
    this(
        tripRepository,
        tripMemberRepository,
        tripInvitationRepository,
        collaborationChangeService,
        invitationEmailClient,
        userPublicProfileClient,
        null);
  }

  @Autowired
  public TripCollaborationServiceImpl(
      TripRepository tripRepository,
      TripMemberRepository tripMemberRepository,
      TripInvitationRepository tripInvitationRepository,
      CollaborationChangeService collaborationChangeService,
      TripInvitationEmailClient invitationEmailClient,
      UserPublicProfileClient userPublicProfileClient,
      ExpenseLedgerService expenseLedgerService) {
    this.tripRepository = tripRepository;
    this.tripMemberRepository = tripMemberRepository;
    this.tripInvitationRepository = tripInvitationRepository;
    this.collaborationChangeService = collaborationChangeService;
    this.invitationEmailClient = invitationEmailClient;
    this.userPublicProfileClient = userPublicProfileClient;
    this.expenseLedgerService = expenseLedgerService;
  }

  @Override
  @Transactional(readOnly = true)
  public TripInvitationPreviewResponse previewInvitation(String token) {
    TripInvitation invitation =
        tripInvitationRepository
            .findByInvitationToken(token)
            .orElseThrow(
                () -> new NotFoundException("INVITATION_NOT_FOUND", "Invitation not found"));
    TripInvitationStatus status = invitation.getStatus();
    if (status == TripInvitationStatus.PENDING
        && invitation.getExpiresAt().isBefore(Instant.now())) {
      status = TripInvitationStatus.EXPIRED;
    }
    return new TripInvitationPreviewResponse(
        invitation.getTrip().getName(),
        invitation.getInviteeEmail(),
        invitation.getRole(),
        status,
        invitation.getExpiresAt());
  }

  @Override
  @Transactional
  public TripInvitationResponse inviteMember(
      UUID userId, UUID tripId, InviteTripMemberRequest request) {
    if (request.role() == TripMemberRole.OWNER) {
      throw new ValidationException("INVALID_ROLE", "Cannot invite a member with OWNER role");
    }

    Trip trip = getActiveTrip(tripId);
    ensureCanInvite(userId, trip);

    String email = request.email().trim().toLowerCase();

    // Check active pending invite
    Optional<TripInvitation> existingInvite =
        tripInvitationRepository.findByTripIdAndInviteeEmailAndStatus(
            tripId, email, TripInvitationStatus.PENDING);
    if (existingInvite.isPresent()) {
      if (existingInvite.get().getExpiresAt().isAfter(Instant.now())) {
        TripInvitation pendingInvitation = existingInvite.get();
        invitationEmailClient.sendInvitation(trip, pendingInvitation);
        log.info(
            "Resent trip invitation {} for email {} to trip {}",
            pendingInvitation.getId(),
            email,
            tripId);
        return toInvitationResponse(pendingInvitation, trip);
      } else {
        // Expire previous invite
        existingInvite.get().setStatus(TripInvitationStatus.EXPIRED);
        tripInvitationRepository.save(existingInvite.get());
      }
    }

    TripInvitation invitation =
        TripInvitation.builder()
            .trip(trip)
            .inviterUserId(userId)
            .inviteeEmail(email)
            .role(request.role() != null ? request.role() : TripMemberRole.EDITOR)
            .status(TripInvitationStatus.PENDING)
            .invitationToken(UUID.randomUUID().toString().replace("-", ""))
            .message(request.message() != null ? request.message().trim() : null)
            .expiresAt(Instant.now().plus(INVITATION_EXPIRY_DAYS, ChronoUnit.DAYS))
            .build();

    TripInvitation saved = tripInvitationRepository.save(invitation);
    invitationEmailClient.sendInvitation(trip, saved);
    log.info("Created trip invitation {} for email {} to trip {}", saved.getId(), email, tripId);

    return toInvitationResponse(saved, trip);
  }

  @Override
  @Transactional(readOnly = true)
  public List<TripInvitationResponse> getTripInvitations(UUID userId, UUID tripId) {
    Trip trip = getActiveTrip(tripId);
    ensureHasReadAccess(userId, trip);

    return tripInvitationRepository.findByTripId(tripId).stream()
        .map(inv -> toInvitationResponse(inv, trip))
        .toList();
  }

  @Override
  @Transactional(readOnly = true)
  public List<TripInvitationResponse> getMyPendingInvitations(UUID userId, String userEmail) {
    Instant now = Instant.now();
    Set<TripInvitation> result = new HashSet<>();

    if (userId != null) {
      result.addAll(
          tripInvitationRepository.findByInviteeUserIdAndStatus(
              userId, TripInvitationStatus.PENDING));
    }
    if (userEmail != null && !userEmail.isBlank()) {
      result.addAll(
          tripInvitationRepository.findByInviteeEmailAndStatus(
              userEmail.trim().toLowerCase(), TripInvitationStatus.PENDING));
    }

    return result.stream()
        .filter(inv -> inv.getExpiresAt().isAfter(now))
        .map(inv -> toInvitationResponse(inv, inv.getTrip()))
        .toList();
  }

  @Override
  @Transactional
  @CacheEvict(
      cacheNames = {"trip-detail", "trip-list", "trip-itinerary"},
      allEntries = true)
  public TripMemberResponse acceptInvitation(UUID userId, String userEmail, UUID invitationId) {
    TripInvitation invitation =
        tripInvitationRepository
            .findById(invitationId)
            .orElseThrow(
                () -> new NotFoundException("INVITATION_NOT_FOUND", "Invitation not found"));

    return processAcceptance(userId, userEmail, invitation);
  }

  @Override
  @Transactional
  @CacheEvict(
      cacheNames = {"trip-detail", "trip-list", "trip-itinerary"},
      allEntries = true)
  public TripMemberResponse acceptInvitationByToken(UUID userId, String userEmail, String token) {
    TripInvitation invitation =
        tripInvitationRepository
            .findByInvitationToken(token)
            .orElseThrow(
                () -> new NotFoundException("INVITATION_NOT_FOUND", "Invitation token invalid"));

    return processAcceptance(userId, userEmail, invitation);
  }

  @Override
  @Transactional
  public void declineInvitation(UUID userId, String userEmail, UUID invitationId) {
    TripInvitation invitation =
        tripInvitationRepository
            .findById(invitationId)
            .orElseThrow(
                () -> new NotFoundException("INVITATION_NOT_FOUND", "Invitation not found"));

    processDecline(userId, userEmail, invitation);
  }

  @Override
  @Transactional
  public void declineInvitationByToken(UUID userId, String userEmail, String token) {
    TripInvitation invitation =
        tripInvitationRepository
            .findByInvitationToken(token)
            .orElseThrow(
                () -> new NotFoundException("INVITATION_NOT_FOUND", "Invitation token invalid"));

    processDecline(userId, userEmail, invitation);
  }

  @Override
  @Transactional
  public List<TripMemberResponse> getTripMembers(UUID userId, UUID tripId) {
    Trip trip = getActiveTrip(tripId);
    ensureHasReadAccess(userId, trip);

    ensureOwnerMembership(trip);

    return toMemberResponses(tripMemberRepository.findByTripId(tripId));
  }

  @Override
  @Transactional
  public TripCollaborationSummaryResponse getCollaborationSummary(UUID userId, UUID tripId) {
    Trip trip = getActiveTrip(tripId);
    ensureHasReadAccess(userId, trip);

    ensureOwnerMembership(trip);

    List<TripMemberResponse> members = toMemberResponses(tripMemberRepository.findByTripId(tripId));

    List<TripInvitationResponse> pendingInvites =
        tripInvitationRepository
            .findByTripIdAndStatus(tripId, TripInvitationStatus.PENDING)
            .stream()
            .filter(inv -> inv.getExpiresAt().isAfter(Instant.now()))
            .map(inv -> toInvitationResponse(inv, trip))
            .toList();

    String currentRole = resolveUserRole(userId, trip);

    return TripCollaborationSummaryResponse.builder()
        .members(members)
        .pendingInvitations(pendingInvites)
        .currentUserRole(currentRole)
        .build();
  }

  @Override
  @Transactional
  @CacheEvict(
      cacheNames = {"trip-detail", "trip-list", "trip-itinerary"},
      allEntries = true)
  public TripMemberResponse updateMemberRole(
      UUID userId, UUID tripId, UUID memberId, UpdateMemberRoleRequest request) {
    if (request.role() == TripMemberRole.OWNER) {
      throw new ValidationException("INVALID_ROLE", "Cannot assign member with OWNER role");
    }

    Trip trip = getActiveTrip(tripId);
    ensureOwner(userId, trip);

    TripMember member =
        tripMemberRepository
            .findById(memberId)
            .orElseThrow(() -> new NotFoundException("MEMBER_NOT_FOUND", "Member not found"));

    if (!member.getTrip().getId().equals(tripId)) {
      throw new ValidationException("INVALID_MEMBER", "Member does not belong to this trip");
    }

    if (member.getUserId().equals(trip.getOwnerUserId())) {
      throw new ValidationException(
          "CANNOT_CHANGE_OWNER_ROLE", "Owner role cannot be modified via role update");
    }

    member.setRole(request.role());
    TripMember updated = tripMemberRepository.save(member);
    collaborationChangeService.record(
        trip,
        userId,
        CollaborationChangeType.MEMBER_ROLE_CHANGED,
        Map.of(
            "memberId", updated.getId().toString(),
            "userId", updated.getUserId().toString(),
            "role", updated.getRole().name()));
    return toMemberResponse(updated);
  }

  @Override
  @Transactional
  @CacheEvict(
      cacheNames = {"trip-detail", "trip-list", "trip-itinerary"},
      allEntries = true)
  public void removeMember(UUID userId, UUID tripId, UUID memberId) {
    Trip trip = getActiveTrip(tripId);
    ensureOwner(userId, trip);

    TripMember member =
        tripMemberRepository
            .findById(memberId)
            .orElseThrow(() -> new NotFoundException("MEMBER_NOT_FOUND", "Member not found"));

    if (!member.getTrip().getId().equals(tripId)) {
      throw new ValidationException("INVALID_MEMBER", "Member does not belong to this trip");
    }

    if (member.getUserId().equals(trip.getOwnerUserId())) {
      throw new ValidationException("CANNOT_REMOVE_OWNER", "Trip owner cannot be removed");
    }

    if (expenseLedgerService != null) {
      expenseLedgerService.onMemberRemoved(tripId, member.getUserId(), userId);
    }
    tripMemberRepository.delete(member);
    collaborationChangeService.record(
        trip,
        userId,
        CollaborationChangeType.MEMBER_REMOVED,
        Map.of(
            "memberId", member.getId().toString(),
            "userId", member.getUserId().toString()));
    log.info("Removed member {} from trip {}", memberId, tripId);
  }

  @Override
  @Transactional
  @CacheEvict(
      cacheNames = {"trip-detail", "trip-list", "trip-itinerary"},
      allEntries = true)
  public void leaveTrip(UUID userId, UUID tripId) {
    Trip trip = getActiveTrip(tripId);

    if (trip.getOwnerUserId().equals(userId)) {
      throw new ValidationException(
          "OWNER_CANNOT_LEAVE",
          "Owner cannot leave the trip. Please transfer ownership or delete the trip.");
    }

    TripMember member =
        tripMemberRepository
            .findByTripIdAndUserId(tripId, userId)
            .orElseThrow(
                () ->
                    new NotFoundException("MEMBER_NOT_FOUND", "You are not a member of this trip"));

    if (expenseLedgerService != null) {
      expenseLedgerService.onBeforeMemberLeave(tripId, userId);
    }
    tripMemberRepository.delete(member);
    collaborationChangeService.record(
        trip,
        userId,
        CollaborationChangeType.MEMBER_LEFT,
        Map.of(
            "memberId", member.getId().toString(),
            "userId", member.getUserId().toString()));
    log.info("User {} left trip {}", userId, tripId);
  }

  @Override
  public boolean hasReadAccess(UUID userId, UUID tripId) {
    if (userId == null || tripId == null) {
      return false;
    }
    Optional<Trip> tripOpt = tripRepository.findById(tripId);
    if (tripOpt.isEmpty() || tripOpt.get().getStatus() == TripStatus.ARCHIVED) {
      return false;
    }
    Trip trip = tripOpt.get();
    return trip.getOwnerUserId().equals(userId)
        || tripMemberRepository.existsByTripIdAndUserId(tripId, userId);
  }

  @Override
  public boolean hasEditAccess(UUID userId, UUID tripId) {
    if (userId == null || tripId == null) {
      return false;
    }
    Optional<Trip> tripOpt = tripRepository.findById(tripId);
    if (tripOpt.isEmpty() || tripOpt.get().getStatus() == TripStatus.ARCHIVED) {
      return false;
    }
    Trip trip = tripOpt.get();
    if (trip.getOwnerUserId().equals(userId)) {
      return true;
    }
    return tripMemberRepository
        .findByTripIdAndUserId(tripId, userId)
        .map(m -> m.getRole() == TripMemberRole.OWNER || m.getRole() == TripMemberRole.EDITOR)
        .orElse(false);
  }

  private TripMemberResponse processAcceptance(
      UUID userId, String userEmail, TripInvitation invitation) {
    ensureInviteeMatch(userId, userEmail, invitation);

    if (invitation.getStatus() != TripInvitationStatus.PENDING) {
      throw new ConflictException(
          "INVITATION_INACTIVE",
          "Invitation is already " + invitation.getStatus().name().toLowerCase());
    }

    if (invitation.getExpiresAt().isBefore(Instant.now())) {
      invitation.setStatus(TripInvitationStatus.EXPIRED);
      tripInvitationRepository.save(invitation);
      throw new ValidationException("INVITATION_EXPIRED", "This invitation has expired");
    }

    Trip trip = invitation.getTrip();
    if (trip.getStatus() == TripStatus.ARCHIVED || trip.getArchivedAt() != null) {
      throw new NotFoundException("TRIP_NOT_FOUND", "The trip no longer exists");
    }

    Optional<TripMember> existingMember =
        tripMemberRepository.findByTripIdAndUserId(trip.getId(), userId);

    TripMember member;
    if (existingMember.isPresent()) {
      member = existingMember.get();
      if (member.getRole() == TripMemberRole.VIEWER
          && invitation.getRole() == TripMemberRole.EDITOR) {
        member.setRole(TripMemberRole.EDITOR);
        member = tripMemberRepository.save(member);
      }
    } else {
      member =
          TripMember.builder()
              .trip(trip)
              .userId(userId)
              .role(invitation.getRole())
              .joinedAt(Instant.now())
              .build();
      member = tripMemberRepository.save(member);
    }

    invitation.setStatus(TripInvitationStatus.ACCEPTED);
    invitation.setInviteeUserId(userId);
    tripInvitationRepository.save(invitation);

    collaborationChangeService.record(
        trip,
        userId,
        CollaborationChangeType.MEMBER_JOINED,
        Map.of(
            "memberId", member.getId().toString(),
            "userId", userId.toString(),
            "role", member.getRole().name()));

    log.info("User {} accepted invitation {} to trip {}", userId, invitation.getId(), trip.getId());
    return toMemberResponse(member);
  }

  private void processDecline(UUID userId, String userEmail, TripInvitation invitation) {
    ensureInviteeMatch(userId, userEmail, invitation);

    if (invitation.getStatus() != TripInvitationStatus.PENDING) {
      throw new ConflictException(
          "INVITATION_INACTIVE",
          "Invitation is already " + invitation.getStatus().name().toLowerCase());
    }

    invitation.setStatus(TripInvitationStatus.DECLINED);
    invitation.setInviteeUserId(userId);
    tripInvitationRepository.save(invitation);
    log.info("User {} declined invitation {}", userId, invitation.getId());
  }

  private void ensureInviteeMatch(UUID userId, String userEmail, TripInvitation invitation) {
    boolean matchesEmail =
        userEmail != null
            && !userEmail.isBlank()
            && invitation.getInviteeEmail() != null
            && invitation.getInviteeEmail().equalsIgnoreCase(userEmail.trim());
    boolean matchesUserId =
        invitation.getInviteeUserId() != null && invitation.getInviteeUserId().equals(userId);

    if (!matchesEmail && !matchesUserId) {
      throw new ForbiddenException("FORBIDDEN", "This invitation was not sent to your account");
    }
  }

  private Trip getActiveTrip(UUID tripId) {
    Trip trip =
        tripRepository
            .findById(tripId)
            .orElseThrow(() -> new NotFoundException("TRIP_NOT_FOUND", "Trip not found"));
    if (trip.getStatus() == TripStatus.ARCHIVED || trip.getArchivedAt() != null) {
      throw new NotFoundException("TRIP_NOT_FOUND", "Trip not found");
    }
    return trip;
  }

  private void ensureCanInvite(UUID userId, Trip trip) {
    if (trip.getOwnerUserId().equals(userId)) {
      return;
    }
    Optional<TripMember> memberOpt =
        tripMemberRepository.findByTripIdAndUserId(trip.getId(), userId);
    if (memberOpt.isPresent()
        && (memberOpt.get().getRole() == TripMemberRole.OWNER
            || memberOpt.get().getRole() == TripMemberRole.EDITOR)) {
      return;
    }
    throw new ForbiddenException(
        "PERMISSION_DENIED", "You do not have permission to invite members");
  }

  private void ensureOwner(UUID userId, Trip trip) {
    if (trip.getOwnerUserId().equals(userId)) {
      return;
    }
    Optional<TripMember> memberOpt =
        tripMemberRepository.findByTripIdAndUserId(trip.getId(), userId);
    if (memberOpt.isPresent() && memberOpt.get().getRole() == TripMemberRole.OWNER) {
      return;
    }
    throw new ForbiddenException("PERMISSION_DENIED", "Only trip owner can perform this operation");
  }

  private void ensureHasReadAccess(UUID userId, Trip trip) {
    if (trip.getOwnerUserId().equals(userId)) {
      return;
    }
    if (tripMemberRepository.existsByTripIdAndUserId(trip.getId(), userId)) {
      return;
    }
    throw new ForbiddenException("PERMISSION_DENIED", "You do not have access to this trip");
  }

  private void ensureOwnerMembership(Trip trip) {
    if (!tripMemberRepository.existsByTripIdAndUserId(trip.getId(), trip.getOwnerUserId())) {
      TripMember ownerMember =
          TripMember.builder()
              .trip(trip)
              .userId(trip.getOwnerUserId())
              .role(TripMemberRole.OWNER)
              .joinedAt(trip.getCreatedAt())
              .build();
      tripMemberRepository.save(ownerMember);
    }
  }

  private String resolveUserRole(UUID userId, Trip trip) {
    if (trip.getOwnerUserId().equals(userId)) {
      return TripMemberRole.OWNER.name();
    }
    return tripMemberRepository
        .findByTripIdAndUserId(trip.getId(), userId)
        .map(m -> m.getRole().name())
        .orElse("NON_MEMBER");
  }

  private TripMemberResponse toMemberResponse(TripMember member) {
    return toMemberResponses(List.of(member)).getFirst();
  }

  private List<TripMemberResponse> toMemberResponses(List<TripMember> members) {
    if (members == null || members.isEmpty()) {
      return List.of();
    }
    Map<UUID, PublicProfileSummary> profilesByUserId = Collections.emptyMap();
    if (userPublicProfileClient != null) {
      List<UUID> userIds =
          members.stream().map(TripMember::getUserId).filter(Objects::nonNull).distinct().toList();
      profilesByUserId = userPublicProfileClient.fetchPublicProfiles(userIds);
    }
    Map<UUID, PublicProfileSummary> resolvedProfiles = profilesByUserId;
    return members.stream()
        .map(
            member -> {
              PublicProfileSummary profile = resolvedProfiles.get(member.getUserId());
              return TripMemberResponse.builder()
                  .id(member.getId())
                  .tripId(member.getTrip().getId())
                  .userId(member.getUserId())
                  .displayName(profile != null ? profile.displayName() : null)
                  .avatarUrl(profile != null ? profile.avatarUrl() : null)
                  .role(member.getRole())
                  .joinedAt(member.getJoinedAt())
                  .build();
            })
        .toList();
  }

  private TripInvitationResponse toInvitationResponse(TripInvitation inv, Trip trip) {
    return TripInvitationResponse.builder()
        .id(inv.getId())
        .tripId(trip != null ? trip.getId() : inv.getTrip().getId())
        .tripName(
            trip != null ? trip.getName() : (inv.getTrip() != null ? inv.getTrip().getName() : ""))
        .inviterUserId(inv.getInviterUserId())
        .inviteeEmail(inv.getInviteeEmail())
        .role(inv.getRole())
        .status(inv.getStatus())
        .invitationToken(inv.getInvitationToken())
        .message(inv.getMessage())
        .expiresAt(inv.getExpiresAt())
        .createdAt(inv.getCreatedAt())
        .build();
  }
}
