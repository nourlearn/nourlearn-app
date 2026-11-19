import 'package:flutter_test/flutter_test.dart';
import 'package:nourlearn/data/billing/billing_repository.dart';
import 'package:nourlearn/data/billing/demo_billing.dart';
import 'package:nourlearn/domain/billing.dart';
import 'package:nourlearn/features/billing/subscription_screen.dart';

const _math = PlanChoice(
  trackId: 'intensive',
  trackTitle: 'المكثّفات',
  scope: PlanScope.subject,
  subjectId: 'intensive-math',
  subjectTitle: 'الرياضيات',
  tier: PlanTier.standard,
  period: PlanPeriod.quarter,
);

void main() {
  const prices = PriceList(
    subjectUsd: {PlanTier.standard: 6, PlanTier.premium: 9},
    bundleUsd: {PlanTier.standard: 25, PlanTier.premium: 35},
    foundationBundleUsd: {PlanTier.standard: 12, PlanTier.premium: 17},
    sypPerUsd: 150,
  );

  test('price: months × monthly, period discount, promo, rounded up to 50', () {
    // 6 × 3 = 18, −10% = 16.2 → 2430 → 2450.
    expect(prices.totalSyp(_math), 2450);
    // −10% −10% = 14.4 → 2160 → 2200.
    expect(prices.totalSyp(_math, promoPercent: 10), 2200);
    const foundation = PlanChoice(
      trackId: 'foundation',
      trackTitle: 'التأسيس',
      scope: PlanScope.bundle,
      tier: PlanTier.premium,
      period: PlanPeriod.month,
    );
    expect(prices.monthlyUsd(foundation), 17);
    expect(formatSyp(1234567), '1,234,567 ل.س');
  });

  test('a subject subscription covers that subject only; a bundle covers its track', () {
    final now = DateTime(2027, 1, 1);
    final sub = Subscription(
      id: 's',
      userId: 'u',
      trackId: 'intensive',
      subjectIds: const {'intensive-math'},
      tier: PlanTier.standard,
      startsAt: now,
      endsAt: now.add(const Duration(days: 30)),
      source: GrantSource.payment,
      label: '',
    );
    expect(sub.covers('intensive-math', now), isTrue);
    expect(sub.covers('intensive-physics', now), isFalse);
    expect(sub.covers('intensive-math', now.add(const Duration(days: 31))), isFalse);
    final bundle = Subscription(
      id: 'b',
      userId: 'u',
      trackId: 'full',
      tier: PlanTier.premium,
      startsAt: now,
      endsAt: now.add(const Duration(days: 30)),
      source: GrantSource.institute,
      label: '',
    );
    expect(bundle.covers('full-chemistry', now), isTrue);
    expect(bundle.covers('intensive-chemistry', now), isFalse);
    expect(bundle.copyWith(frozen: true).covers('full-chemistry', now), isFalse);
  });

  test('transaction numbers are validated', () {
    expect(validateTransactionNo(''), isNotNull);
    expect(validateTransactionNo('12 3'), isNotNull);
    expect(validateTransactionNo('SC-778899'), isNull);
  });

  group('demo repository', () {
    late DemoBillingRepository repo;
    setUp(() => repo = DemoBillingRepository(delay: Duration.zero));

    Future<PaymentRequest> pay(String txn) => repo.submitPayment(
          userId: 'u1',
          studentName: 'سارة',
          choice: _math,
          method: PaymentMethod.shamCash,
          transactionNo: txn,
          senderPhone: '+963944123456',
          amountSyp: 2450,
        );

    test('approval creates the subscription; a reused transaction number is refused', () async {
      final p = await pay('sc123456');
      await expectLater(pay('SC123456'), throwsA(isA<BillingException>()));
      expect((await repo.load('u1')).covers('intensive-math', DateTime.now()), isFalse);
      await repo.approvePayment(p.id);
      final state = await repo.load('u1');
      expect(state.covers('intensive-math', DateTime.now()), isTrue);
      expect(state.payments.single.status, PaymentStatus.approved);
      await expectLater(repo.approvePayment(p.id), throwsA(isA<BillingException>()));
    });

    test('rejection keeps the reason and lets the number be used again', () async {
      final p = await pay('SC555000');
      await repo.rejectPayment(p.id, 'المبلغ ناقص');
      expect((await repo.load('u1')).payments.single.rejectReason, 'المبلغ ناقص');
      await pay('SC555000');
    });

    test('institute codes work once', () async {
      final sub = await repo.redeemCode('u1', ' noor-1111 ');
      expect(sub.source, GrantSource.institute);
      expect(sub.covers('intensive-english', DateTime.now()), isTrue);
      await expectLater(repo.redeemCode('u2', 'NOOR-1111'), throwsA(isA<BillingException>()));
      await expectLater(repo.redeemCode('u2', 'WRONG'), throwsA(isA<BillingException>()));
      final made = await repo.generateCodes(trackId: 'full', months: 1, tier: PlanTier.premium, count: 5);
      expect(made.map((c) => c.code).toSet().length, 5);
      await repo.redeemCode('u2', made.first.code);
    });

    test('promo codes', () async {
      expect(await repo.promoPercent('noor10'), 10);
      await expectLater(repo.promoPercent('NOPE'), throwsA(isA<BillingException>()));
    });
  });

  test('referral codes are stable per student', () {
    expect(SubscriptionScreen.referralCode('abc'), SubscriptionScreen.referralCode('abc'));
    expect(SubscriptionScreen.referralCode('abc'), isNot(SubscriptionScreen.referralCode('abd')));
  });
}
