import 'dart:math' as math;

import '../../domain/billing.dart';
import 'billing_repository.dart';

/// In-memory billing so every screen can be tried before Firebase exists.
///
/// Seeded with institute codes NOOR-1111, NOOR-2222, NOOR-3333, the promo code
/// NOOR10, and two other students' requests waiting for the staff.
class DemoBillingRepository implements BillingRepository {
  DemoBillingRepository({this.delay = const Duration(milliseconds: 300)}) {
    final now = DateTime.now();
    const intensive = PlanChoice(
      trackId: 'intensive',
      trackTitle: 'المكثّفات',
      scope: PlanScope.bundle,
      tier: PlanTier.standard,
      period: PlanPeriod.quarter,
    );
    const physics = PlanChoice(
      trackId: 'intensive',
      trackTitle: 'المكثّفات',
      scope: PlanScope.subject,
      subjectId: 'intensive-physics',
      subjectTitle: 'الفيزياء',
      tier: PlanTier.premium,
      period: PlanPeriod.month,
    );
    _payments.addAll([
      PaymentRequest(
        id: 'p-seed-1',
        userId: 'student-rama',
        studentName: 'راما الأحمد',
        choice: intensive,
        method: PaymentMethod.shamCash,
        transactionNo: 'SC7731902',
        senderPhone: '+963944123456',
        amountSyp: _prices.totalSyp(intensive),
        createdAt: now.subtract(const Duration(hours: 3)),
      ),
      PaymentRequest(
        id: 'p-seed-2',
        userId: 'student-omar',
        studentName: 'عمر الحلبي',
        choice: physics,
        method: PaymentMethod.syriatelCash,
        transactionNo: '58820017',
        senderPhone: '+963933987654',
        amountSyp: _prices.totalSyp(physics),
        createdAt: now.subtract(const Duration(minutes: 40)),
      ),
    ]);
    for (final c in ['NOOR-1111', 'NOOR-2222', 'NOOR-3333']) {
      _codes[c] = ActivationCode(
        code: c,
        trackId: 'intensive',
        months: 3,
        tier: PlanTier.standard,
        createdAt: now,
        note: 'طلاب المعهد (تجربة)',
      );
    }
    _subs.add(
      Subscription(
        id: 's-seed-1',
        userId: 'student-lana',
        trackId: 'full',
        tier: PlanTier.premium,
        startsAt: now.subtract(const Duration(days: 12)),
        endsAt: now.add(const Duration(days: 18)),
        source: GrantSource.payment,
        label: 'كل مواد المنهاج الكامل · مميّزة · شهر',
      ),
    );
  }

  final Duration delay;

  PriceList _prices = const PriceList(
    subjectUsd: {PlanTier.standard: 6, PlanTier.premium: 9},
    bundleUsd: {PlanTier.standard: 25, PlanTier.premium: 35},
    foundationBundleUsd: {PlanTier.standard: 12, PlanTier.premium: 17},
    sypPerUsd: 150,
  );

  final List<PaymentRequest> _payments = [];
  final List<Subscription> _subs = [];
  final Map<String, ActivationCode> _codes = {};
  final Map<String, PromoCode> _promos = {'NOOR10': const PromoCode(code: 'NOOR10', percent: 10)};
  final _random = math.Random();
  int _seq = 0;

  Future<void> _wait() => Future<void>.delayed(delay);

  String _id(String prefix) => '$prefix-${DateTime.now().microsecondsSinceEpoch}-${_seq++}';

  @override
  bool get isDemo => true;

  @override
  String receivingAccount(PaymentMethod method) =>
      _prices.accounts[method] ??
      switch (method) {
        PaymentMethod.shamCash => 'NOOR-SC-0000 (تجريبي)',
        PaymentMethod.syriatelCash => '0900 000 000 (تجريبي)',
      };

  @override
  Future<PriceList> prices() async {
    await _wait();
    return _prices;
  }

  @override
  Future<int> promoPercent(String code) async {
    await _wait();
    final p = _promos[code.trim().toUpperCase()];
    if (p == null || !p.validAt(DateTime.now())) throw const BillingException('كود الخصم غير صحيح أو انتهت مدته');
    return p.percent;
  }

  @override
  Future<BillingState> load(String userId) async {
    await _wait();
    return BillingState(
      subscriptions: _subs.where((s) => s.userId == userId).toList(),
      payments: _payments.where((p) => p.userId == userId).toList().reversed.toList(),
    );
  }

  @override
  Future<PaymentRequest> submitPayment({
    required String userId,
    required String studentName,
    required PlanChoice choice,
    required PaymentMethod method,
    required String transactionNo,
    required String senderPhone,
    required int amountSyp,
    String? promoCode,
  }) async {
    await _wait();
    final no = transactionNo.trim().toUpperCase();
    if (_payments.any((p) => p.transactionNo.toUpperCase() == no && p.status != PaymentStatus.rejected)) {
      throw const BillingException('رقم العملية هذا مستخدم في طلب آخر');
    }
    final request = PaymentRequest(
      id: _id('p'),
      userId: userId,
      studentName: studentName,
      choice: choice,
      method: method,
      transactionNo: no,
      senderPhone: senderPhone,
      amountSyp: amountSyp,
      createdAt: DateTime.now(),
      promoCode: promoCode,
    );
    _payments.add(request);
    return request;
  }

