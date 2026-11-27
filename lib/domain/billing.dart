import 'dart:math' as math;

import 'package:flutter/foundation.dart';

/// Guide section 8: two tiers with the same content; premium gets more tutor
/// questions and problem photos a day.
enum PlanTier {
  standard('عادية', tutorQuestions: 15, photos: 5),
  premium('مميّزة', tutorQuestions: 50, photos: 20);

  const PlanTier(this.label, {required this.tutorQuestions, required this.photos});

  final String label;

  /// Daily limits (placeholders until the tutor cost is measured).
  final int tutorQuestions;
  final int photos;
}

/// Monthly from the activation day, with a discount for longer periods so the
/// staff don't verify thousands of transfers every month.
enum PlanPeriod {
  month('شهر', months: 1, discount: 0),
  quarter('٣ أشهر', months: 3, discount: 10),
  season('لآخر السنة', months: 7, discount: 20);

  const PlanPeriod(this.label, {required this.months, required this.discount});

  final String label;
  final int months;

  /// Percent off the monthly price.
  final int discount;
}

/// One subject, or every subject of a track for less.
enum PlanScope { subject, bundle }

enum PaymentMethod {
  shamCash('شام كاش'),
  syriatelCash('سيريتل كاش');

  const PaymentMethod(this.label);
  final String label;
}

enum PaymentStatus {
  pending('بانتظار التفعيل'),
  approved('مفعّل'),
  rejected('مرفوض');

  const PaymentStatus(this.label);
  final String label;
}

/// How a subscription came to be.
enum GrantSource {
  payment('دفع'),
  institute('طالب معهد'),
  grant('منحة'),
  demo('تجربة');

  const GrantSource(this.label);
  final String label;
}

/// Prices are set in dollars and shown in Syrian pounds (new currency) at the
/// exchange rate the admin keeps up to date.
@immutable
class PriceList {
  const PriceList({
    required this.subjectUsd,
    required this.bundleUsd,
    required this.foundationBundleUsd,
    required this.sypPerUsd,
    this.updatedAt,
    this.accounts = const {},
    this.tutorQuestions = const {},
    this.photos = const {},
    this.discounts = const {},
    this.teacherShare = 50,
    this.instituteShare = 10,
  });

  /// Monthly, per tier.
  final Map<PlanTier, double> subjectUsd;
  final Map<PlanTier, double> bundleUsd;
  final Map<PlanTier, double> foundationBundleUsd;
  final double sypPerUsd;
  final DateTime? updatedAt;

  /// The platform's receiving wallet for each method, set by the admin.
  final Map<PaymentMethod, String> accounts;

  /// Daily limits per tier and discounts per period, set by the admin
  /// (guide v1.13). Missing entries fall back to the built-in defaults.
  final Map<PlanTier, int> tutorQuestions;
  final Map<PlanTier, int> photos;
  final Map<PlanPeriod, int> discounts;

  /// Revenue shares in percent (guide v1.13): the subject's teacher, and the
  /// institute (of all paid revenue). The platform keeps the rest.
  final int teacherShare;
  final int instituteShare;

  int get platformShare => 100 - teacherShare - instituteShare;

  int tutorQuestionsOf(PlanTier t) => tutorQuestions[t] ?? t.tutorQuestions;
  int photosOf(PlanTier t) => photos[t] ?? t.photos;
  int discountOf(PlanPeriod p) => discounts[p] ?? p.discount;

  /// How one paid amount splits (pure, tested).
  RevenueSplit split(int amountSyp) {
    final teacher = (amountSyp * teacherShare / 100).round();
    final institute = (amountSyp * instituteShare / 100).round();
    return RevenueSplit(teacher: teacher, institute: institute, platform: amountSyp - teacher - institute);
  }

  double monthlyUsd(PlanChoice c) {
    if (c.scope == PlanScope.subject) return subjectUsd[c.tier]!;
    return (c.trackId == 'foundation' ? foundationBundleUsd : bundleUsd)[c.tier]!;
  }

