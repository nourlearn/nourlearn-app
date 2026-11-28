import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/session.dart';
import '../../app/theme.dart';
import '../../core/syrian_phone.dart';
import '../../data/auth/auth_repository.dart';
import '../../data/auth/demo_auth.dart';
import '../../widgets/form_page.dart';
import '../../widgets/noor_icon.dart';
import '../../widgets/otp_input.dart';

class CodeArgs {
  const CodeArgs({required this.phone, required this.verificationId});

  final String phone;
  final String verificationId;
}

/// Step 2: the code from the SMS. On success the router moves on by itself
/// (to the profile step for a new student, or home).
class CodeScreen extends ConsumerStatefulWidget {
  const CodeScreen({super.key, required this.args});

  final CodeArgs args;

  static const confirmLabel = 'تأكيد';
  static const resendSeconds = 60;

  @override
  ConsumerState<CodeScreen> createState() => _CodeScreenState();
}

class _CodeScreenState extends ConsumerState<CodeScreen> {
  final _code = TextEditingController();
  late String _verificationId = widget.args.verificationId;
  Timer? _timer;
  int _secondsLeft = CodeScreen.resendSeconds;
  String? _error;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _code.addListener(_onCodeChanged);
    _startTimer();
  }

  /// Rebuild so the confirm button follows the number of digits typed.
  void _onCodeChanged() => setState(() {});

  @override
  void dispose() {
    _timer?.cancel();
    _code.dispose();
    super.dispose();
  }

  void _startTimer() {
    _timer?.cancel();
    _secondsLeft = CodeScreen.resendSeconds;
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return;
      setState(() => _secondsLeft--);
      if (_secondsLeft <= 0) t.cancel();
    });
  }

  Future<void> _verify() async {
    if (_code.text.length != 6 || _loading) return;
    setState(() {
      _error = null;
      _loading = true;
    });
    try {
      await ref.read(sessionProvider.notifier).verifyCode(verificationId: _verificationId, code: _code.text);
    } on AuthException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'حدث خطأ. تأكّد من الاتصال بالإنترنت وحاول مرة أخرى');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _resend() async {
    setState(() {
      _error = null;
      _code.clear();
    });
    try {
      _verificationId = await ref.read(sessionProvider.notifier).sendCode(widget.args.phone);
      if (mounted) setState(_startTimer);
    } on AuthException catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  String _clock(int seconds) {
    final m = seconds ~/ 60;
    final s = (seconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final palette = NoorPalette.of(context);
    final isDemo = ref.watch(authRepositoryProvider).isDemo;

    return FormPage(
      children: [
        const SizedBox(height: 24),
        Text('رمز التأكيد', style: theme.textTheme.headlineMedium?.copyWith(fontSize: 28)),
        const SizedBox(height: 8),
        Text.rich(
          TextSpan(
            text: 'أرسلنا إليك رمزاً من ٦ أرقام على ',
            children: [
              TextSpan(
                text: '\u2066${SyrianPhone.display(widget.args.phone)}\u2069',
                style: TextStyle(color: scheme.onSurface, fontWeight: FontWeight.w700),
              ),
            ],
          ),
          style: TextStyle(fontSize: 16, height: 1.7, color: palette.muted),
        ),
        const SizedBox(height: 28),
        OtpInput(
          controller: _code,
          hasError: _error != null,
          enabled: !_loading,
          onCompleted: (_) => _verify(),
        ),
        const SizedBox(height: 14),
        if (_error != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Text.rich(
              TextSpan(
                children: [
                  WidgetSpan(
                    alignment: PlaceholderAlignment.middle,
                    child: Padding(
                      padding: const EdgeInsetsDirectional.only(end: 6),
                      child: NoorIcon(
                        NoorIcons.alert,
                        size: 16,
                        color: scheme.error,
                        accent: scheme.error,
                        fillOpacity: 0.2,
                      ),
                    ),
                  ),
                  TextSpan(text: _error),
                ],
              ),
              style: TextStyle(fontSize: 13.5, color: scheme.error, height: 1.5),
            ),
          ),
        Row(
          children: [
            Expanded(child: Text('لم يصلك؟', style: TextStyle(fontSize: 14, color: palette.muted))),
            if (_secondsLeft > 0)
              Flexible(
                child: Text(
                  'إعادة الإرسال بعد ${_clock(_secondsLeft)}',
                  textAlign: TextAlign.end,
                  style: TextStyle(fontSize: 14, color: palette.muted),
                ),
              )
            else
              TextButton(
                onPressed: _resend,
                child: Text(
                  'إعادة الإرسال',
                  style: TextStyle(fontWeight: FontWeight.w700, color: palette.accentText),
                ),
              ),
          ],
        ),
        if (isDemo) ...[
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: scheme.surfaceContainer,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: palette.border),
            ),
            child: Row(
              children: [
                NoorIcon(NoorIcons.help, size: 20, color: palette.accentText),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'نسخة تجريبية: لا توجد رسائل حقيقية بعد. الرمز هو ${DemoAuthRepository.code}',
                    style: const TextStyle(fontSize: 13.5, height: 1.5),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
      actions: [
        LoadingButton(
          label: CodeScreen.confirmLabel,
          loading: _loading,
          onPressed: _code.text.length == 6 ? _verify : null,
        ),
        const SizedBox(height: 6),
        TextButton(
          onPressed: () => Navigator.of(context).maybePop(),
          child: Text('تغيير الرقم', style: TextStyle(fontWeight: FontWeight.w700, color: palette.accentText)),
        ),
      ],
    );
  }
}
