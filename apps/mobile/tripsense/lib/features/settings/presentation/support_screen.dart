import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../app/design/app_tokens.dart';
import '../../../app/routes.dart';
import '../../../core/ui/app_icons.dart';
import '../../../core/ui/app_tabs.dart';
import '../../../core/ui/empty_art.dart';
import '../../../core/ui/page_banner.dart';
import '../../../core/ui/safe_pop.dart';
import '../../../l10n/gen/app_localizations.dart';

/// Static help page: the backend has no support/ticket API, so this only
/// holds FAQ answers and the contact address.
class SupportScreen extends StatelessWidget {
  const SupportScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = context.colors;
    final faqs = [
      (l10n.supportFaq1Q, l10n.supportFaq1A),
      (l10n.supportFaq2Q, l10n.supportFaq2A),
      (l10n.supportFaq3Q, l10n.supportFaq3A),
    ];

    return Scaffold(
      appBar: AppBar(
        leading: linkBack(context),
        title: Text(l10n.supportTitle),
      ),
      body: ListView(
        key: const Key('support-list'),
        padding: const EdgeInsets.all(AppSpacing.page),
        children: [
          PageBanner(
            art: EmptyArtKind.chat,
            title: l10n.supportBannerTitle,
            body: l10n.supportBannerBody,
          ),
          const SizedBox(height: AppSpacing.xl),
          Text(l10n.supportFaqTitle, style: theme.textTheme.titleLarge),
          const SizedBox(height: AppSpacing.md),
          for (final (question, answer) in faqs)
            Container(
              margin: const EdgeInsets.only(bottom: AppSpacing.sm),
              decoration: BoxDecoration(
                color: colors.card,
                borderRadius: BorderRadius.circular(AppRadius.card),
                border: Border.all(color: colors.border),
              ),
              child: AppExpandable(
                title: Text(question, style: theme.textTheme.titleSmall),
                child: Text(answer, style: theme.textTheme.bodyMedium),
              ),
            ),
          const SizedBox(height: AppSpacing.xl),
          Text(l10n.supportContactTitle, style: theme.textTheme.titleLarge),
          const SizedBox(height: AppSpacing.sm),
          Text(
            l10n.supportContactBody,
            key: const Key('support-contact'),
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: AppSpacing.md),
          OutlinedButton.icon(
            key: const Key('support-cases'),
            onPressed: () => context.push(Routes.supportCases),
            icon: const Icon(AppIcons.headset),
            label: Text(l10n.supportCases),
          ),
        ],
      ),
    );
  }
}
