import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app/theme.dart';
import 'noor_icon.dart';

/// The shared look of every input: idle, focused (accent border and soft
/// glow), error (red border and a message under it) and valid (a check).
class NoorFieldFrame extends StatelessWidget {
  const NoorFieldFrame({
    super.key,
    required this.label,
    required this.child,
    this.icon,
    this.trailing,
    this.focused = false,
    this.errorText,
    this.helperText,
    this.valid = false,
  });

  final String label;
  final Widget child;
  final NoorIcons? icon;
  final Widget? trailing;
  final bool focused;
  final String? errorText;
  final String? helperText;
  final bool valid;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final palette = NoorPalette.of(context);
    final hasError = errorText != null;
    final borderColor = hasError
        ? scheme.error
        : focused
            ? scheme.primary
            : palette.border;
    final iconColor = hasError
        ? scheme.error
        : focused
            ? palette.accentText
            : palette.muted;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(label, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          height: 58,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            color: scheme.surfaceContainer,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: borderColor, width: focused || hasError ? 1.5 : 1),
            boxShadow: [
              if (focused || hasError)
                BoxShadow(
                  color: (hasError ? scheme.error : scheme.primary).withValues(alpha: 0.16),
                  spreadRadius: 4,
                ),
            ],
          ),
          child: Row(
            children: [
              if (icon != null) ...[
                NoorIcon(icon!, size: 22, color: iconColor),
                const SizedBox(width: 12),
              ],
              Expanded(child: child),
              if (valid && !hasError) ...[
                const SizedBox(width: 8),
                NoorIcon(NoorIcons.check, size: 20, color: palette.accentText, fillOpacity: 0.3),
              ],
              if (trailing != null) ...[const SizedBox(width: 8), trailing!],
            ],
          ),
        ),
        if (hasError)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                NoorIcon(NoorIcons.alert, size: 16, color: scheme.error, accent: scheme.error, fillOpacity: 0.2),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(errorText!, style: TextStyle(fontSize: 13, color: scheme.error, height: 1.4)),
                ),
              ],
            ),
          )
        else if (helperText != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(helperText!, style: TextStyle(fontSize: 13, color: palette.muted, height: 1.4)),
          ),
      ],
    );
  }
}

class NoorTextField extends StatefulWidget {
  const NoorTextField({
    super.key,
    required this.label,
    this.controller,
    this.hint,
    this.icon,
    this.trailing,
    this.errorText,
    this.helperText,
    this.valid = false,
    this.keyboardType,
    this.textDirection,
    this.textAlign = TextAlign.start,
    this.inputFormatters,
    this.onChanged,
    this.onSubmitted,
    this.autofocus = false,
    this.textInputAction,
    this.autofillHints,
    this.maxLines = 1,
  });

  final String label;
  final TextEditingController? controller;
  final int maxLines;
  final String? hint;
  final NoorIcons? icon;
  final Widget? trailing;
  final String? errorText;
  final String? helperText;
  final bool valid;
  final TextInputType? keyboardType;
  final TextDirection? textDirection;
  final TextAlign textAlign;
  final List<TextInputFormatter>? inputFormatters;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final bool autofocus;
  final TextInputAction? textInputAction;
  final Iterable<String>? autofillHints;

  @override
  State<NoorTextField> createState() => _NoorTextFieldState();
}

class _NoorTextFieldState extends State<NoorTextField> {
  final _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    _focus.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = NoorPalette.of(context);
    return NoorFieldFrame(
      label: widget.label,
      icon: widget.icon,
      trailing: widget.trailing,
      focused: _focus.hasFocus,
      errorText: widget.errorText,
      helperText: widget.helperText,
      valid: widget.valid,
      child: TextField(
        controller: widget.controller,
        focusNode: _focus,
        autofocus: widget.autofocus,
        keyboardType: widget.keyboardType,
        textDirection: widget.textDirection,
        textAlign: widget.textAlign,
        inputFormatters: widget.inputFormatters,
        onChanged: widget.onChanged,
        onSubmitted: widget.onSubmitted,
        textInputAction: widget.textInputAction,
        autofillHints: widget.autofillHints,
        maxLines: widget.maxLines,
        minLines: 1,
        cursorColor: Theme.of(context).colorScheme.primary,
        style: const TextStyle(fontSize: 17),
        decoration: InputDecoration.collapsed(
          hintText: widget.hint,
          hintStyle: TextStyle(fontSize: 16, color: palette.muted.withValues(alpha: 0.7)),
        ),
      ),
    );
  }
}

/// A field that opens a list to pick from (governorate, specialization…).
class NoorSelectField extends StatelessWidget {
  const NoorSelectField({
    super.key,
    required this.label,
    required this.hint,
    required this.options,
    required this.onSelected,
    this.value,
    this.icon,
    this.errorText,
  });

  final String label;
  final String hint;
  final List<String> options;
  final ValueChanged<String> onSelected;
  final String? value;
  final NoorIcons? icon;
  final String? errorText;

  Future<void> _open(BuildContext context) async {
    final picked = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).colorScheme.surfaceContainer,
      builder: (context) => _OptionsSheet(title: label, options: options, selected: value),
    );
    if (picked != null) onSelected(picked);
  }

  @override
  Widget build(BuildContext context) {
    final palette = NoorPalette.of(context);
    return Semantics(
      button: true,
      label: label,
      value: value,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => _open(context),
        child: NoorFieldFrame(
          label: label,
          icon: icon,
          errorText: errorText,
          valid: value != null,
          trailing: NoorIcon(NoorIcons.forward, size: 18, color: palette.muted),
          child: Text(
            value ?? hint,
            overflow: TextOverflow.ellipsis,
            style: value == null
                ? TextStyle(fontSize: 16, color: palette.muted.withValues(alpha: 0.7))
                : const TextStyle(fontSize: 17),
          ),
        ),
      ),
    );
  }
}

class _OptionsSheet extends StatelessWidget {
  const _OptionsSheet({required this.title, required this.options, this.selected});

  final String title;
  final List<String> options;
  final String? selected;

  @override
  Widget build(BuildContext context) {
    final palette = NoorPalette.of(context);
    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.75),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
            child: Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
          ),
          Flexible(
            child: ListView(
              shrinkWrap: true,
              padding: const EdgeInsets.only(bottom: 24),
              children: [
                for (final option in options)
                  ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 20),
                    title: Text(option, style: const TextStyle(fontSize: 16)),
                    trailing: option == selected
                        ? NoorIcon(NoorIcons.check, size: 22, color: palette.accentText, fillOpacity: 0.3)
                        : null,
                    onTap: () => Navigator.of(context).pop(option),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// "+963" inside the phone field.
class CountryCodeChip extends StatelessWidget {
  const CountryCodeChip({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(10),
      ),
      child: const Text(
        '+963',
        textDirection: TextDirection.ltr,
        style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
      ),
    );
  }
}
