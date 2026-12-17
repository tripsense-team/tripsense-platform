import 'package:flutter/material.dart';

import '../../app/design/app_tokens.dart';
import 'empty_art.dart';

/// Opening card of a section page: what the page is for, with the same ink
/// drawing as its empty state.
class PageBanner extends StatelessWidget {
  const PageBanner({
    super.key,
    required this.art,
    required this.title,
    required this.body,
    this.onTap,
  });

  final EmptyArtKind art;
  final String title;
  final String body;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.colors;
    return Material(
      color: colors.brandSoft,
      borderRadius: BorderRadius.circular(AppRadius.hero),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.md,
            AppSpacing.sm,
            AppSpacing.md,
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: theme.textTheme.titleMedium),
                    const SizedBox(height: 4),
                    Text(
                      body,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colors.mutedForeground,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              EmptyArt(art, width: 104, stroke: 3.2),
            ],
          ),
        ),
      ),
    );
  }
}