  double totalUsd(PlanChoice c, {int promoPercent = 0}) {
    final gross = monthlyUsd(c) * c.period.months;
    final off = math.min(discountOf(c.period) + promoPercent, 90);
    return gross * (100 - off) / 100;
  }

  /// Rounded up to the nearest 50 pounds so amounts are easy to transfer.
  int totalSyp(PlanChoice c, {int promoPercent = 0}) {
    final raw = totalUsd(c, promoPercent: promoPercent) * sypPerUsd;
    return ((raw / 50).ceil() * 50).toInt();
  }

  PriceList copyWith({
    Map<PlanTier, double>? subjectUsd,
    Map<PlanTier, double>? bundleUsd,
    Map<PlanTier, double>? foundationBundleUsd,
    double? sypPerUsd,
    DateTime? updatedAt,
    Map<PaymentMethod, String>? accounts,
    Map<PlanTier, int>? tutorQuestions,
    Map<PlanTier, int>? photos,
    Map<PlanPeriod, int>? discounts,
    int? teacherShare,
    int? instituteShare,
  }) =>
      PriceList(
        subjectUsd: subjectUsd ?? this.subjectUsd,
        bundleUsd: bundleUsd ?? this.bundleUsd,
        foundationBundleUsd: foundationBundleUsd ?? this.foundationBundleUsd,
        sypPerUsd: sypPerUsd ?? this.sypPerUsd,
        updatedAt: updatedAt ?? this.updatedAt,
        accounts: accounts ?? this.accounts,
        tutorQuestions: tutorQuestions ?? this.tutorQuestions,
        photos: photos ?? this.photos,
        discounts: discounts ?? this.discounts,
        teacherShare: teacherShare ?? this.teacherShare,
        instituteShare: instituteShare ?? this.instituteShare,
      );
}

/// One amount, split between the teacher(s), the institute and the platform.
@immutable
class RevenueSplit {
  const RevenueSplit({required this.teacher, required this.institute, required this.platform});

  final int teacher;
  final int institute;
  final int platform;

  RevenueSplit operator +(RevenueSplit o) =>
      RevenueSplit(teacher: teacher + o.teacher, institute: institute + o.institute, platform: platform + o.platform);

  static const zero = RevenueSplit(teacher: 0, institute: 0, platform: 0);
}

/// What the student picked on the plans screen.
@immutable
class PlanChoice {
  const PlanChoice({
    required this.trackId,
    required this.trackTitle,
    required this.scope,
    required this.tier,
    required this.period,
    this.subjectId,
    this.subjectTitle,
  });

  final String trackId;
  final String trackTitle;
  final PlanScope scope;
  final PlanTier tier;
  final PlanPeriod period;
  final String? subjectId;
  final String? subjectTitle;

  String get label {
    final what = scope == PlanScope.bundle ? 'كل مواد $trackTitle' : '${subjectTitle ?? ''} ($trackTitle)';
    return '$what · ${tier.label} · ${period.label}';
  }
}

@immutable
class PaymentRequest {
  const PaymentRequest({
    required this.id,
    required this.userId,
    required this.studentName,
    required this.choice,
    required this.method,
    required this.transactionNo,
    required this.senderPhone,
    required this.amountSyp,
    required this.createdAt,
    this.promoCode,
    this.status = PaymentStatus.pending,
    this.rejectReason,
  });

  final String id;
  final String userId;
  final String studentName;
  final PlanChoice choice;
  final PaymentMethod method;
  final String transactionNo;
  final String senderPhone;
  final int amountSyp;
  final DateTime createdAt;
  final String? promoCode;
  final PaymentStatus status;
  final String? rejectReason;

  PaymentRequest copyWith({PaymentStatus? status, String? rejectReason}) => PaymentRequest(
        id: id,
        userId: userId,
        studentName: studentName,
        choice: choice,
        method: method,
        transactionNo: transactionNo,
        senderPhone: senderPhone,
        amountSyp: amountSyp,
        createdAt: createdAt,
        promoCode: promoCode,
        status: status ?? this.status,
        rejectReason: rejectReason ?? this.rejectReason,
      );
}

