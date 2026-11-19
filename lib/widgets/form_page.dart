import 'package:flutter/material.dart';

import 'noor_icon.dart';

/// A full-height form: content on top, actions pinned to the bottom when
/// there is room, and everything scrolls when the keyboard is up.
class FormPage extends StatelessWidget {
  const FormPage({super.key, required this.children, required this.actions, this.showBack = true});

  final List<Widget> children;
  final List<Widget> actions;
  final bool showBack;

  @override
  Widget build(BuildContext context) {
    final canPop = Navigator.of(context).canPop();
    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            child: Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: 460, minHeight: constraints.maxHeight),
                child: IntrinsicHeight(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (showBack && canPop)
                          const Align(alignment: AlignmentDirectional.centerStart, child: NoorBackButton()),
                        ...children,
                        const Spacer(),
                        const SizedBox(height: 24),
                        ...actions,
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class NoorBackButton extends StatelessWidget {
  const NoorBackButton({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      button: true,
      label: 'رجوع',
      child: Material(
        color: scheme.surfaceContainer,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: scheme.outline),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () => Navigator.of(context).maybePop(),
          child: const SizedBox(
            width: 44,
            height: 44,
            child: Center(child: NoorIcon(NoorIcons.back, size: 20)),
          ),
        ),
      ),
    );
  }
}

/// A filled button that shows a small spinner while [loading].
class LoadingButton extends StatelessWidget {
  const LoadingButton({super.key, required this.label, required this.onPressed, this.loading = false});

  final String label;
  final VoidCallback? onPressed;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return FilledButton(
      onPressed: loading ? null : onPressed,
      style: FilledButton.styleFrom(
        disabledBackgroundColor: loading ? scheme.primary : null,
        disabledForegroundColor: loading ? scheme.onPrimary : null,
      ),
      child: loading
          ? SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(strokeWidth: 2.4, color: scheme.onPrimary),
            )
          : Text(label),
    );
  }
}
