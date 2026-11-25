import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/content/demo_content.dart';
import '../data/firebase/firestore_roles.dart';
import '../data/exams/demo_exams.dart';
import '../data/studio/demo_studio.dart';
import '../data/studio/studio_repository.dart';
import '../domain/billing.dart';
import '../domain/studio.dart';
import 'billing_state.dart';
import 'exams_state.dart';
import 'learning.dart';
import 'session.dart';

/// Swap for the Firebase implementation. The demo publishes approved items
/// straight into the demo catalog and question bank.
final studioRepositoryProvider = Provider<StudioRepository>((ref) {
  final content = ref.watch(contentRepositoryProvider);
  final exams = ref.watch(examRepositoryProvider);
  return DemoStudioRepository(
    delay: content is DemoContentRepository ? content.delay : const Duration(milliseconds: 250),
    publishLesson: content is DemoContentRepository ? content.addLesson : null,
    publishQuestion: exams is DemoExamRepository ? exams.addQuestion : null,
  );
});

/// The signed-in user's role. Demo: switched from «حسابي»; later from the
/// Firebase custom claims (and enforced again on the server).
class RoleController extends Notifier<UserRole> {
  @override
  UserRole build() {
    // Back to student whenever someone else signs in; real builds then read
    // the role from config/roles.
    final user = ref.watch(sessionProvider.select((s) => s.user));
    final source = ref.watch(rolesSourceProvider);
    if (user != null && source != null) {
      source.roleOf(user).then((r) {
        if (!ref.mounted) return;
        state = r.$1;
        final key = r.$2;
        ref.read(teacherKeyProvider.notifier).set(key);
        if (key != null) ref.read(studioSubjectProvider.notifier).set('intensive-$key');
        ref.read(roleReadyProvider.notifier).set(true);
      }, onError: (Object _) {
        // Can't tell: treat as a student (the server still checks every write).
        if (ref.mounted) ref.read(roleReadyProvider.notifier).set(true);
      });
    }
    return UserRole.student;
  }

  void set(UserRole role) => state = role;
}

final roleProvider = NotifierProvider<RoleController, UserRole>(RoleController.new);

/// False from sign-in until the role is known, so nobody sees the student
/// app for a moment before their own (guide v1.9). Demo builds and tests
/// know at once.
class RoleReady extends Notifier<bool> {
  @override
  bool build() {
    final user = ref.watch(sessionProvider.select((s) => s.user?.id));
    return user == null ? false : ref.watch(rolesSourceProvider) == null;
  }

  void set(bool ready) => state = ready;
}

final roleReadyProvider = NotifierProvider<RoleReady, bool>(RoleReady.new);

/// The subject key a teacher owns (math, physics…); null for everyone else.
class TeacherKey extends Notifier<String?> {
  @override
  String? build() {
    ref.watch(sessionProvider.select((s) => s.user?.id));
    return null;
  }

  void set(String? key) => state = key;
}

final teacherKeyProvider = NotifierProvider<TeacherKey, String?>(TeacherKey.new);

/// Where real roles come from; null in demo builds and tests.
final rolesSourceProvider = Provider<FirestoreRoles?>((ref) => null);

/// The subject the teacher dashboard is showing (a teacher normally has one).
class StudioSubject extends Notifier<String> {
  @override
  String build() => 'intensive-math';

  void set(String subjectId) => state = subjectId;
}

final studioSubjectProvider = NotifierProvider<StudioSubject, String>(StudioSubject.new);

final submissionsForSubjectProvider = FutureProvider.family<List<Submission>, String>(
  (ref, subjectId) => ref.watch(studioRepositoryProvider).submissions(subjectId: subjectId),
);

final pendingSubmissionsProvider = FutureProvider<List<Submission>>(
  (ref) => ref.watch(studioRepositoryProvider).submissions(status: ReviewStatus.pending),
);

final announcementsProvider = FutureProvider<List<Announcement>>(
  (ref) => ref.watch(studioRepositoryProvider).announcements(),
);

final forwardedForSubjectProvider = FutureProvider.family<List<ForwardedQuestion>, String>(
  (ref, subjectKey) => ref.watch(studioRepositoryProvider).forwarded(subjectKey: subjectKey),
);

final myForwardedProvider = FutureProvider.family<List<ForwardedQuestion>, String>(
  (ref, studentId) => ref.watch(studioRepositoryProvider).forwarded(studentId: studentId),
);

final teacherStatsProvider = FutureProvider.family<TeacherStats, String>(
  (ref, subjectKey) => ref.watch(studioRepositoryProvider).stats(subjectKey),
);

// Staff views of billing.
final pendingPaymentsProvider = FutureProvider<List<PaymentRequest>>(
  (ref) => ref.watch(billingRepositoryProvider).payments(status: PaymentStatus.pending),
);

final allPaymentsProvider = FutureProvider<List<PaymentRequest>>(
  (ref) => ref.watch(billingRepositoryProvider).payments(),
);

final codesProvider = FutureProvider<List<ActivationCode>>((ref) => ref.watch(billingRepositoryProvider).codes());

final promosProvider = FutureProvider<List<PromoCode>>((ref) => ref.watch(billingRepositoryProvider).promos());

final allSubscriptionsProvider = FutureProvider<List<Subscription>>(
  (ref) => ref.watch(billingRepositoryProvider).allSubscriptions(),
);

extension StaffRefresh on WidgetRef {
  /// After content is approved: everything students see is reloaded.
  void refreshPublishedContent() {
    invalidate(subjectsProvider);
    invalidate(subjectProvider);
    invalidate(quizzesForSubjectProvider);
    invalidate(quizProvider);
    invalidate(announcementsProvider);
    invalidate(pendingSubmissionsProvider);
    invalidate(submissionsForSubjectProvider);
  }

  /// After a payment, code, price or subscription changes.
  void refreshBilling() {
    invalidate(pendingPaymentsProvider);
    invalidate(allPaymentsProvider);
    invalidate(allSubscriptionsProvider);
    invalidate(codesProvider);
    invalidate(pricesProvider);
    invalidate(billingProvider);
  }
}
