import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/billing/billing_repository.dart';
import '../data/billing/demo_billing.dart';
import '../domain/billing.dart';
import 'flavor.dart';
import 'session.dart';

/// Demo in memory; real builds override it with FirestoreBillingRepository (main.dart).
final billingRepositoryProvider = Provider<BillingRepository>((ref) => DemoBillingRepository());

final pricesProvider = FutureProvider<PriceList>((ref) => ref.watch(billingRepositoryProvider).prices());

/// Payment screens are hidden on the Google Play build (guide section 8).
final paymentsEnabledProvider = Provider<bool>((ref) => AppFlavor.current.showsPayments);

/// The signed-in student's subscriptions and payment requests.
class BillingController extends AsyncNotifier<BillingState> {
  @override
  Future<BillingState> build() async {
    final userId = ref.watch(sessionProvider.select((s) => s.user?.id));
    if (userId == null) return const BillingState();
    return ref.read(billingRepositoryProvider).load(userId);
  }

  String get _userId => ref.read(sessionProvider).user!.id;

  Future<void> refresh() async {
    final next = await ref.read(billingRepositoryProvider).load(_userId);
    if (ref.mounted) state = AsyncData(next);
  }

  Future<PaymentRequest> submit({
    required PlanChoice choice,
    required PaymentMethod method,
    required String transactionNo,
    required String senderPhone,
    required int amountSyp,
    String? promoCode,
  }) async {
    final session = ref.read(sessionProvider);
    final request = await ref.read(billingRepositoryProvider).submitPayment(
          userId: _userId,
          studentName: session.profile?.fullName ?? session.user?.displayName ?? '',
          choice: choice,
          method: method,
          transactionNo: transactionNo,
          senderPhone: senderPhone,
          amountSyp: amountSyp,
          promoCode: promoCode,
        );
    await refresh();
    return request;
  }

  Future<Subscription> redeem(String code) async {
    final sub = await ref.read(billingRepositoryProvider).redeemCode(_userId, code);
    await refresh();
    return sub;
  }

  /// Demo only: plays the staff member who approves this student's requests.
  Future<void> demoApproveMine() async {
    final repo = ref.read(billingRepositoryProvider);
    final mine = state.value?.payments ?? const <PaymentRequest>[];
    for (final p in mine.where((p) => p.status == PaymentStatus.pending)) {
      await repo.approvePayment(p.id);
    }
    await refresh();
  }
}

final billingProvider = AsyncNotifierProvider<BillingController, BillingState>(BillingController.new);

/// Demo shortcut from the locked sheet: opens everything without paying.
class DemoUnlockAll extends Notifier<bool> {
  @override
  bool build() => false;

  void set(bool value) => state = value;
}

final demoUnlockProvider = NotifierProvider<DemoUnlockAll, bool>(DemoUnlockAll.new);

/// Whether the student may open the paid lessons and quizzes of a subject.
final subjectAccessProvider = Provider.family<bool, String>((ref, subjectId) {
  if (ref.watch(demoUnlockProvider)) return true;
  final billing = ref.watch(billingProvider).value;
  return billing?.covers(subjectId, DateTime.now()) ?? false;
});
