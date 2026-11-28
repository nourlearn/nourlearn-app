import 'dart:math' as math;

import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/billing.dart';
import '../billing/billing_repository.dart';
import 'billing_codec.dart';

/// Payments, subscriptions, institute codes and prices in Firestore.
///
/// Works on the free plan (no Cloud Functions): firestore.rules guard every
/// write. A student may only create their own pending payment (with a
/// txns/{number} marker so one transfer can't be used twice) and redeem an
/// unused code into exactly the subscription it describes. Approving,
/// rejecting, codes, prices and freezing are for the administration.
class FirestoreBillingRepository implements BillingRepository {
  FirestoreBillingRepository({FirebaseFirestore? db}) : _db = db ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;
  final _random = math.Random.secure();

  /// Last prices read, for the synchronous [receivingAccount].
  PriceList _prices = defaultPrices;

  CollectionReference<Map<String, dynamic>> get _payments => _db.collection('payments');
  CollectionReference<Map<String, dynamic>> get _subs => _db.collection('subscriptions');
  CollectionReference<Map<String, dynamic>> get _codes => _db.collection('codes');
  DocumentReference<Map<String, dynamic>> get _pricesDoc => _db.collection('config').doc('prices');

  static const _days = 30;

  @override
  bool get isDemo => false;

  @override
  String receivingAccount(PaymentMethod method) => _prices.accounts[method] ?? 'يحدّده المدير قريباً';

  @override
  Future<PriceList> prices() async {
    _prices = pricesFromMap((await _pricesDoc.get()).data());
    return _prices;
  }

  @override
  Future<int> promoPercent(String code) async {
    const invalid = BillingException('كود الخصم غير صحيح أو انتهت مدته');
    final key = normalizeCode(code);
    if (key.isEmpty || key.contains('/')) throw invalid;
    final d = (await _db.collection('promos').doc(key).get()).data();
    final percent = (d?['percent'] as num?)?.toInt();
    if (d == null || percent == null || percent <= 0 || d['active'] == false) throw invalid;
    final until = d['until'] is String ? DateTime.tryParse(d['until'] as String) : null;
    if (until != null && until.isBefore(DateTime.now())) throw invalid;
    return math.min(percent, 50);
  }

  @override
  Future<BillingState> load(String userId) async {
    final subs = await _subs.where('userId', isEqualTo: userId).get();
    final pays = await _payments.where('userId', isEqualTo: userId).get();
    final payments = [for (final d in pays.docs) paymentFromMap(d.id, d.data())]
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    final subscriptions = [for (final d in subs.docs) subscriptionFromMap(d.id, d.data())]
      ..sort((a, b) => b.startsAt.compareTo(a.startsAt));
    return BillingState(subscriptions: subscriptions, payments: payments);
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
    final no = transactionNo.trim().toUpperCase();
    if (validateTransactionNo(no) != null) throw BillingException(validateTransactionNo(no)!);
    final ref = _payments.doc();
    final request = PaymentRequest(
      id: ref.id,
      userId: userId,
      studentName: studentName,
      choice: choice,
      method: method,
      transactionNo: no,
      senderPhone: senderPhone,
      amountSyp: amountSyp,
      createdAt: DateTime.now(),
      promoCode: promoCode == null ? null : normalizeCode(promoCode),
    );
    final batch = _db.batch()
      ..set(ref, paymentToMap(request))
      ..set(_db.collection('txns').doc(no), {'uid': userId, 'paymentId': ref.id});
    try {
      await batch.commit();
    } on FirebaseException catch (e) {
      // The only rule a well-formed request can break: the number is taken.
      if (e.code == 'permission-denied') throw const BillingException('رقم العملية هذا مستخدم في طلب آخر');
      rethrow;
    }
    return request;
  }

  Subscription _newSub({
    required String id,
    required String userId,
    required String trackId,
    required Set<String> subjectIds,
    required PlanTier tier,
    required int months,
    required GrantSource source,
    required String label,
  }) {
    final now = DateTime.now();
    return Subscription(
      id: id,
      userId: userId,
      trackId: trackId,
      subjectIds: subjectIds,
      tier: tier,
      startsAt: now,
      endsAt: now.add(Duration(days: _days * months)),
      source: source,
      label: label,
    );
  }

  @override
  Future<Subscription> redeemCode(String userId, String code) async {
    final key = normalizeCode(code);
    if (key.isEmpty || key.contains('/')) throw const BillingException('الكود غير صحيح. تأكّد منه لدى إدارة المعهد');
    final codeRef = _codes.doc(key);
    return _db.runTransaction((tx) async {
      final snap = await tx.get(codeRef);
      final d = snap.data();
      if (d == null) throw const BillingException('الكود غير صحيح. تأكّد منه لدى إدارة المعهد');
      final found = codeFromMap(key, d);
      if (found.used) throw const BillingException('هذا الكود مستخدم من قبل');
      final sub = _newSub(
        id: 'code-$key',
        userId: userId,
        trackId: found.trackId,
        subjectIds: const {},
        tier: found.tier,
        months: found.months,
        source: GrantSource.institute,
        label: 'تفعيل المعهد · ${found.tier.label} · ${found.months} أشهر',
      );
      tx.set(_subs.doc(sub.id), subscriptionToMap(sub, code: key));
      tx.update(codeRef, {'usedBy': userId, 'usedAt': DateTime.now().toIso8601String()});
      return sub;
    });
  }

