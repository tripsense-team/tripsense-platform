import 'package:flutter/material.dart';

import '../../app/design/app_tokens.dart';
import 'app_buttons.dart';
import 'app_icons.dart';

/// The message box shape shared by chat, comments and the planner: a pill as
/// tall as the send button beside it.
InputDecoration composerDecoration(BuildContext context, String hint) {
  final colors = context.colors;
  OutlineInputBorder border(Color color) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(24),
    borderSide: BorderSide(color: color),
  );
  return InputDecoration(
    hintText: hint,
    counterText: '',
    isDense: true,
    contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
    enabledBorder: border(colors.input),
    focusedBorder: border(colors.primary),
    disabledBorder: border(colors.border),
  );
}

/// Paper plane, the messaging send mark; dimmed until there is text to send.
class SendButton extends StatelessWidget {
  const SendButton({
    super.key,
    required this.controller,
    required this.tooltip,
    required this.onSend,
    this.allowEmpty = false,
  });

  final TextEditingController controller;
  final String tooltip;

  /// True when there is something to send besides the typed text.
  final bool allowEmpty;

  /// Null while a message is already on its way.
  final VoidCallback? onSend;

  @override
  Widget build(BuildContext context) =>
      ValueListenableBuilder<TextEditingValue>(
        valueListenable: controller,
        builder: (context, value, _) => RoundIconButton(
          size: 48,
          tooltip: tooltip,
          onPressed: value.text.trim().isEmpty && !allowEmpty ? null : onSend,
          icon: const Icon(AppIcons.paperPlaneTiltFill),
        ),
      );
}