@immutable
class Subscription {
  const Subscription({
    required this.id,
    required this.userId,
    required this.trackId,
    required this.tier,
    required this.startsAt,
    required this.endsAt,
    required this.source,
    required this.label,
    this.subjectIds = const {},
    this.frozen = false,
  });

  final String id;
  final String userId;
  final String trackId;

  /// Empty means every subject of the track.
  final Set<String> subjectIds;
  final PlanTier tier;
  final DateTime startsAt;
  final DateTime endsAt;
  final GrantSource source;
  final String label;

  /// Frozen by the admin (illness, travel): no access, days kept.
  final bool frozen;

  bool isActive(DateTime now) => !frozen && now.isBefore(endsAt);

  bool covers(String subjectId, DateTime now) {
    if (!isActive(now)) return false;
    if (subjectIds.isEmpty) return subjectId.startsWith('$trackId-');
    return subjectIds.contains(subjectId);
  }

  int daysLeft(DateTime now) => isActive(now) ? endsAt.difference(now).inHours ~/ 24 + 1 : 0;

  Subscription copyWith({bool? frozen, DateTime? endsAt}) => Subscription(
        id: id,
        userId: userId,
        trackId: trackId,
        subjectIds: subjectIds,
        tier: tier,
        startsAt: startsAt,
        endsAt: endsAt ?? this.endsAt,
        source: source,
        label: label,
        frozen: frozen ?? this.frozen,
      );
}

/// A one-time code the admin hands to an institute student (or a grant).
@immutable
class ActivationCode {
  const ActivationCode({
    required this.code,
    required this.trackId,
    required this.months,
    required this.tier,
    required this.createdAt,
    this.note,
    this.usedBy,
  });

  final String code;
  final String trackId;
  final int months;
  final PlanTier tier;
  final DateTime createdAt;
  final String? note;
  final String? usedBy;

  bool get used => usedBy != null;

  ActivationCode useBy(String userId) => ActivationCode(
        code: code,
        trackId: trackId,
        months: months,
        tier: tier,
        createdAt: createdAt,
        note: note,
        usedBy: userId,
      );
}

/// A discount code (NOOR10…) the administration hands out: percent off,
/// until a date or until switched off.
@immutable
class PromoCode {
  const PromoCode({required this.code, required this.percent, this.active = true, this.until});

  final String code;
  final int percent;
  final bool active;
  final DateTime? until;

  bool validAt(DateTime now) => active && (until == null || now.isBefore(until!));
}

/// Everything about one student's billing.
@immutable
class BillingState {
  const BillingState({this.subscriptions = const [], this.payments = const []});

  final List<Subscription> subscriptions;
  final List<PaymentRequest> payments;

  bool covers(String subjectId, DateTime now) => subscriptions.any((s) => s.covers(subjectId, now));

  List<Subscription> active(DateTime now) => subscriptions.where((s) => s.isActive(now)).toList();

  bool get hasPending => payments.any((p) => p.status == PaymentStatus.pending);

  /// Best tier among active subscriptions (for tutor limits), or null.
  PlanTier? bestTier(DateTime now) {
    final tiers = active(now).map((s) => s.tier).toSet();
    if (tiers.isEmpty) return null;
    return tiers.contains(PlanTier.premium) ? PlanTier.premium : PlanTier.standard;
  }
}

/// Transaction numbers are digits (Sham Cash) or letters and digits; at least 6.
String? validateTransactionNo(String raw) {
  final v = raw.trim();
  if (v.isEmpty) return 'اكتب رقم العملية من إشعار التحويل';
  if (v.length < 6 || !RegExp(r'^[A-Za-z0-9-]+$').hasMatch(v)) return 'رقم العملية لازم يكون ٦ خانات أو أكتر، أرقام وأحرف إنكليزية';
  return null;
}

/// 1234567 → 1,234,567 ل.س
String formatSyp(int amount) {
  final s = amount.toString();
  final b = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) b.write(',');
    b.write(s[i]);
  }
  return '$b ل.س';
}

String formatUsd(double usd) => usd == usd.roundToDouble() ? '\$${usd.toInt()}' : '\$${usd.toStringAsFixed(1)}';