  // ───────────── Staff side ─────────────

  @override
  Future<List<PaymentRequest>> payments({PaymentStatus? status}) async {
    final q = status == null ? _payments : _payments.where('status', isEqualTo: status.name);
    final snap = await q.get();
    return [for (final d in snap.docs) paymentFromMap(d.id, d.data())]..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  Future<PaymentRequest> _pending(Transaction tx, String paymentId) async {
    final snap = await tx.get(_payments.doc(paymentId));
    final d = snap.data();
    if (d == null) throw const BillingException('الطلب غير موجود');
    final p = paymentFromMap(snap.id, d);
    if (p.status != PaymentStatus.pending) throw const BillingException('عولج الطلب من قبل');
    return p;
  }

  @override
  Future<void> approvePayment(String paymentId) => _db.runTransaction((tx) async {
        final p = await _pending(tx, paymentId);
        final c = p.choice;
        final sub = _newSub(
          id: 'pay-${p.id}',
          userId: p.userId,
          trackId: c.trackId,
          subjectIds: c.scope == PlanScope.subject && c.subjectId != null ? {c.subjectId!} : const {},
          tier: c.tier,
          months: c.period.months,
          source: GrantSource.payment,
          label: c.label,
        );
        tx.set(_subs.doc(sub.id), subscriptionToMap(sub, paymentId: p.id));
        tx.update(_payments.doc(p.id), {'status': PaymentStatus.approved.name, 'reviewedAt': DateTime.now().toIso8601String()});
      });

  @override
  Future<void> rejectPayment(String paymentId, String reason) => _db.runTransaction((tx) async {
        final p = await _pending(tx, paymentId);
        tx.update(_payments.doc(p.id), {
          'status': PaymentStatus.rejected.name,
          'rejectReason': reason,
          'reviewedAt': DateTime.now().toIso8601String(),
        });
        // The transfer number can be used again on a corrected request.
        tx.delete(_db.collection('txns').doc(p.transactionNo));
      });

  @override
  Future<List<ActivationCode>> codes() async {
    final snap = await _codes.get();
    return [for (final d in snap.docs) codeFromMap(d.id, d.data())]..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  String _newCode() {
    const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final body = List.generate(8, (_) => chars[_random.nextInt(chars.length)]).join();
    return 'NOOR-${body.substring(0, 4)}-${body.substring(4)}';
  }

  @override
  Future<List<ActivationCode>> generateCodes({
    required String trackId,
    required int months,
    required PlanTier tier,
    required int count,
    String? note,
  }) async {
    final now = DateTime.now();
    final made = [
      for (var i = 0; i < count; i++)
        ActivationCode(code: _newCode(), trackId: trackId, months: months, tier: tier, createdAt: now, note: note),
    ];
    // Batches hold up to 500 writes.
    for (var i = 0; i < made.length; i += 400) {
      final batch = _db.batch();
      for (final c in made.skip(i).take(400)) {
        batch.set(_codes.doc(c.code), codeToMap(c));
      }
      await batch.commit();
    }
    return made;
  }

  @override
  Future<void> updatePrices(PriceList prices) async {
    await _pricesDoc.set(pricesToMap(prices));
    _prices = prices.copyWith(updatedAt: DateTime.now());
  }

  @override
  Future<List<PromoCode>> promos() async {
    final snap = await _db.collection('promos').get();
    return [
      for (final d in snap.docs)
        PromoCode(
          code: d.id,
          percent: (d.data()['percent'] as num?)?.toInt() ?? 0,
          active: d.data()['active'] != false,
          until: d.data()['until'] is String ? DateTime.tryParse(d.data()['until'] as String) : null,
        ),
    ]..sort((a, b) => a.code.compareTo(b.code));
  }

  @override
  Future<void> savePromo(PromoCode promo) => _db.collection('promos').doc(normalizeCode(promo.code)).set({
        'percent': promo.percent,
        'active': promo.active,
        if (promo.until != null) 'until': promo.until!.toIso8601String(),
      });

  @override
  Future<List<Subscription>> allSubscriptions() async {
    final snap = await _subs.get();
    return [for (final d in snap.docs) subscriptionFromMap(d.id, d.data())]..sort((a, b) => b.startsAt.compareTo(a.startsAt));
  }

  /// Freezing keeps the remaining days: they are added back when unfrozen.
  @override
  Future<void> setFrozen(String subscriptionId, bool frozen) => _db.runTransaction((tx) async {
        final ref = _subs.doc(subscriptionId);
        final d = (await tx.get(ref)).data();
        if (d == null) return;
        final s = subscriptionFromMap(subscriptionId, d);
        if (s.frozen == frozen) return;
        final now = DateTime.now();
        if (frozen) {
          tx.update(ref, {'frozen': true, 'frozenAt': Timestamp.fromDate(now)});
        } else {
          final since = d['frozenAt'] is Timestamp ? (d['frozenAt'] as Timestamp).toDate() : now;
          tx.update(ref, {
            'frozen': false,
            'frozenAt': FieldValue.delete(),
            'endsAt': Timestamp.fromDate(s.endsAt.add(now.difference(since))),
          });
        }
      });
}
