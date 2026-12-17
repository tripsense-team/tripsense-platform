import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/design/app_tokens.dart';
import '../../../app/routes.dart';
import '../../../core/format/formatters.dart';
import '../../../core/network/uuid.dart';
import '../../../core/ui/app_icons.dart';
import '../../../core/ui/composer.dart';
import '../../../core/ui/picker_field.dart';
import '../../../core/ui/safe_pop.dart';
import '../../../core/ui/snack.dart';
import '../../../core/ui/state_views.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../collections/presentation/collections_controller.dart';
import '../../trips/presentation/trips_controller.dart';
import '../data/community_repository_impl.dart';
import '../domain/community.dart';
import 'community_controllers.dart';
import 'widgets/post_card.dart';

class PostDetailScreen extends ConsumerStatefulWidget {
  const PostDetailScreen({super.key, required this.postId, this.initial});

  final String postId;
  final SocialPost? initial;

  @override
  ConsumerState<PostDetailScreen> createState() => _PostDetailScreenState();
}

class _PostDetailScreenState extends ConsumerState<PostDetailScreen> {
  final _input = TextEditingController();
  PostComment? _replyTo;
  SocialPost? _local;
  bool _sending = false;

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final text = _input.text.trim();
    if (text.isEmpty || _sending) return;
    setState(() => _sending = true);
    try {
      await ref
          .read(communityRepositoryProvider)
          .addComment(widget.postId, text, parentId: _replyTo?.id);
      _input.clear();
      ref.invalidate(commentsProvider(widget.postId));
      final post = _local ?? ref.read(postProvider(widget.postId)).value;
      if (post != null) {
        _local = post.copyWith(commentCount: post.commentCount + 1);
      }
      if (mounted) setState(() => _replyTo = null);
    } on Object catch (e) {
      if (mounted) showFailureSnack(context, e);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _import(SocialPost post) async {
    final l10n = AppLocalizations.of(context);
    final result = await showModalBottomSheet<(String, DateTimeRange)>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => _ImportSheet(post: post),
    );
    if (result == null || !mounted) return;
    try {
      final imported = await ref
          .read(communityRepositoryProvider)
          .importTrip(
            postId: post.id,
            name: result.$1,
            startDate: result.$2.start,
            endDate: result.$2.end,
            idempotencyKey: newUuid(),
          );
      ref.invalidate(tripsControllerProvider);
      if (!mounted) return;
      showTextSnack(context, l10n.postImportDone(imported.name));
      unawaited(context.push(Routes.trip(imported.tripId)));
    } on Object catch (e) {
      if (mounted) showFailureSnack(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final async = ref.watch(postProvider(widget.postId));
    final post = _local ?? async.value ?? widget.initial;
    final comments = ref.watch(commentsProvider(widget.postId));

    return Scaffold(
      appBar: AppBar(
        leading: linkBack(context),
        title: Text(l10n.postDetailTitle),
      ),
      body: post == null
          ? (async.hasError
                ? ErrorView(
                    error: async.error!,
                    onRetry: () => ref.invalidate(postProvider(widget.postId)),
                  )
                : const LoadingView())
          : Column(
              children: [
                Expanded(
                  child: RefreshIndicator(
                    onRefresh: () async {
                      try {
                        ref.invalidate(commentsProvider(widget.postId));
                        await ref.read(commentsProvider(widget.postId).future);
                      } on Object {
                        /* the list shows the error */
                      }
                    },
                    child: ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.all(AppSpacing.page),
                      children: [
                        PostCard(
                          post: post,
                          openOnTap: false,
                          onChanged: (p) => setState(() => _local = p),
                          onDeleted: () => context.popOr(Routes.community),
                        ),
                        if (post.trip != null) ...[
                          const SizedBox(height: AppSpacing.md),
                          FilledButton.icon(
                            key: const Key('post-import'),
                            onPressed: () => _import(post),
                            icon: const Icon(AppIcons.suitcaseRolling),
                            label: Text(l10n.postImportTrip),
                          ),
                        ],
                        const SizedBox(height: AppSpacing.xl),
                        Text(
                          l10n.commentsTitle,
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        comments.when(
                          loading: () => const Padding(
                            padding: EdgeInsets.all(AppSpacing.lg),
                            child: LoadingView(),
                          ),
                          error: (e, _) => ErrorView(
                            error: e,
                            onRetry: () =>
                                ref.invalidate(commentsProvider(widget.postId)),
                          ),
                          data: (list) {
                            final threads = buildCommentThreads(list);
                            if (threads.isEmpty) {
                              return Padding(
                                padding: const EdgeInsets.all(AppSpacing.lg),
                                child: Text(l10n.commentsEmpty),
                              );
                            }
                            return Column(
                              children: [
                                for (final thread in threads) ...[
                                  _CommentTile(
                                    postId: widget.postId,
                                    comment: thread.root,
                                    onReply: (c) =>
                                        setState(() => _replyTo = c),
                                  ),
                                  for (final reply in thread.replies)
                                    Padding(
                                      padding: const EdgeInsets.only(
                                        left: AppSpacing.xl,
                                      ),
                                      child: _CommentTile(
                                        postId: widget.postId,
                                        comment: reply,
                                        onReply: (c) =>
                                            setState(() => _replyTo = c),
                                      ),
                                    ),
                                ],
                              ],
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ),
                _CommentComposer(
                  controller: _input,
                  replyTo: _replyTo,
                  sending: _sending,
                  onCancelReply: () => setState(() => _replyTo = null),
                  onSend: _send,
                ),
              ],
            ),
    );
  }
}

class _CommentComposer extends StatelessWidget {
  const _CommentComposer({
    required this.controller,
    required this.replyTo,
    required this.sending,
    required this.onCancelReply,
    required this.onSend,
  });

  final TextEditingController controller;
  final PostComment? replyTo;
  final bool sending;
  final VoidCallback onCancelReply;
  final VoidCallback onSend;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    return SafeArea(
      child: Container(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.page,
          AppSpacing.sm,
          AppSpacing.sm,
          AppSpacing.sm,
        ),
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: colors.border)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (replyTo != null)
              Row(
                children: [
                  Expanded(
                    child: Text(
                      l10n.commentsReplyTo(replyTo!.author.name),
                      style: TextStyle(color: colors.mutedForeground),
                    ),
                  ),
                  IconButton(
                    key: const Key('comment-cancel-reply'),
                    icon: const Icon(AppIcons.x, size: 18),
                    onPressed: onCancelReply,
                  ),
                ],
              ),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    key: const Key('comment-input'),
                    controller: controller,
                    minLines: 1,
                    maxLines: 4,
                    maxLength: 1000,
                    buildCounter:
                        (
                          _, {
                          required currentLength,
                          required isFocused,
                          maxLength,
                        }) => null,
                    decoration: composerDecoration(context, l10n.commentsHint),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                SendButton(
                  key: const Key('comment-send'),
                  controller: controller,
                  tooltip: l10n.commentsSend,
                  onSend: sending ? null : onSend,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _CommentTile extends ConsumerStatefulWidget {
  const _CommentTile({
    required this.postId,
    required this.comment,
    required this.onReply,
  });

  final String postId;
  final PostComment comment;
  final ValueChanged<PostComment> onReply;

  @override
  ConsumerState<_CommentTile> createState() => _CommentTileState();
}

class _CommentTileState extends ConsumerState<_CommentTile> {
  late PostComment _comment = widget.comment;

  @override
  void didUpdateWidget(_CommentTile old) {
    super.didUpdateWidget(old);
    if (old.comment != widget.comment) _comment = widget.comment;
  }

  Future<void> _like() async {
    final before = _comment;
    setState(
      () => _comment = before.copyWith(
        isLiked: !before.isLiked,
        likeCount: before.likeCount + (before.isLiked ? -1 : 1),
      ),
    );
    try {
      final result = await ref
          .read(communityRepositoryProvider)
          .setCommentLike(widget.postId, before.id, like: !before.isLiked);
      if (mounted) {
        setState(
          () => _comment = before.copyWith(
            isLiked: result.liked,
            likeCount: result.count,
          ),
        );
      }
    } on Object catch (e) {
      if (mounted) {
        setState(() => _comment = before);
        showFailureSnack(context, e);
      }
    }
  }

  Future<void> _report() async {
    final reason = await pickReportReason(context);
    if (reason == null || !mounted) return;
    final l10n = AppLocalizations.of(context);
    try {
      await ref
          .read(communityRepositoryProvider)
          .reportComment(widget.postId, _comment.id, reason);
      if (mounted) showTextSnack(context, l10n.postReportSent);
    } on Object catch (e) {
      if (mounted) showFailureSnack(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = context.colors;
    final c = _comment;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          UserAvatar(author: c.author, radius: 16),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      c.author.name,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Text(
                      formatRelative(context, c.createdAt),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colors.mutedForeground,
                      ),
                    ),
                  ],
                ),
                Text(
                  c.replyToName == null
                      ? c.content
                      : '@${c.replyToName} ${c.content}',
                ),
                Row(
                  children: [
                    // Small marks, 44dp hit areas.
                    InkWell(
                      key: Key('comment-like-${c.id}'),
                      onTap: _like,
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(
                          minWidth: 44,
                          minHeight: 44,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              c.isLiked ? AppIcons.heartFill : AppIcons.heart,
                              size: 16,
                              color: c.isLiked ? colors.brand : null,
                            ),
                            const SizedBox(width: 4),
                            Text('${c.likeCount}'),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    // Nobody reports their own comment.
                    if (c.author.id != ref.watch(signedInUserIdProvider)) ...[
                      Semantics(
                        button: true,
                        label: l10n.postReport,
                        child: InkWell(
                          key: Key('comment-report-${c.id}'),
                          onTap: _report,
                          borderRadius: BorderRadius.circular(AppRadius.pill),
                          child: SizedBox.square(
                            dimension: 44,
                            child: Icon(
                              AppIcons.flag,
                              size: 16,
                              color: colors.mutedForeground,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                    ],
                    InkWell(
                      key: Key('comment-reply-${c.id}'),
                      onTap: () => widget.onReply(c),
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(
                          minWidth: 44,
                          minHeight: 44,
                        ),
                        child: Center(
                          widthFactor: 1,
                          heightFactor: 1,
                          child: Text(
                            l10n.commentsReply,
                            style: theme.textTheme.bodySmall?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ImportSheet extends StatefulWidget {
  const _ImportSheet({required this.post});

  final SocialPost post;

  @override
  State<_ImportSheet> createState() => _ImportSheetState();
}

class _ImportSheetState extends State<_ImportSheet> {
  late final _name = TextEditingController(text: widget.post.trip?.name ?? '');
  DateTimeRange? _range;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _pick() async {
    final now = dateOnly(DateTime.now());
    final days = widget.post.trip?.dayCount ?? 1;
    final picked = await showDateRangePicker(
      context: context,
      cancelText: AppLocalizations.of(context).commonCancel,
      firstDate: now,
      lastDate: DateTime(now.year + 3),
      initialDateRange: DateTimeRange(
        start: now.add(const Duration(days: 1)),
        end: now.add(Duration(days: days)),
      ),
    );
    if (picked != null) setState(() => _range = picked);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final range = _range;
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.viewInsetsOf(context).bottom,
        left: AppSpacing.page,
        right: AppSpacing.page,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l10n.postImportTitle,
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: AppSpacing.md),
          TextField(
            key: const Key('import-name'),
            controller: _name,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(labelText: l10n.tripFormName),
          ),
          const SizedBox(height: AppSpacing.md),
          OutlinedButton.icon(
            key: const Key('import-dates'),
            style: pickerFieldStyle(context),
            onPressed: _pick,
            icon: const Icon(AppIcons.calendarCheck),
            label: Text(
              range == null
                  ? l10n.tripFormPickDates
                  : formatDateRange(context, range.start, range.end),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          FilledButton(
            key: const Key('import-confirm'),
            onPressed: range == null || _name.text.trim().isEmpty
                ? null
                : () => Navigator.pop(context, (_name.text, range)),
            child: Text(l10n.postImportTrip),
          ),
          const SizedBox(height: AppSpacing.lg),
        ],
      ),
    );
  }
}
