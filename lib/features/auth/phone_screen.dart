import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/session.dart';
import '../../app/theme.dart';
import '../../core/digits.dart';
import '../../core/syrian_phone.dart';
import '../../data/auth/auth_repository.dart';
import '../../widgets/brand_mark.dart';
import '../../widgets/form_page.dart';
import '../../widgets/noor_fields.dart';
import '../../widgets/noor_icon.dart';
import 'code_screen.dart';

/// Step 1: the student's mobile number. The same screen signs up and signs in.
class PhoneScreen extends ConsumerStatefulWidget {
  const PhoneScreen({super.key});

  static const sendLabel = 'إرسال الرمز';

  @override
  ConsumerState<PhoneScreen> createState() => _PhoneScreenState();
}

class _PhoneScreenState extends ConsumerState<PhoneScreen> {
  final _phone = TextEditingController();
  String? _error;
  bool _loading = false;

  @override
  void dispose() {
    _phone.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final error = SyrianPhone.validate(_phone.text);
    if (error != null) {
      setState(() => _error = error);
      return;
    }
    final phone = SyrianPhone.toE164(_phone.text);
    setState(() {
      _error = null;
      _loading = true;
    });
    try {
      final verificationId = await ref.read(sessionProvider.notifier).sendCode(phone);
      if (!mounted) return;
      context.push('/auth/code', extra: CodeArgs(phone: phone, verificationId: verificationId));
    } on AuthException catch (e) {
      setState(() => _error = e.message);
    } catch (_) {
      setState(() => _error = 'تعذّر إرسال الرمز. تأكّد من الاتصال بالإنترنت وحاول مرة أخرى');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = NoorPalette.of(context);
    final valid = SyrianPhone.nationalDigits(_phone.text) != null;

    return FormPage(
      children: [
        const SizedBox(height: 12),
        const Align(alignment: AlignmentDirectional.centerStart, child: BrandMark(size: 40)),
        const SizedBox(height: 36),
        Text('أهلاً بك', style: theme.textTheme.headlineMedium?.copyWith(fontSize: 30)),
        const SizedBox(height: 8),
        Text(
          'سجّل برقم هاتفك. إذا كان لديك حساب، تدخل إليه بالرقم نفسه.',
          style: TextStyle(fontSize: 16, height: 1.7, color: palette.muted),
        ),
        const SizedBox(height: 28),
        NoorTextField(
          label: 'رقم الهاتف',
          controller: _phone,
          hint: '09XX XXX XXX',
          icon: NoorIcons.phone,
          trailing: const CountryCodeChip(),
          keyboardType: TextInputType.phone,
          textDirection: TextDirection.ltr,
          textAlign: TextAlign.right,
          inputFormatters: const [DigitsOnlyFormatter(maxLength: 10)],
          autofillHints: const [AutofillHints.telephoneNumberNational],
          autofocus: true,
          textInputAction: TextInputAction.done,
          errorText: _error,
          helperText: 'سيصلك رمز تأكيد برسالة نصية',
          valid: valid,
          onChanged: (_) => setState(() => _error = null),
          onSubmitted: (_) => _send(),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            NoorIcon(NoorIcons.devices, size: 18, color: palette.muted),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'يعمل الحساب على جهازين: هاتفك وحاسوبك',
                style: TextStyle(fontSize: 13.5, color: palette.muted),
              ),
            ),
          ],
        ),
      ],
      actions: [
        LoadingButton(label: PhoneScreen.sendLabel, loading: _loading, onPressed: _send),
        const SizedBox(height: 14),
        Text(
          'بالمتابعة، أنت توافق على شروط الاستخدام وسياسة الخصوصية',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 13, color: palette.muted, height: 1.6),
        ),
      ],
    );
  }
}
