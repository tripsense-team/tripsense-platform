import 'package:flutter/material.dart';

import '../../app/design/app_tokens.dart';
import '../../l10n/gen/app_localizations.dart';
import 'app_icons.dart';

/// Square cards side by side, scrolled sideways. Every card on every rail is
/// the same size, whatever is in it.
class CardRail extends StatelessWidget {
  const CardRail({super.key, required this.children});

  static const side = 232.0;

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final w = side.clamp(0.0, box.maxWidth);
      // Larger system text gets a taller card instead of cut lines.
      final h = w * MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 2.0);
      return SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        clipBehavior: Clip.none,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (var i = 0; i < children.length; i++)
              Padding(
                padding: EdgeInsets.only(left: i == 0 ? 0 : AppSpacing.md),
                child: SizedBox(width: w, height: h, child: children[i]),
              ),
          ],
        ),
      );
    },
  );
}

/// One review on a [CardRail]: long text is cut to [maxLines] and opens in
/// full from "See more".
class ReviewRailCard extends StatelessWidget {
  const ReviewRailCard({
    super.key,
    required this.author,
    this.rating,
    this.when,
    this.text,
    this.action,
    this.tags = const [],
    this.footer,
  });

  final String author;
  final String? rating;
  final String? when;
  final String? text;

  /// Edit / delete menu on the traveler's own review.
  final Widget? action;

  /// Short labels (who went, highlights) shown as one scrolling row of chips.
  final List<String> tags;

  /// Row under the text, such as the "Helpful" button.
  final Widget? footer;

  void _openFull(BuildContext context) {
    final theme = Theme.of(context);
    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.page,
          0,
          AppSpacing.page,
          AppSpacing.xl,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(author, style: theme.textTheme.titleMedium),
            const SizedBox(height: AppSpacing.md),
            Text(text!, style: theme.textTheme.bodyLarge),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.colors;
    final body = theme.textTheme.bodyMedium;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  author,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: body?.copyWith(fontWeight: FontWeight.w700),
                ),
              ),
              if (rating != null) ...[
                Icon(AppIcons.starFill, size: 16, color: colors.star),
                const SizedBox(width: 2),
                Text(rating!),
              ],
              ?action,
            ],
          ),
          if (when != null)
            Text(
              when!,
              style: theme.textTheme.bodySmall?.copyWith(
                color: colors.mutedForeground,
              ),
            ),
          if (text != null) ...[
            const SizedBox(height: 4),
            Expanded(
              child: LayoutBuilder(
                builder: (context, box) {
                  TextPainter measure(int? lines) => TextPainter(
                    text: TextSpan(text: text, style: body),
                    maxLines: lines,
                    textDirection: Directionality.of(context),
                    textScaler: MediaQuery.textScalerOf(context),
                  )..layout(maxWidth: box.maxWidth);
                  final painter = measure(null);
                  final line = painter.preferredLineHeight;
                  final fits = painter.height <= box.maxHeight;
                  painter.dispose();
                  final long = !fits;
                  final lines = long
                      ? ((box.maxHeight - 40) / line).floor().clamp(1, 99)
                      : null;
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        text!,
                        maxLines: lines,
                        overflow: long ? TextOverflow.ellipsis : null,
                        style: body,
                      ),
                      if (long)
                        TextButton(
                          key: const Key('review-read-more'),
                          style: TextButton.styleFrom(
                            padding: EdgeInsets.zero,
                            minimumSize: const Size(0, 40),
                            foregroundColor: colors.brandText,
                          ),
                          onPressed: () => _openFull(context),
                          child: Text(
                            AppLocalizations.of(context).reviewReadMore,
                          ),
                        ),
                    ],
                  );
                },
              ),
            ),
          ],
          if (tags.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.sm),
              child: SizedBox(
                height: 26,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: tags.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 6),
                  itemBuilder: (_, i) => Container(
                    alignment: Alignment.center,
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    decoration: BoxDecoration(
                      color: colors.brand.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                    ),
                    child: Text(tags[i], style: theme.textTheme.labelSmall),
                  ),
                ),
              ),
            ),
          ?footer,
        ],
      ),
    );
  }
}
