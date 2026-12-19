import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/design/app_tokens.dart';
import '../../../../app/routes.dart';
import '../../../../core/format/formatters.dart';
import '../../../../core/ui/action_menu.dart';
import '../../../../core/ui/app_dialog.dart';
import '../../../../core/ui/app_icons.dart';
import '../../../../core/ui/app_tiles.dart';
import '../../../../core/ui/destination_cover.dart';
import '../../../../core/ui/sections.dart';
import '../../../../core/ui/snack.dart';
import '../../../../l10n/gen/app_localizations.dart';
import '../../../auth/presentation/session_controller.dart';
import '../../data/community_repository_impl.dart';
import '../../domain/community.dart';
import '../community_controllers.dart';
import 'image_lightbox.dart';

/// Small round avatar with initial fallback.
class UserAvatar extends StatelessWidget {
  const UserAvatar({super.key, required this.author, this.radius = 20});

  final PostAuthor author;
  final double radius;

  @override
  Widget build(BuildContext context) => CircleAvatar(
    radius: radius,
    backgroundColor: context.colors.secondary,
    // The theme default for avatar text is white: unreadable on this fill.
    foregroundColor: context.colors.foreground,
    foregroundImage: author.avatarUrl == null
        ? null
        : CachedNetworkImageProvider(author.avatarUrl!),
    child: Text(
      author.name.isEmpty ? '?' : author.name.characters.first.toUpperCase(),
    ),
  );
}

/// Posts deleted in this session, so lists loaded earlier stop showing them.
final deletedPostIdsProvider = NotifierProvider<DeletedPostIds, Set<String>>(
  DeletedPostIds.new,
);

class DeletedPostIds extends Notifier<Set<String>> {
  @override
  Set<String> build() => const {};

  void add(String id) => state = {...state, id};

  bool contains(String id) => state.contains(id);
}

/// A feed post with like / comment / save actions. State changes are reported
/// through [onChanged] / [onDeleted] so the owning list stays the source of truth.
class PostCard extends ConsumerWidget {
  const PostCard({
    super.key,
    required this.post,
    required this.onChanged,
    this.onDeleted,
    this.openOnTap = true,
  });

  final SocialPost post;
  final ValueChanged<SocialPost> onChanged;
  final VoidCallback? onDeleted;
  final bool openOnTap;

  /// Likes and comments made on the post's page have to show here on return.
  Future<void> _open(BuildContext context, WidgetRef ref) async {
    final repository = ref.read(communityRepositoryProvider);
    final deleted = ref.read(deletedPostIdsProvider.notifier);
    await context.push(Routes.communityPost(post.id), extra: post);
    if (!context.mounted || deleted.contains(post.id)) return;
    try {
      final fresh = await repository.post(post.id);
      if (context.mounted) onChanged(fresh);
    } on Object {
      // The card keeps what it had; pull to refresh still works.
    }
  }

  Future<void> _like(BuildContext context, WidgetRef ref) async {
    // Optimistic: flip now, reconcile with the server answer.
    onChanged(
      post.copyWith(
        isLiked: !post.isLiked,
        likeCount: post.likeCount + (post.isLiked ? -1 : 1),
      ),
    );
    try {
      onChanged(await ref.read(postActionsProvider).toggleLike(post));
    } on Object catch (e) {
      onChanged(post);
      if (context.mounted) showFailureSnack(context, e);
    }
  }

  Future<void> _save(BuildContext context, WidgetRef ref) async {
    onChanged(post.copyWith(isSaved: !post.isSaved));
    try {
      onChanged(await ref.read(postActionsProvider).toggleSave(post));
      ref.invalidate(savedPostsControllerProvider);
    } on Object catch (e) {
      onChanged(post);
      if (context.mounted) showFailureSnack(context, e);
    }
  }

