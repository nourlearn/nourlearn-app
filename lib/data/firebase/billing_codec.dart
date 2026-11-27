import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/billing.dart';

/// Billing documents ↔ models. Subscription dates are Firestore timestamps
/// so firestore.rules can check them against the request time.

DateTime _iso(Object? v) => v is String ? (DateTime.tryParse(v) ?? DateTime(2026)) : DateTime(2026);

DateTime _ts(Object? v) => switch (v) {
      Timestamp t => t.toDate(),
      String s => DateTime.tryParse(s) ?? DateTime(2026),
      _ => DateTime(2026),
    };

T _enum<T extends Enum>(List<T> values, Object? name, T fallback) =>
    values.firstWhere((e) => e.name == name, orElse: () => fallback);

Map<String, double> _tiersToMap(Map<PlanTier, double> m) => {for (final e in m.entries) e.key.name: e.value};

Map<PlanTier, double> _tiersFromMap(Object? raw, Map<PlanTier, double> fallback) {
  if (raw is! Map) return fallback;
  return {
    for (final t in PlanTier.values) t: (raw[t.name] as num?)?.toDouble() ?? fallback[t]!,
  };
}

/// Used until the admin saves real prices for the first time.
const defaultPrices = PriceList(
  subjectUsd: {PlanTier.standard: 6, PlanTier.premium: 9},
  bundleUsd: {PlanTier.standard: 25, PlanTier.premium: 35},
  foundationBundleUsd: {PlanTier.standard: 12, PlanTier.premium: 17},
  sypPerUsd: 150,
);

Map<String, dynamic> pricesToMap(PriceList p) => {
      'subjectUsd': _tiersToMap(p.subjectUsd),
      'bundleUsd': _tiersToMap(p.bundleUsd),
      'foundationBundleUsd': _tiersToMap(p.foundationBundleUsd),
      'sypPerUsd': p.sypPerUsd,
      'accounts': {for (final e in p.accounts.entries) e.key.name: e.value},
      'tutorQuestions': {for (final t in PlanTier.values) t.name: p.tutorQuestionsOf(t)},
      'photos': {for (final t in PlanTier.values) t.name: p.photosOf(t)},
      'discounts': {for (final d in PlanPeriod.values) d.name: p.discountOf(d)},
      'teacherShare': p.teacherShare,
      'instituteShare': p.instituteShare,
      'updatedAt': DateTime.now().toIso8601String(),
    };

Map<K, int> _ints<K extends Enum>(Object? raw, List<K> keys) => {
      if (raw is Map)
        for (final k in keys)
          if (raw[k.name] is num) k: (raw[k.name] as num).toInt(),
    };

PriceList pricesFromMap(Map<String, dynamic>? d) {
  if (d == null) return defaultPrices;
  final accounts = d['accounts'] is Map ? Map<String, dynamic>.from(d['accounts'] as Map) : const <String, dynamic>{};
  return PriceList(
    subjectUsd: _tiersFromMap(d['subjectUsd'], defaultPrices.subjectUsd),
    bundleUsd: _tiersFromMap(d['bundleUsd'], defaultPrices.bundleUsd),
    foundationBundleUsd: _tiersFromMap(d['foundationBundleUsd'], defaultPrices.foundationBundleUsd),
    sypPerUsd: (d['sypPerUsd'] as num?)?.toDouble() ?? defaultPrices.sypPerUsd,
    updatedAt: d['updatedAt'] is String ? DateTime.tryParse(d['updatedAt'] as String) : null,
    accounts: {
      for (final m in PaymentMethod.values)
        if (accounts[m.name] is String && (accounts[m.name] as String).trim().isNotEmpty) m: (accounts[m.name] as String).trim(),
    },
    tutorQuestions: _ints(d['tutorQuestions'], PlanTier.values),
    photos: _ints(d['photos'], PlanTier.values),
    discounts: _ints(d['discounts'], PlanPeriod.values),
    teacherShare: (d['teacherShare'] as num?)?.toInt() ?? defaultPrices.teacherShare,
    instituteShare: (d['instituteShare'] as num?)?.toInt() ?? defaultPrices.instituteShare,
  );
}

Map<String, dynamic> choiceToMap(PlanChoice c) => {
      'trackId': c.trackId,
      'trackTitle': c.trackTitle,
      'scope': c.scope.name,
      'tier': c.tier.name,
      'period': c.period.name,
      if (c.subjectId != null) 'subjectId': c.subjectId,
      if (c.subjectTitle != null) 'subjectTitle': c.subjectTitle,
    };

