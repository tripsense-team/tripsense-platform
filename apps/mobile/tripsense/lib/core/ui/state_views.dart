import 'package:flutter/material.dart';

import '../../app/design/app_tokens.dart';
import '../../l10n/gen/app_localizations.dart';
import '../errors/app_failure.dart';
import 'app_icons.dart';
import 'empty_art.dart';
import 'failure_message.dart';
import 'app_loader.dart';

class LoadingView extends StatelessWidget {
  const LoadingView({super.key});

  @override
  Widget build(BuildContext context) => const Center(child: AppLoader());
}

class EmptyView extends StatelessWidget {
  const EmptyView({
    super.key,
    this.message,
    this.icon = AppIcons.tray,
    this.actionLabel,
    this.onAction,
  });

  /// First line is the title, the rest explains what to do.
  final String? message;
  final IconData icon;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final text = message ?? AppLocalizations.of(context).commonEmpty;
    final split = text.indexOf('\n');
    final muted = theme.textTheme.bodyMedium?.copyWith(
      color: context.colors.mutedForeground,
    );
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            EmptyArt(emptyArtFor(icon)),
            const SizedBox(height: AppSpacing.lg),
            if (split < 0)
              Text(text, style: muted, textAlign: TextAlign.center)
            else ...[
              Text(
                text.substring(0, split),
                style: theme.textTheme.titleMedium,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                text.substring(split + 1),
                style: muted,
                textAlign: TextAlign.center,
              ),
            ],
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: AppSpacing.lg),
              FilledButton(
                style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
                onPressed: onAction,
                child: Text(actionLabel!),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class ErrorView extends StatelessWidget {
  const ErrorView({
    super.key,
    required this.error,
    this.onRetry,
    this.secondaryLabel,
    this.onSecondary,
  });

  /// Any thrown object; non-[AppFailure] values render the generic message.
  final Object error;
  final VoidCallback? onRetry;

  /// A way out when retrying will not help (a screen that depends on a
  /// service that is down).
  final String? secondaryLabel;
  final VoidCallback? onSecondary;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final failure = error is AppFailure
        ? error as AppFailure
        : const AppFailure(type: AppFailureType.unknown);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              AppIcons.cloudSlash,
              size: 40,
              color: Theme.of(context).colorScheme.error,
            ),
            const SizedBox(height: 12),
            Text(failureMessage(l10n, failure), textAlign: TextAlign.center),
            if (onRetry != null) ...[
              const SizedBox(height: 16),
              OutlinedButton(
                style: OutlinedButton.styleFrom(minimumSize: const Size(0, 44)),
                onPressed: onRetry,
                child: Text(l10n.commonRetry),
              ),
            ],
            if (secondaryLabel != null && onSecondary != null)
              TextButton(
                style: TextButton.styleFrom(minimumSize: const Size(0, 44)),
                onPressed: onSecondary,
                child: Text(secondaryLabel!),
              ),
          ],
        ),
      ),
    );
  }
}
