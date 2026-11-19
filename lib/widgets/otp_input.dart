import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../app/theme.dart';
import '../core/digits.dart';

/// Six boxes for the SMS code, left to right like the code in the message.
/// One invisible text field sits on top, so typing, pasting and the SMS
/// autofill all work; Arabic-Indic digits are accepted.
class OtpInput extends StatefulWidget {
  const OtpInput({
    super.key,
    required this.controller,
    this.length = 6,
    this.onCompleted,
    this.hasError = false,
    this.enabled = true,
  });

  final TextEditingController controller;
  final int length;
  final ValueChanged<String>? onCompleted;
  final bool hasError;
  final bool enabled;

  @override
  State<OtpInput> createState() => _OtpInputState();
}

class _OtpInputState extends State<OtpInput> {
  final _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    _focus.addListener(_refresh);
    widget.controller.addListener(_refresh);
  }

  @override
  void didUpdateWidget(OtpInput old) {
    super.didUpdateWidget(old);
    if (old.controller != widget.controller) {
      old.controller.removeListener(_refresh);
      widget.controller.addListener(_refresh);
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_refresh);
    _focus.dispose();
    super.dispose();
  }

  void _refresh() => setState(() {});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final palette = NoorPalette.of(context);
    final code = widget.controller.text;
    final active = _focus.hasFocus ? math.min(code.length, widget.length - 1) : -1;

    Widget box(int i) {
      final isActive = i == active && widget.enabled;
      final filled = i < code.length;
      final borderColor = widget.hasError
          ? scheme.error
          : isActive
              ? scheme.primary
              : filled
                  ? palette.muted.withValues(alpha: 0.5)
                  : palette.border;
      return Expanded(
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 140),
          height: 60,
          margin: const EdgeInsets.symmetric(horizontal: 4),
          decoration: BoxDecoration(
            color: scheme.surfaceContainer,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: borderColor, width: isActive || widget.hasError ? 1.5 : 1),
            boxShadow: [
              if (isActive) BoxShadow(color: scheme.primary.withValues(alpha: 0.16), spreadRadius: 4),
            ],
          ),
          alignment: Alignment.center,
          child: filled
              ? Text(code[i], style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w700))
              : isActive
                  ? Container(width: 2, height: 24, color: scheme.primary)
                  : null,
        ),
      );
    }

    return Semantics(
      label: 'رمز التأكيد من ${widget.length} أرقام',
      textField: true,
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: Stack(
          children: [
            Row(children: [for (var i = 0; i < widget.length; i++) box(i)]),
            Positioned.fill(
              child: Opacity(
                opacity: 0,
                child: TextField(
                  controller: widget.controller,
                  focusNode: _focus,
                  enabled: widget.enabled,
                  autofocus: true,
                  keyboardType: TextInputType.number,
                  autofillHints: const [AutofillHints.oneTimeCode],
                  inputFormatters: [DigitsOnlyFormatter(maxLength: widget.length)],
                  showCursor: false,
                  enableInteractiveSelection: true,
                  decoration: const InputDecoration.collapsed(hintText: null),
                  onChanged: (value) {
                    if (value.length == widget.length) widget.onCompleted?.call(value);
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
