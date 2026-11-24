import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nourlearn/data/firebase/billing_codec.dart';
import 'package:nourlearn/domain/billing.dart';

void main() {
  const choice = PlanChoice(
    trackId: 'intensive',
    trackTitle: 'المكثّفات',
    scope: PlanScope.subject,
    subjectId: 'intensive-math',
    subjectTitle: 'الرياضيات',
    tier: PlanTier.premium,
    period: PlanPeriod.quarter,
  );

  test('prices: defaults when missing, round trip with accounts', () {
    expect(pricesFromMap(null).sypPerUsd, defaultPrices.sypPerUsd);
    final p = defaultPrices.copyWith(sypPerUsd: 140, accounts: {PaymentMethod.shamCash: 'SC-123'});
    final back = pricesFromMap(pricesToMap(p));
    expect(back.sypPerUsd, 140);
    expect(back.subjectUsd[PlanTier.premium], 9);
    expect(back.accounts[PaymentMethod.shamCash], 'SC-123');
    expect(back.accounts.containsKey(PaymentMethod.syriatelCash), isFalse);
    expect(back.updatedAt, isNotNull);
  });

  test('payment: only the keys the rules allow, round trip', () {
    final p = PaymentRequest(
      id: 'p1',
      userId: 'u1',
      studentName: 'راما',
      choice: choice,
      method: PaymentMethod.syriatelCash,
      transactionNo: 'AB123456',
      senderPhone: '+963944000000',
      amountSyp: 4100,
      createdAt: DateTime(2026, 11, 24, 10),
    );
    final m = paymentToMap(p);
    const allowed = {
      'userId', 'studentName', 'choice', 'method', 'transactionNo', //
      'senderPhone', 'amountSyp', 'createdAt', 'promoCode', 'status',
    };
    expect(allowed.containsAll(m.keys), isTrue);
    expect(m['status'], 'pending');
    final back = paymentFromMap('p1', m);
    expect(back.choice.subjectId, 'intensive-math');
    expect(back.choice.period, PlanPeriod.quarter);
    expect(back.method, PaymentMethod.syriatelCash);
    expect(back.amountSyp, 4100);
  });

  test('subscription: timestamps and the redeemed code', () {
    final s = Subscription(
      id: 'code-NOOR-ABCD-EFGH',
      userId: 'u1',
      trackId: 'intensive',
      tier: PlanTier.standard,
      startsAt: DateTime(2026, 11, 24),
      endsAt: DateTime(2027, 2, 22),
      source: GrantSource.institute,
      label: 'تفعيل المعهد',
    );
    final m = subscriptionToMap(s, code: 'NOOR-ABCD-EFGH');
    expect(m['startsAt'], isA<Timestamp>());
    expect(m['subjectIds'], isEmpty);
    expect(m['frozen'], isFalse);
    expect('code-${m['code']}', s.id);
    final back = subscriptionFromMap(s.id, m);
    expect(back.endsAt, DateTime(2027, 2, 22));
    expect(back.covers('intensive-math', DateTime(2026, 12, 1)), isTrue);
  });

  test('codes: usedBy always written, typed codes normalised', () {
    final c = ActivationCode(code: 'NOOR-ABCD-EFGH', trackId: 'full', months: 3, tier: PlanTier.premium, createdAt: DateTime(2026));
    final m = codeToMap(c);
    expect(m.containsKey('usedBy'), isTrue);
    expect(codeFromMap(c.code, m).used, isFalse);
    expect(normalizeCode(' noor-abcd efgh '), 'NOOR-ABCDEFGH');
  });
}
