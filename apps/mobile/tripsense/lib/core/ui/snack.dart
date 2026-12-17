import 'package:flutter/material.dart';

import '../../l10n/gen/app_localizations.dart';
import '../errors/app_failure.dart';
import 'app_dialog.dart';
import 'failure_message.dart';

/// Safe, localized message for any thrown object (never raw error text).
String messageFor(BuildContext context, Object error) {
  final failure = error is AppFailure
      ? error
      : const AppFailure(type: AppFailureType.unknown);
  return failureMessage(AppLocalizations.of(context), failure);
}

void showFailureSnack(BuildContext context, Object error) =>
    showTextSnack(context, messageFor(context, error));

void showTextSnack(BuildContext context, String message) =>
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));

/// Yes/no confirmation dialog; true only when confirmed.
Future<bool> confirmDialog(
  BuildContext context, {
  required String title,
  String? body,
  required String confirmLabel,
  // Set it when the action itself is a cancellation: "Cancel" next to
  // "Cancel booking" does not say which one keeps the booking.
  String? dismissLabel,
}) async {
  final l10n = AppLocalizations.of(context);
  final result = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AppDialog(
      title: Text(title),
      content: body == null ? null : Text(body),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext, false),
          child: Text(dismissLabel ?? l10n.commonCancel),
        ),
        TextButton(
          onPressed: () => Navigator.pop(dialogContext, true),
          child: Text(confirmLabel),
        ),
      ],
    ),
  );
  return result ?? false;
}
