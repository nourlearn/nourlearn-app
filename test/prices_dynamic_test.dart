import 'package:flutter_test/flutter_test.dart';
import 'package:nourlearn/data/firebase/billing_codec.dart';
import 'package:nourlearn/domain/billing.dart';

void main() {
  group('the administration sets every number (guide v1.13)', () {
    test('defaults until saved', () {
      expect(defaultPrices.tutorQuestionsOf(PlanTier.standard), 15);
      expect(defaultPrices.discountOf(PlanPeriod.quarter), 10);
      expect(defaultPrices.platformShare, 40);
    });

    test('saved limits, discounts and shares round trip', () {
      final p = defaultPrices.copyWith(
        tutorQuestions: {PlanTier.standard: 8, PlanTier.premium: 30},
        photos: {PlanTier.standard: 2, PlanTier.premium: 10},
        discounts: {PlanPeriod.month: 0, PlanPeriod.quarter: 15, PlanPeriod.season: 25},
        teacherShare: 45,
        instituteShare: 15,
      );
      final back = pricesFromMap(pricesToMap(p));
      expect(back.tutorQuestionsOf(PlanTier.standard), 8);
      expect(back.photosOf(PlanTier.premium), 10);
      expect(back.discountOf(PlanPeriod.season), 25);
      expect(back.teacherShare, 45);
      expect(back.instituteShare, 15);
      expect(back.platformShare, 40);
    });

    test('the period discount comes from the saved numbers', () {
      const c = PlanChoice(trackId: 'full', trackTitle: 'x', scope: PlanScope.bundle, tier: PlanTier.standard, period: PlanPeriod.quarter);
      final p = defaultPrices.copyWith(discounts: {PlanPeriod.quarter: 50});
      expect(p.totalUsd(c), defaultPrices.bundleUsd[PlanTier.standard]! * 3 / 2);
    });

    test('an amount splits between teacher, institute and platform', () {
      final s = defaultPrices.split(100000);
      expect(s.teacher, 50000);
      expect(s.institute, 10000);
      expect(s.platform, 40000);
      expect((s + s).platform, 80000);
    });
  });
}
