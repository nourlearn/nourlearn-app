import '../../domain/billing.dart';

class BillingException implements Exception {
  const BillingException(this.message);
  final String message;
  @override
  String toString() => message;
}

/// Payments, subscriptions and activation codes.
///
/// With Firebase: the student side writes a payment request; approving,
/// rejecting, codes and prices go through Cloud Functions that check the
/// caller's staff role, and subscriptions are only ever written server-side.
abstract interface class BillingRepository {
  bool get isDemo;

  /// The platform's own wallet number for each method (shown to copy).
  String receivingAccount(PaymentMethod method);

  Future<PriceList> prices();

  /// Percent off for a promo code; throws [BillingException] if unknown.
  Future<int> promoPercent(String code);

  Future<BillingState> load(String userId);

  Future<PaymentRequest> submitPayment({
    required String userId,
    required String studentName,
    required PlanChoice choice,
    required PaymentMethod method,
    required String transactionNo,
    required String senderPhone,
    required int amountSyp,
    String? promoCode,
  });

  /// Institute or grant code; throws [BillingException] when invalid or used.
  Future<Subscription> redeemCode(String userId, String code);

  // Staff side.
  Future<List<PaymentRequest>> payments({PaymentStatus? status});
  Future<void> approvePayment(String paymentId);
  Future<void> rejectPayment(String paymentId, String reason);
  Future<List<ActivationCode>> codes();
  Future<List<ActivationCode>> generateCodes({
    required String trackId,
    required int months,
    required PlanTier tier,
    required int count,
    String? note,
  });
  Future<void> updatePrices(PriceList prices);
  Future<List<PromoCode>> promos();
  Future<void> savePromo(PromoCode promo);
  Future<List<Subscription>> allSubscriptions();
  Future<void> setFrozen(String subscriptionId, bool frozen);
}
