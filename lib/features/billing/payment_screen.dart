import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/billing_state.dart';
import '../../app/session.dart';
import '../../app/theme.dart';
import '../../core/digits.dart';
import '../../core/syrian_phone.dart';
import '../../data/billing/billing_repository.dart';
import '../../domain/billing.dart';
import '../../widgets/form_page.dart';
import '../../widgets/noor_fields.dart';
import '../../widgets/noor_icon.dart';
import '../../widgets/segmented.dart';
import 'billing_widgets.dart';

/// Guide section 8: the student transfers with Sham Cash or Syriatel Cash,
/// writes the transaction number, and waits for a staff member to match it.
class PaymentScreen extends ConsumerStatefulWidget {
  const PaymentScreen({super.key, required this.choice});

  final PlanChoice choice;

  static const submitLabel = 'إرسال طلب التفعيل';

  @override
  ConsumerState<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends ConsumerState<PaymentScreen> {
  PaymentMethod _method = PaymentMethod.shamCash;
  final _txn = TextEditingController();
  final _phone = TextEditingController();
  final _promo = TextEditingController();
  String? _txnError;
  String? _phoneError;
  String? _promoError;
  String? _formError;
  int _promoPercent = 0;
  String? _promoApplied;
  bool _checkingPromo = false;
  bool _sending = false;

  @override
  void initState() {
    super.initState();
    final session = ref.read(sessionProvider);
    final phone = session.profile?.phone ?? session.user?.phone;
    final national = phone == null ? null : SyrianPhone.nationalDigits(phone);
    if (national != null) _phone.text = '0$national';
  }

  @override
  void dispose() {
    _txn.dispose();
    _phone.dispose();
    _promo.dispose();
    super.dispose();
  }

  Future<void> _applyPromo() async {
    final code = _promo.text.trim();
    if (code.isEmpty) return;
    setState(() {
      _checkingPromo = true;
      _promoError = null;
    });
    try {
      final p = await ref.read(billingRepositoryProvider).promoPercent(code);
      setState(() {
        _promoPercent = p;
        _promoApplied = code.toUpperCase();
      });
    } on BillingException catch (e) {
      setState(() {
        _promoPercent = 0;
        _promoApplied = null;
        _promoError = e.message;
      });
    } finally {
      if (mounted) setState(() => _checkingPromo = false);
    }
  }

  Future<void> _submit(PriceList prices) async {
    final txnError = validateTransactionNo(_txn.text);
    final phoneError = SyrianPhone.validate(_phone.text);
    setState(() {
      _txnError = txnError;
      _phoneError = phoneError;
      _formError = null;
    });
    if (txnError != null || phoneError != null) return;
    setState(() => _sending = true);
    try {
      await ref.read(billingProvider.notifier).submit(
            choice: widget.choice,
            method: _method,
            transactionNo: _txn.text,
            senderPhone: SyrianPhone.toE164(_phone.text),
            amountSyp: prices.totalSyp(widget.choice, promoPercent: _promoPercent),
            promoCode: _promoApplied,
          );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('وصل طلبك. سيُفعَّل اشتراكك بعد مطابقة التحويل.')),
      );
      context.pushReplacement('/subscription');
    } on BillingException catch (e) {
      setState(() => _formError = e.message);
    } catch (_) {
      setState(() => _formError = 'حدث خطأ، حاول مرة أخرى');
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final palette = NoorPalette.of(context);
    final repo = ref.watch(billingRepositoryProvider);

    return ref.watch(pricesProvider).when(
          loading: () => const Scaffold(body: AsyncStateView()),
          error: (e, _) => Scaffold(body: AsyncStateView(error: e)),
          data: (prices) {
            final amount = prices.totalSyp(widget.choice, promoPercent: _promoPercent);
            Widget step(int n, String title) => Padding(
                  padding: const EdgeInsets.only(top: 22, bottom: 10),
                  child: Row(
                    children: [
                      Container(
                        width: 26,
                        height: 26,
                        decoration: BoxDecoration(color: scheme.primary, shape: BoxShape.circle),
                        alignment: Alignment.center,
                        child: Text(
                          '$n',
                          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5, color: scheme.onPrimary),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Text(title, style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.w700)),
                    ],
                  ),
                );

            return FormPage(
              children: [
                const SizedBox(height: 14),
                const Text('الدفع', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700)),
                const SizedBox(height: 12),
                Panel(
                  highlight: true,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(widget.choice.label, style: const TextStyle(fontSize: 15, height: 1.6)),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Text(
                            formatSyp(amount),
                            style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: palette.accentText),
                          ),
                          const SizedBox(width: 8),
                          if (_promoPercent > 0) Tag('خصم كود $_promoPercent٪'),
                        ],
                      ),
                    ],
                  ),
                ),
                step(1, 'حوّل المبلغ'),
                NoorSegmented(
                  items: [for (final m in PaymentMethod.values) SegmentItem(m.label, icon: NoorIcons.wallet)],
                  index: _method.index,
                  onChanged: (i) => setState(() => _method = PaymentMethod.values[i]),
                ),
                const SizedBox(height: 10),
                Panel(
                  child: Column(
                    children: [
                      CopyRow(label: 'حساب المنصة على ${_method.label}', value: repo.receivingAccount(_method)),
                      Divider(height: 22, color: palette.border),
                      CopyRow(label: 'المبلغ بالضبط', value: '$amount'),
                    ],
                  ),
                ),
                step(2, 'اكتب رقم العملية'),
                NoorTextField(
                  label: 'رقم العملية',
                  controller: _txn,
                  hint: 'من رسالة التأكيد',
                  icon: NoorIcons.file,
                  textDirection: TextDirection.ltr,
                  textAlign: TextAlign.right,
                  errorText: _txnError,
                  onChanged: (_) => setState(() => _txnError = null),
                ),
                const SizedBox(height: 12),
                NoorTextField(
                  label: 'الرقم الذي حوّلت منه',
                  controller: _phone,
                  hint: '09XX XXX XXX',
                  icon: NoorIcons.phone,
                  trailing: const CountryCodeChip(),
                  keyboardType: TextInputType.phone,
                  textDirection: TextDirection.ltr,
                  textAlign: TextAlign.right,
                  inputFormatters: const [DigitsOnlyFormatter(maxLength: 10)],
                  errorText: _phoneError,
                  helperText: 'نطابق التحويل مع هذا الرقم، ويصبح رقمك المؤكَّد.',
                  onChanged: (_) => setState(() => _phoneError = null),
                ),
                const SizedBox(height: 12),
                Panel(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  child: Row(
                    children: [
                      NoorIcon(NoorIcons.camera, size: 22, color: palette.muted),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'صورة الإيصال (اختياري): تُضاف عند ربط الخادم.',
                          style: TextStyle(fontSize: 13.5, color: palette.muted),
                        ),
                      ),
                    ],
                  ),
                ),
                step(3, 'هل لديك كود خصم؟'),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: NoorTextField(
                        label: 'كود الخصم',
                        controller: _promo,
                        hint: 'اختياري',
                        textDirection: TextDirection.ltr,
                        textAlign: TextAlign.right,
                        errorText: _promoError,
                        valid: _promoApplied != null,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Padding(
                      padding: const EdgeInsets.only(top: 26),
                      child: SizedBox(
                        width: 88,
                        child: OutlinedButton(
                          onPressed: _checkingPromo ? null : _applyPromo,
                          child: const Text('تطبيق'),
                        ),
                      ),
                    ),
                  ],
                ),
                if (repo.isDemo) ...[
                  const SizedBox(height: 8),
                  Text('تجربة: كود الخصم NOOR10', style: TextStyle(fontSize: 13, color: palette.muted)),
                ],
                if (_formError != null) ...[
                  const SizedBox(height: 14),
                  Text(_formError!, style: TextStyle(color: scheme.error, fontSize: 14.5)),
                ],
              ],
              actions: [
                LoadingButton(
                  label: PaymentScreen.submitLabel,
                  loading: _sending,
                  onPressed: () => _submit(prices),
                ),
                const SizedBox(height: 8),
                Text(
                  'التفعيل يدوي من فريق المنصة، عادةً خلال ساعات.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 13, color: palette.muted),
                ),
              ],
            );
          },
        );
  }
}