  Subscription _subscribe({
    required String userId,
    required String trackId,
    required Set<String> subjectIds,
    required PlanTier tier,
    required int months,
    required GrantSource source,
    required String label,
  }) {
    final now = DateTime.now();
    final sub = Subscription(
      id: _id('s'),
      userId: userId,
      trackId: trackId,
      subjectIds: subjectIds,
      tier: tier,
      startsAt: now,
      endsAt: now.add(Duration(days: 30 * months)),
      source: source,
      label: label,
    );
    _subs.add(sub);
    return sub;
  }

  @override
  Future<Subscription> redeemCode(String userId, String code) async {
    await _wait();
    final key = code.trim().toUpperCase();
    final found = _codes[key];
    if (found == null) throw const BillingException('الكود غير صحيح. تأكّد منه لدى إدارة المعهد');
    if (found.used) throw const BillingException('هذا الكود مستخدم من قبل');
    _codes[key] = found.useBy(userId);
    return _subscribe(
      userId: userId,
      trackId: found.trackId,
      subjectIds: const {},
      tier: found.tier,
      months: found.months,
      source: GrantSource.institute,
      label: 'تفعيل المعهد · ${found.tier.label} · ${found.months} أشهر',
    );
  }

  @override
  Future<List<PaymentRequest>> payments({PaymentStatus? status}) async {
    await _wait();
    final list = status == null ? [..._payments] : _payments.where((p) => p.status == status).toList();
    list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  int _indexOf(String paymentId) {
    final i = _payments.indexWhere((p) => p.id == paymentId);
    if (i < 0) throw const BillingException('الطلب غير موجود');
    if (_payments[i].status != PaymentStatus.pending) throw const BillingException('عولج الطلب من قبل');
    return i;
  }

  @override
  Future<void> approvePayment(String paymentId) async {
    await _wait();
    final i = _indexOf(paymentId);
    final p = _payments[i];
    _payments[i] = p.copyWith(status: PaymentStatus.approved);
    final c = p.choice;
    _subscribe(
      userId: p.userId,
      trackId: c.trackId,
      subjectIds: c.scope == PlanScope.subject && c.subjectId != null ? {c.subjectId!} : const {},
      tier: c.tier,
      months: c.period.months,
      source: GrantSource.payment,
      label: c.label,
    );
  }

  @override
  Future<void> rejectPayment(String paymentId, String reason) async {
    await _wait();
    final i = _indexOf(paymentId);
    _payments[i] = _payments[i].copyWith(status: PaymentStatus.rejected, rejectReason: reason);
  }

  @override
  Future<List<ActivationCode>> codes() async {
    await _wait();
    final list = _codes.values.toList();
    list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  String _newCode() {
    const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    while (true) {
      final body = List.generate(8, (_) => chars[_random.nextInt(chars.length)]).join();
      final code = 'NOOR-${body.substring(0, 4)}-${body.substring(4)}';
      if (!_codes.containsKey(code)) return code;
    }
  }

  @override
  Future<List<ActivationCode>> generateCodes({
    required String trackId,
    required int months,
    required PlanTier tier,
    required int count,
    String? note,
  }) async {
    await _wait();
    final now = DateTime.now();
    final made = [
      for (var i = 0; i < count; i++)
        ActivationCode(code: _newCode(), trackId: trackId, months: months, tier: tier, createdAt: now, note: note),
    ];
    for (final c in made) {
      _codes[c.code] = c;
    }
    return made;
  }

  @override
  Future<void> updatePrices(PriceList prices) async {
    await _wait();
    _prices = prices.copyWith(updatedAt: DateTime.now());
  }

  @override
  Future<List<PromoCode>> promos() async {
    await _wait();
    return _promos.values.toList();
  }

  @override
  Future<void> savePromo(PromoCode promo) async {
    await _wait();
    _promos[promo.code] = promo;
  }

  @override
  Future<List<Subscription>> allSubscriptions() async {
    await _wait();
    final list = [..._subs];
    list.sort((a, b) => b.startsAt.compareTo(a.startsAt));
    return list;
  }

  @override
  Future<void> setFrozen(String subscriptionId, bool frozen) async {
    await _wait();
    final i = _subs.indexWhere((s) => s.id == subscriptionId);
    if (i < 0) return;
    final s = _subs[i];
    if (s.frozen == frozen) return;
    final now = DateTime.now();
    // Freezing keeps the remaining days: they are added back when unfrozen.
    if (frozen) {
      _subs[i] = s.copyWith(frozen: true, endsAt: now.add(s.endsAt.difference(now)));
      _frozenAt[s.id] = now;
    } else {
      final since = _frozenAt.remove(s.id) ?? now;
      _subs[i] = s.copyWith(frozen: false, endsAt: s.endsAt.add(now.difference(since)));
    }
  }

  final Map<String, DateTime> _frozenAt = {};
}
