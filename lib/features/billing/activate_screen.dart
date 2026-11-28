import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/billing_state.dart';
import '../../app/theme.dart';
import '../../data/billing/billing_repository.dart';
import '../../domain/billing.dart';
import '../../widgets/form_page.dart';
import '../../widgets/noor_fields.dart';
import '../../widgets/noor_icon.dart';
import 'billing_widgets.dart';

/// Institute students (and grants) type the code the administration gave them.
class ActivateScreen extends ConsumerStatefulWidget {
  const ActivateScreen({super.key});

  static const submitLabel = 'تفعيل';

  @override
  ConsumerState<ActivateScreen> createState() => _ActivateScreenState();
}

class _UpperCase extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) =>
      newValue.copyWith(text: newValue.text.toUpperCase());
}

class _ActivateScreenState extends ConsumerState<ActivateScreen> {
  final _code = TextEditingController();
  String? _error;
  bool _loading = false;
  Subscription? _done;

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _redeem() async {
    if (_code.text.trim().isEmpty) {
      setState(() => _error = 'اكتب الكود');
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final sub = await ref.read(billingProvider.notifier).redeem(_code.text);
      setState(() => _done = sub);
    } on BillingException catch (e) {
      setState(() => _error = e.message);
    } catch (_) {
      setState(() => _error = 'حدث خطأ، حاول مرة أخرى');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = NoorPalette.of(context);
    final done = _done;
    if (done != null) {
      return FormPage(
        showBack: false,
        children: [
          const SizedBox(height: 60),
          Center(
            child: Container(
              width: 84,
              height: 84,
              decoration: BoxDecoration(color: Theme.of(context).colorScheme.primary, shape: BoxShape.circle),
              alignment: Alignment.center,
              child: NoorIcon(NoorIcons.check, size: 42, color: Theme.of(context).colorScheme.onPrimary, fillOpacity: 0),
            ),
          ),
          const SizedBox(height: 20),
          const Text('تم تفعيل اشتراكك', textAlign: TextAlign.center, style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          Text(
            '${done.label}\nحتى ${shortDate(done.endsAt)}',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 15, height: 1.7, color: palette.muted),
          ),
        ],
        actions: [FilledButton(onPressed: () => context.go('/'), child: const Text('ابدأ الدروس'))],
      );
    }
    return FormPage(
      children: [
        const SizedBox(height: 20),
        const Text('كود التفعيل', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        Text(
          'إذا كنت طالباً في المعهد أو حصلت على منحة، تعطيك الإدارة كوداً يفعّل اشتراكك مباشرة.',
          style: TextStyle(fontSize: 15, height: 1.7, color: palette.muted),
        ),
        const SizedBox(height: 24),
        NoorTextField(
          label: 'الكود',
          controller: _code,
          hint: 'NOOR-XXXX-XXXX',
          icon: NoorIcons.lock,
          textDirection: TextDirection.ltr,
          textAlign: TextAlign.right,
          inputFormatters: [_UpperCase()],
          errorText: _error,
          autofocus: true,
          onChanged: (_) => setState(() => _error = null),
          onSubmitted: (_) => _redeem(),
        ),
        if (ref.watch(billingRepositoryProvider).isDemo) ...[
          const SizedBox(height: 10),
          Text('تجربة: الأكواد NOOR-1111 و NOOR-2222 و NOOR-3333', style: TextStyle(fontSize: 13, color: palette.muted)),
        ],
      ],
      actions: [LoadingButton(label: ActivateScreen.submitLabel, loading: _loading, onPressed: _redeem)],
    );
  }
}
