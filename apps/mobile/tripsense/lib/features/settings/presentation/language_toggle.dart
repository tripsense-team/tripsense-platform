import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/design/app_tokens.dart';
import '../../../core/ui/app_icons.dart';
import '../../../l10n/gen/app_localizations.dart';
import 'locale_controller.dart';

/// Flag pill that switches the app between Vietnamese and English. Used before
/// sign-in, where Settings cannot be reached yet.
class LanguageToggle extends ConsumerWidget {
  const LanguageToggle({super.key});

  static const _options = [
    (code: 'vi', flag: '🇻🇳', name: 'Tiếng Việt'),
    (code: 'en', flag: '🇬🇧', name: 'English'),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final theme = Theme.of(context);
    final code = Localizations.localeOf(context).languageCode;
    final current = _options.firstWhere(
      (o) => o.code == code,
      orElse: () => _options.first,
    );
    return Padding(
      padding: const EdgeInsets.only(right: AppSpacing.md),
      child: PopupMenuButton<String>(
        key: const Key('language-toggle'),
        tooltip: AppLocalizations.of(context).settingsLanguage,
        position: PopupMenuPosition.under,
        onSelected: (value) =>
            ref.read(localeProvider.notifier).select(Locale(value)),
        itemBuilder: (_) => [
          for (final option in _options)
            PopupMenuItem(
              key: Key('language-${option.code}'),
              value: option.code,
              child: Row(
                children: [
                  Text(option.flag, style: const TextStyle(fontSize: 20)),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(child: Text(option.name)),
                  if (option.code == code)
                    Icon(AppIcons.check, size: 18, color: colors.brandText),
                ],
              ),
            ),
        ],
        child: Container(
          height: 40,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            color: colors.muted,
            borderRadius: BorderRadius.circular(AppRadius.pill),
            border: Border.all(color: colors.border),
          ),
          child: MediaQuery.withNoTextScaling(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(current.flag, style: const TextStyle(fontSize: 18)),
                const SizedBox(width: 6),
                Text(
                  current.code.toUpperCase(),
                  style: theme.textTheme.labelLarge,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
