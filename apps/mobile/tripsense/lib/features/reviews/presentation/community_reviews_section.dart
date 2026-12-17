import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/design/app_tokens.dart';
import '../../../core/format/formatters.dart';
import '../../../core/ui/action_menu.dart';
import '../../../core/ui/app_icons.dart';
import '../../../core/ui/sections.dart';
import '../../../core/ui/snack.dart';
import '../../../core/ui/state_views.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/ui/failure_message.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../data/reviews_repository_impl.dart';
import '../domain/community_review.dart';

final communityReviewsProvider = FutureProvider.autoDispose
    .family<ReviewsPage, String>(
      (ref, placeRef) => ref.read(reviewsRepositoryProvider).list(placeRef),
      retry: (_, _) => null,
    );

/// Reviews written by TripSense travelers, with write / edit / delete.
class CommunityReviewsSection extends ConsumerWidget {
  const CommunityReviewsSection({super.key, required this.placeRef});

  final String placeRef;

  Future<void> _write(
    BuildContext context,
    WidgetRef ref, [
    CommunityReview? existing,
  ]) async {
    final repo = ref.read(reviewsRepositoryProvider);
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      // The sheet sends the review itself, so a failure keeps the text.
      builder: (_) => _ReviewEditor(
        existing: existing,
        onSubmit: (rating, content) async {
          if (existing == null) {
            await repo.create(placeRef, rating, content);
          } else {
            await repo.update(existing, rating, content);
          }
        },
      ),
    );
    if (saved != true || !context.mounted) return;
    ref.invalidate(communityReviewsProvider(placeRef));
  }

  Future<void> _delete(
    BuildContext context,
    WidgetRef ref,
    CommunityReview review,
  ) async {
    final l10n = AppLocalizations.of(context);
    final ok = await confirmDialog(
      context,
      title: l10n.reviewDeleteTitle,
      confirmLabel: l10n.reviewDelete,
    );
    if (!ok) return;
    try {
      await ref.read(reviewsRepositoryProvider).delete(review.id);
      ref.invalidate(communityReviewsProvider(placeRef));
    } on Object catch (e) {
      if (context.mounted) showFailureSnack(context, e);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = context.colors;
    final async = ref.watch(communityReviewsProvider(placeRef));

    return async.when(
      loading: () => const Padding(
        padding: EdgeInsets.all(AppSpacing.lg),
        child: LoadingView(),
      ),
      error: (_, _) => Row(
        children: [
          Expanded(child: Text(l10n.reviewUnavailable)),
          TextButton(
            onPressed: () => ref.invalidate(communityReviewsProvider(placeRef)),
            child: Text(l10n.commonRetry),
          ),
        ],
      ),
      data: (page) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Summary and button share a line when they fit, else they stack.
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: AppSpacing.md,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(AppIcons.starFill, color: colors.star),
                  const SizedBox(width: 4),
                  Flexible(
                    child: Text(
                      page.reviewCount == 0
                          ? l10n.reviewNone
                          : '${page.averageRating.toStringAsFixed(1)}, '
                                '${l10n.reviewCount(page.reviewCount)}',
                      style: theme.textTheme.titleSmall,
                    ),
                  ),
                ],
              ),
              if (page.mine == null)
                TextButton.icon(
                  key: const Key('review-write'),
                  onPressed: () => _write(context, ref),
                  icon: const Icon(AppIcons.pencilSimple, size: 18),
                  label: Text(l10n.reviewWrite),
                ),
            ],
          ),
          for (final review in page.items)
            _ReviewCard(
              review: review,
              onEdit: () => _write(context, ref, review),
              onDelete: () => _delete(context, ref, review),
            ),
        ],
      ),
    );
  }
}

class _ReviewCard extends StatelessWidget {
  const _ReviewCard({
    required this.review,
    required this.onEdit,
    required this.onDelete,
  });

  final CommunityReview review;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.colors;
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: AppSpacing.md),
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: context.colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  review.authorName,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Icon(AppIcons.starFill, size: 16, color: colors.star),
              Text('${review.rating}'),
              if (review.isMine)
                ActionMenuButton<bool>(
                  key: const Key('review-menu'),
                  onSelected: (edit) => edit ? onEdit() : onDelete(),
                  itemBuilder: (_) => [
                    PopupMenuItem(
                      value: true,
                      child: MenuLabel(
                        AppIcons.pencilSimple,
                        AppLocalizations.of(context).reviewEdit,
                      ),
                    ),
                    PopupMenuItem(
                      value: false,
                      child: MenuLabel(
                        AppIcons.trash,
                        AppLocalizations.of(context).reviewDelete,
                      ),
                    ),
                  ],
                ),
            ],
          ),
          Text(
            formatRelative(context, review.createdAt),
            style: theme.textTheme.bodySmall?.copyWith(
              color: colors.mutedForeground,
            ),
          ),
          const SizedBox(height: 4),
          Text(review.content, style: theme.textTheme.bodyMedium),
        ],
      ),
    );
  }
}

class _ReviewEditor extends StatefulWidget {
  const _ReviewEditor({this.existing, required this.onSubmit});

  final CommunityReview? existing;
  final Future<void> Function(int rating, String content) onSubmit;

  @override
  State<_ReviewEditor> createState() => _ReviewEditorState();
}

class _ReviewEditorState extends State<_ReviewEditor> {
  late int _rating = widget.existing?.rating ?? 5;
  late final _content = TextEditingController(
    text: widget.existing?.content ?? '',
  );
  bool _invalid = false;
  bool _busy = false;
  String? _error;

  Future<void> _submit() async {
    final invalid = _content.text.trim().length < 10;
    setState(() {
      _invalid = invalid;
      _error = null;
      _busy = !invalid;
    });
    if (invalid) return;
    final l10n = AppLocalizations.of(context);
    try {
      await widget.onSubmit(_rating, _content.text);
      if (mounted) Navigator.pop(context, true);
    } on Object catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = failureMessage(
          l10n,
          e is AppFailure ? e : const AppFailure(type: AppFailureType.unknown),
        );
      });
    }
  }

  @override
  void dispose() {
    _content.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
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
            widget.existing == null ? l10n.reviewWrite : l10n.reviewEdit,
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var star = 1; star <= 5; star++)
                IconButton(
                  key: Key('review-star-$star'),
                  tooltip: l10n.reviewStarLabel(star),
                  isSelected: star == _rating,
                  iconSize: 36,
                  onPressed: () => setState(() => _rating = star),
                  icon: Icon(
                    star <= _rating ? AppIcons.starFill : AppIcons.star,
                    color: colors.star,
                  ),
                ),
            ],
          ),
          TextField(
            key: const Key('review-content'),
            controller: _content,
            minLines: 3,
            maxLines: 6,
            maxLength: 1000,
            decoration: InputDecoration(
              hintText: l10n.reviewHint,
              errorText: _invalid ? l10n.reviewTooShort : null,
            ),
          ),
          if (_error != null)
            Text(
              _error!,
              key: const Key('review-error'),
              style: TextStyle(color: colors.destructive),
            ),
          const SizedBox(height: AppSpacing.md),
          FilledButton(
            key: const Key('review-submit'),
            onPressed: _busy ? null : _submit,
            child: Text(l10n.reviewSubmit),
          ),
          const SizedBox(height: AppSpacing.lg),
        ],
      ),
    );
  }
}
