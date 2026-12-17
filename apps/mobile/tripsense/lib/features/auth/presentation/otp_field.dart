import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../app/design/app_tokens.dart';
import 'auth_form_support.dart';

/// A code entry drawn as one box per digit. It is a single text field laid
/// over the boxes, so paste, backspace and SMS or email autofill work as usual.
class OtpField extends StatefulWidget {
  const OtpField({
    super.key,
    required this.controller,
    required this.label,
    this.validator,
    this.onSubmitted,
    this.textInputAction = TextInputAction.done,
  });

  /// [TextInputAction.next] when another field follows the code.
  final TextInputAction textInputAction;

  final TextEditingController controller;

  /// Read by screen readers; the boxes themselves carry no text label.
  final String label;
  final FormFieldValidator<String>? validator;
  final VoidCallback? onSubmitted;

  @override
  State<OtpField> createState() => _OtpFieldState();
}

class _OtpFieldState extends State<OtpField> {
  static const _height = 58.0;

  final _focus = FocusNode();

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    const none = OutlineInputBorder(borderSide: BorderSide.none);
    return Stack(
      children: [
        ExcludeSemantics(
          child: ListenableBuilder(
            listenable: Listenable.merge([widget.controller, _focus]),
            builder: (context, _) {
              final code = widget.controller.text;
              final active = code.length.clamp(0, otpLength - 1);
              return Row(
                children: [
                  for (var i = 0; i < otpLength; i++) ...[
                    if (i > 0) const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Container(
                        height: _height,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: colors.muted,
                          borderRadius: BorderRadius.circular(AppRadius.thumb),
                          border: _focus.hasFocus && i == active
                              ? Border.all(color: colors.primary, width: 1.5)
                              : Border.all(color: colors.input),
                        ),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            i < code.length ? code[i] : '',
                            style: Theme.of(context).textTheme.headlineSmall,
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              );
            },
          ),
        ),
        Semantics(
          label: widget.label,
          child: TextFormField(
            controller: widget.controller,
            focusNode: _focus,
            autofocus: true,
            keyboardType: TextInputType.number,
            textInputAction: widget.textInputAction,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(otpLength),
            ],
            autofillHints: const [AutofillHints.oneTimeCode],
            showCursor: false,
            style: const TextStyle(color: Colors.transparent, height: 1),
            decoration: const InputDecoration(
              filled: false,
              isDense: true,
              // Makes the tappable field as tall as the boxes; an error
              // message then lands right under them.
              contentPadding: EdgeInsets.symmetric(
                vertical: (_height - 16) / 2,
              ),
              border: none,
              enabledBorder: none,
              focusedBorder: none,
              errorBorder: none,
              focusedErrorBorder: none,
              errorMaxLines: 2,
            ),
            validator: widget.validator,
            onFieldSubmitted: (_) => widget.onSubmitted?.call(),
          ),
        ),
      ],
    );
  }
}