  Future<void> _edit(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    var draft = post.content;
    // A failed save reopens the dialog with what was typed.
    while (context.mounted) {
      final controller = TextEditingController(text: draft);
      final text = await showDialog<String>(
        context: context,
        builder: (dialogContext) => AppDialog(
          title: Text(l10n.postEdit),
          content: TextField(
            key: const Key('post-edit-field'),
            controller: controller,
            minLines: 3,
            maxLines: 8,
            maxLength: 5000,
            autofocus: true,
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text(l10n.commonCancel),
            ),
            TextButton(
              key: const Key('post-edit-save'),
              onPressed: () => Navigator.pop(dialogContext, controller.text),
              child: Text(l10n.commonSave),
            ),
          ],
        ),
      );
      controller.dispose();
      if (text == null || text.trim().isEmpty || text.trim() == post.content) {
        return;
      }
      if (!context.mounted) return;
      try {
        final updated = await ref
            .read(communityRepositoryProvider)
            .updatePost(post.id, text);
        onChanged(
          updated.copyWith(isLiked: post.isLiked, isSaved: post.isSaved),
        );
        return;
      } on Object catch (e) {
        if (!context.mounted) return;
        showFailureSnack(context, e);
        draft = text;
      }
    }
  }

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final ok = await confirmDialog(
      context,
      title: l10n.postDeleteTitle,
      confirmLabel: l10n.postDelete,
    );
    if (!ok) return;
    try {
      await ref.read(communityRepositoryProvider).deletePost(post.id);
      final deleted = ref.read(deletedPostIdsProvider.notifier);
      onDeleted?.call();
      deleted.add(post.id);
    } on Object catch (e) {
      if (context.mounted) showFailureSnack(context, e);
    }
  }

  Future<void> _report(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final reason = await pickReportReason(context);
    if (reason == null || !context.mounted) return;
    try {
      await ref.read(communityRepositoryProvider).reportPost(post.id, reason);
      if (context.mounted) showTextSnack(context, l10n.postReportSent);
    } on Object catch (e) {
      if (context.mounted) showFailureSnack(context, e);
    }
  }

  Future<void> _visibility(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final choice = await showModalBottomSheet<PostVisibility>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Text(
                l10n.composeVisibility,
                style: Theme.of(sheetContext).textTheme.titleMedium,
              ),
            ),
            for (final (vis, label) in [
              (PostVisibility.publicPost, l10n.composeVisPublic),
              (PostVisibility.unlisted, l10n.composeVisUnlisted),
              (PostVisibility.private, l10n.composeVisPrivate),
            ])
              AppListTile(
                key: Key('post-vis-${vis.name}'),
                title: Text(label),
                onTap: () => Navigator.pop(sheetContext, vis),
              ),
          ],
        ),
      ),
    );
    if (choice == null) return;
    try {
      await ref
          .read(communityRepositoryProvider)
          .updateVisibility(post.id, choice);
      if (context.mounted) showTextSnack(context, l10n.postVisibilityUpdated);
    } on Object catch (e) {
      if (context.mounted) showFailureSnack(context, e);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (ref.watch(deletedPostIdsProvider).contains(post.id)) {
      return const SizedBox.shrink();
    }
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = context.colors;
    final me = ref.watch(
      sessionControllerProvider.select(
        (s) => s is SessionAuthenticated ? s.user.id : null,
      ),
    );
    final mine = me != null && me == post.author.id;

    return Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: context.colors.border),
      ),
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: GestureDetector(
                  key: Key('post-author-${post.id}'),
                  onTap: () => context.push(
                    Routes.communityUser(post.author.id),
                    extra: post.author,
                  ),
                  child: Row(
                    children: [
                      UserAvatar(author: post.author),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              post.author.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodyLarge?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              formatRelative(context, post.createdAt),
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: colors.mutedForeground,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              ActionMenuButton<String>(
                key: Key('post-menu-${post.id}'),
                onSelected: (action) => switch (action) {
                  'edit' => _edit(context, ref),
                  'delete' => _delete(context, ref),
                  'visibility' => _visibility(context, ref),
                  _ => _report(context, ref),
                },
                itemBuilder: (_) => [
                  if (mine && post.type == PostType.standard)
                    PopupMenuItem(
                      value: 'edit',
                      child: MenuLabel(AppIcons.pencilSimple, l10n.postEdit),
                    ),
                  if (mine && post.type == PostType.tripShare)
                    PopupMenuItem(
                      value: 'visibility',
                      child: MenuLabel(
                        AppIcons.usersThree,
                        l10n.composeVisibility,
                      ),
                    ),
                  if (mine)
                    PopupMenuItem(
                      value: 'delete',
                      child: MenuLabel(AppIcons.trash, l10n.postDelete),
                    )
                  else
                    PopupMenuItem(
                      value: 'report',
                      child: MenuLabel(AppIcons.flag, l10n.postReport),
                    ),
                ],
              ),
            ],
          ),
          if (post.content.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.md),
            InkWell(
              onTap: openOnTap ? () => _open(context, ref) : null,
              child: Text(
                post.content,
                maxLines: openOnTap ? 6 : null,
                overflow: openOnTap ? TextOverflow.ellipsis : null,
                style: theme.textTheme.bodyLarge,
              ),
            ),
          ],
          if (post.trip != null)
            _TripShareCard(
              post: post,
              onTap: openOnTap ? () => _open(context, ref) : null,
            ),
          if (post.mediaUrls.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.md),
            PostMedia(urls: post.mediaUrls),
          ],
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              _Action(
                key: Key('like-${post.id}'),
                icon: post.isLiked ? AppIcons.heartFill : AppIcons.heart,
                color: post.isLiked ? colors.brand : null,
                label: '${post.likeCount}',
                tooltip: l10n.postLike,
                onTap: () => _like(context, ref),
              ),
              _Action(
                key: Key('comment-${post.id}'),
                icon: AppIcons.chatCircleText,
                label: '${post.commentCount}',
                tooltip: l10n.postComment,
                onTap: openOnTap ? () => _open(context, ref) : () {},
              ),
              const Spacer(),
              IconButton(
                key: Key('save-${post.id}'),
                tooltip: l10n.postSave,
                icon: Icon(
                  post.isSaved
                      ? AppIcons.bookmarkSimpleFill
                      : AppIcons.bookmarkSimple,
                ),
                onPressed: () => _save(context, ref),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Action extends StatelessWidget {
  const _Action({
    super.key,
    required this.icon,
    required this.label,
    required this.tooltip,
    required this.onTap,
    this.color,
  });

  final IconData icon;
  final String label;
  final String tooltip;
  final VoidCallback onTap;
  final Color? color;

  @override
  Widget build(BuildContext context) => TextButton.icon(
    onPressed: onTap,
    style: TextButton.styleFrom(
      minimumSize: const Size(48, 44),
      tapTargetSize: MaterialTapTargetSize.padded,
      foregroundColor: color ?? context.colors.foreground,
    ),
    icon: Icon(icon, size: 22, semanticLabel: tooltip),
    label: Text(label),
  );
}

/// A shared trip reads as a trip, not as text with a box under it: the
/// destination picture on top, then the way into its itinerary.
class _TripShareCard extends StatelessWidget {
  const _TripShareCard({required this.post, required this.onTap});

  final SocialPost post;

  /// Null on the post's own page.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = context.colors;
    final trip = post.trip!;
    final radius = BorderRadius.circular(AppRadius.xl);
    final card = Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(borderRadius: radius),
      foregroundDecoration: BoxDecoration(
        borderRadius: radius,
        border: Border.all(color: colors.border),
      ),
      child: Column(
        children: [
          DestinationCover(
            destination: trip.destinationName,
            imageUrl: trip.coverImageUrl,
            height: 148,
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    trip.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    [
                      if (trip.destinationName.isNotEmpty) trip.destinationName,
                      if (trip.dayCount != null)
                        l10n.postSharedTripMeta(
                          '${trip.dayCount}',
                          '${trip.itemCount ?? 0}',
                        ),
                    ].join(', '),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (onTap != null)
            ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
                child: Row(
                  children: [
                    const Icon(AppIcons.suitcaseRolling, size: 20),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Text(
                        l10n.postViewItinerary,
                        style: theme.textTheme.labelLarge?.copyWith(
                          color: colors.foreground,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.md),
      child: onTap != null
          ? Semantics(
              button: true,
              child: GestureDetector(
                key: Key('post-trip-${post.id}'),
                onTap: onTap,
                child: card,
              ),
            )
          : card,
    );
  }
}

/// One image full width, several as a horizontal pager; tap opens the lightbox.
class PostMedia extends StatefulWidget {
  const PostMedia({super.key, required this.urls});

  final List<String> urls;

  @override
  State<PostMedia> createState() => _PostMediaState();
}

class _PostMediaState extends State<PostMedia> {
  int _page = 0;

  @override
  Widget build(BuildContext context) {
    final urls = widget.urls;
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.xl),
      child: AspectRatio(
        aspectRatio: 4 / 3,
        child: Stack(
          fit: StackFit.expand,
          children: [
            PageView.builder(
              itemCount: urls.length,
              onPageChanged: (i) => setState(() => _page = i),
              itemBuilder: (_, i) => GestureDetector(
                key: Key('post-image-$i'),
                onTap: () => showImageLightbox(context, urls, initialIndex: i),
                child: CachedNetworkImage(
                  imageUrl: urls[i],
                  fit: BoxFit.cover,
                  memCacheWidth: 1000,
                  placeholder: (_, _) =>
                      const ColoredBox(color: Colors.black12),
                  errorWidget: (_, _, _) =>
                      const ColoredBox(color: Colors.black12),
                ),
              ),
            ),
            if (urls.length > 1)
              Positioned(
                bottom: 10,
                left: 0,
                right: 0,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (var i = 0; i < urls.length; i++)
                      Container(
                        width: i == _page ? 18 : 6,
                        height: 6,
                        margin: const EdgeInsets.symmetric(horizontal: 2),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(
                            alpha: i == _page ? 1 : 0.6,
                          ),
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Bottom sheet listing report reasons; returns the API reason code.
Future<String?> pickReportReason(BuildContext context) {
  final l10n = AppLocalizations.of(context);
  final reasons = {
    'SPAM': l10n.reportSpam,
    'HARASSMENT': l10n.reportHarassment,
    'DANGEROUS_CONTENT': l10n.reportDangerous,
    'PRIVACY': l10n.reportPrivacy,
    'MISINFORMATION': l10n.reportMisinformation,
    'OTHER': l10n.reportOther,
  };
  return showModalBottomSheet<String>(
    context: context,
    showDragHandle: true,
    builder: (sheetContext) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Text(
              l10n.postReportTitle,
              style: Theme.of(sheetContext).textTheme.titleMedium,
            ),
          ),
          for (final entry in reasons.entries)
            AppListTile(
              key: Key('report-${entry.key}'),
              title: Text(entry.value),
              onTap: () => Navigator.pop(sheetContext, entry.key),
            ),
        ],
      ),
    ),
  );
}