PlanChoice choiceFromMap(Map<String, dynamic> d) => PlanChoice(
      trackId: d['trackId'] as String? ?? '',
      trackTitle: d['trackTitle'] as String? ?? '',
      scope: _enum(PlanScope.values, d['scope'], PlanScope.bundle),
      tier: _enum(PlanTier.values, d['tier'], PlanTier.standard),
      period: _enum(PlanPeriod.values, d['period'], PlanPeriod.month),
      subjectId: d['subjectId'] as String?,
      subjectTitle: d['subjectTitle'] as String?,
    );

/// The payment document a student creates (firestore.rules lists the same keys).
Map<String, dynamic> paymentToMap(PaymentRequest p) => {
      'userId': p.userId,
      'studentName': p.studentName,
      'choice': choiceToMap(p.choice),
      'method': p.method.name,
      'transactionNo': p.transactionNo,
      'senderPhone': p.senderPhone,
      'amountSyp': p.amountSyp,
      'createdAt': p.createdAt.toIso8601String(),
      if (p.promoCode != null) 'promoCode': p.promoCode,
      'status': p.status.name,
    };

PaymentRequest paymentFromMap(String id, Map<String, dynamic> d) => PaymentRequest(
      id: id,
      userId: d['userId'] as String? ?? '',
      studentName: d['studentName'] as String? ?? '',
      choice: choiceFromMap(d['choice'] is Map ? Map<String, dynamic>.from(d['choice'] as Map) : const {}),
      method: _enum(PaymentMethod.values, d['method'], PaymentMethod.shamCash),
      transactionNo: d['transactionNo'] as String? ?? '',
      senderPhone: d['senderPhone'] as String? ?? '',
      amountSyp: (d['amountSyp'] as num?)?.toInt() ?? 0,
      createdAt: _iso(d['createdAt']),
      promoCode: d['promoCode'] as String?,
      status: _enum(PaymentStatus.values, d['status'], PaymentStatus.pending),
      rejectReason: d['rejectReason'] as String?,
    );

Map<String, dynamic> subscriptionToMap(Subscription s, {String? code, String? paymentId}) => {
      'userId': s.userId,
      'trackId': s.trackId,
      'subjectIds': s.subjectIds.toList(),
      'tier': s.tier.name,
      'startsAt': Timestamp.fromDate(s.startsAt),
      'endsAt': Timestamp.fromDate(s.endsAt),
      'source': s.source.name,
      'label': s.label,
      'frozen': s.frozen,
      if (code != null) 'code': code,
      if (paymentId != null) 'paymentId': paymentId,
    };

Subscription subscriptionFromMap(String id, Map<String, dynamic> d) => Subscription(
      id: id,
      userId: d['userId'] as String? ?? '',
      trackId: d['trackId'] as String? ?? '',
      subjectIds: {for (final e in (d['subjectIds'] as List?) ?? const []) '$e'},
      tier: _enum(PlanTier.values, d['tier'], PlanTier.standard),
      startsAt: _ts(d['startsAt']),
      endsAt: _ts(d['endsAt']),
      source: _enum(GrantSource.values, d['source'], GrantSource.payment),
      label: d['label'] as String? ?? '',
      frozen: d['frozen'] as bool? ?? false,
    );

Map<String, dynamic> codeToMap(ActivationCode c) => {
      'trackId': c.trackId,
      'months': c.months,
      'tier': c.tier.name,
      'createdAt': c.createdAt.toIso8601String(),
      if (c.note != null) 'note': c.note,
      // Always present so the rules can test it.
      'usedBy': c.usedBy,
    };

ActivationCode codeFromMap(String code, Map<String, dynamic> d) => ActivationCode(
      code: code,
      trackId: d['trackId'] as String? ?? '',
      months: (d['months'] as num?)?.toInt() ?? 1,
      tier: _enum(PlanTier.values, d['tier'], PlanTier.standard),
      createdAt: _iso(d['createdAt']),
      note: d['note'] as String?,
      usedBy: d['usedBy'] as String?,
    );

/// Codes are typed by students: upper case, no spaces.
String normalizeCode(String raw) => raw.trim().toUpperCase().replaceAll(' ', '');
