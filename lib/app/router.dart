import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/auth/code_screen.dart';
import '../features/auth/phone_screen.dart';
import '../features/auth/profile_setup_screen.dart';
import '../domain/billing.dart';
import '../domain/devices.dart';
import '../domain/studio.dart';
import '../features/admin/admin_screen.dart';
import '../features/billing/activate_screen.dart';
import '../features/billing/payment_screen.dart';
import '../features/billing/plans_screen.dart';
import '../features/billing/subscription_screen.dart';
import '../features/exams/big_exam_screen.dart';
import '../features/exams/placement_screen.dart';
import '../features/exams/quiz_screen.dart';
import '../features/home/home_shell.dart';
import '../features/home/device_blocked_screen.dart';
import '../features/home/role_loading_screen.dart';
import '../features/library/library_screen.dart';
import '../features/notifications/notifications_screen.dart';
import '../features/search/search_screen.dart';
import '../features/settings/settings_screens.dart';
import '../features/support/support_screens.dart';
import '../domain/support.dart';
import '../features/lesson/lesson_screen.dart';
import '../features/admin/director_screen.dart';
import '../features/studio/brain_screen.dart';
import '../features/studio/studio_forms.dart';
import '../features/studio/studio_screen.dart';
import '../features/subjects/subject_screen.dart';
import '../features/tutor/tutor_view.dart';
import '../features/welcome/welcome_screen.dart';
import 'device_state.dart';
import 'session.dart';
import 'studio_state.dart';

abstract final class Routes {
  static const home = '/';
  static const loading = '/loading';
  static const welcome = '/welcome';
  static const phone = '/auth/phone';
  static const code = '/auth/code';
  static const profile = '/auth/profile';
  static const device = '/device';
}

/// Where the session allows the user to be. Signed out: welcome and sign-in
/// only. Signed in without details: the profile step only. Otherwise: the app.
String? guard(Session session, String location) {
  final inSignIn = location == Routes.welcome || location == Routes.phone || location == Routes.code;
  if (!session.signedIn) return inSignIn ? null : Routes.welcome;
  if (session.needsProfile) return location == Routes.profile ? null : Routes.profile;
  if (inSignIn || location == Routes.profile) return Routes.home;
  return null;
}

/// Each role has its own app (guide v1.9): the administration opens on its
/// dashboard, teachers on theirs, the institute director on the reports;
/// only students see the student app. Until the role is known, a short
/// loading screen.
String? roleHome(UserRole role, bool ready, String location) {
  if (!ready) return location == Routes.loading ? null : Routes.loading;
  final home = switch (role) {
    UserRole.admin => '/admin',
    UserRole.teacher => '/studio',
    UserRole.director => '/director',
    UserRole.employee => '/admin',
    UserRole.student => Routes.home,
  };
  if (location == Routes.loading) return home;
  if (location == Routes.home && home != Routes.home) return home;
  return null;
}

/// The whole redirect (guide v1.10). Signed out: welcome and sign-in.
/// Signed in: first find out who it is ("لحظة…"), and only then decide.
/// Team members (admin, teacher, institute director) go straight to their
/// own app and are never asked for the student details; only students go
/// through the profile step and then the student app.
String? appRedirect(Session session, UserRole role, bool ready, String location, {DeviceCheck? device = DeviceCheck.ok}) {
  if (!session.signedIn) return guard(session, location);
  if (!ready) return location == Routes.loading ? null : Routes.loading;
  if (role != UserRole.student) {
    final home = roleHome(role, true, Routes.home)!;
    final inSignIn = location == Routes.welcome || location == Routes.phone || location == Routes.code;
    if (location == Routes.loading || location == Routes.home || location == Routes.profile || inSignIn) return home;
    return roleGuard(role, location);
  }
  final first = guard(session, location);
  if (first != null) return first;
  if (session.needsProfile) return null;
  // Two devices per student (guide v1.11): wait for the check, and a device
  // that is not bound stays on the «another device» screen.
  if (device == null) return location == Routes.loading ? null : Routes.loading;
  if (device == DeviceCheck.blocked) {
    // The transfer request goes through support, so that stays open.
    return location == Routes.device || location.startsWith('/support') ? null : Routes.device;
  }
  if (location == Routes.device || location == Routes.loading) return Routes.home;
  return roleHome(role, true, location) ?? roleGuard(role, location);
}

/// Team screens: the teacher dashboard for teachers and admins, the admin
/// dashboard for admins only. The server checks the role again on every write.
String? roleGuard(UserRole role, String location) {
  // The employee has the dashboard's student and support parts only; its
  // other pages (announcements, exams…) are the administration's.
  if (location.startsWith('/admin') && role != UserRole.admin && !(role == UserRole.employee && location == '/admin')) {
    return Routes.home;
  }
  if (role == UserRole.employee && (location.startsWith('/studio') || location.startsWith('/director'))) return Routes.home;
  if (location.startsWith('/studio') && role != UserRole.teacher && role != UserRole.admin) return Routes.home;
  if (location.startsWith('/director') && role != UserRole.director && role != UserRole.admin) return Routes.home;
  return null;
}

final routerProvider = Provider<GoRouter>((ref) {
  final refresh = ValueNotifier<int>(0);
  ref.listen(sessionProvider, (previous, next) => refresh.value++);
  ref.listen(roleProvider, (previous, next) => refresh.value++);
  ref.listen(roleReadyProvider, (previous, next) => refresh.value++);
  ref.listen(deviceGateProvider, (previous, next) => refresh.value++);
  ref.onDispose(refresh.dispose);

  return GoRouter(
    initialLocation: Routes.welcome,
    refreshListenable: refresh,
    redirect: (context, state) {
      return appRedirect(
        ref.read(sessionProvider),
        ref.read(roleProvider),
        ref.read(roleReadyProvider),
        state.matchedLocation,
        device: ref.read(deviceGateProvider),
      );
    },
    routes: [
      GoRoute(path: Routes.home, builder: (context, state) => const HomeShell()),
      GoRoute(path: Routes.loading, builder: (context, state) => const RoleLoadingScreen()),
      GoRoute(path: Routes.device, builder: (context, state) => const DeviceBlockedScreen()),
      GoRoute(path: Routes.welcome, builder: (context, state) => const WelcomeScreen()),
      GoRoute(path: Routes.phone, builder: (context, state) => const PhoneScreen()),
      GoRoute(
        path: Routes.code,
        builder: (context, state) {
          final args = state.extra;
          // Opened without a number (e.g. a browser refresh): start over.
          return args is CodeArgs ? CodeScreen(args: args) : const PhoneScreen();
        },
      ),
      GoRoute(path: Routes.profile, builder: (context, state) => const ProfileSetupScreen()),
      GoRoute(
        path: '/subject/:subjectId',
        builder: (context, state) => SubjectScreen(subjectId: state.pathParameters['subjectId']!),
      ),
      GoRoute(
        path: '/plans',
        builder: (context, state) => PlansScreen(subjectId: state.uri.queryParameters['subject']),
      ),
      GoRoute(
        path: '/pay',
        builder: (context, state) {
          final choice = state.extra;
          // Opened without a plan (e.g. a browser refresh): back to the plans.
          return choice is PlanChoice ? PaymentScreen(choice: choice) : const PlansScreen();
        },
      ),
      GoRoute(path: '/subscription', builder: (context, state) => const SubscriptionScreen()),
      GoRoute(path: '/activate', builder: (context, state) => const ActivateScreen()),
      GoRoute(path: '/big-exam', builder: (context, state) => const BigExamScreen()),
      GoRoute(
        path: '/big-exam/run/:examId',
        builder: (context, state) => BigExamRunScreen(examId: state.pathParameters['examId']!),
      ),
      GoRoute(path: '/placement', builder: (context, state) => const PlacementScreen()),
      GoRoute(path: '/settings', builder: (context, state) => const SettingsScreen()),
      GoRoute(path: '/downloads', builder: (context, state) => const DownloadsScreen()),
      GoRoute(path: '/calculator', builder: (context, state) => const CalculatorScreen()),
      GoRoute(path: '/faq', builder: (context, state) => const FaqScreen()),
      GoRoute(
        path: '/support',
        builder: (context, state) => SupportScreen(
          kind: TicketKind.values.where((k) => k.name == state.uri.queryParameters['kind']).fold<TicketKind?>(null, (a, k) => k),
        ),
      ),
      GoRoute(path: '/notifications', builder: (context, state) => const NotificationsScreen()),
      GoRoute(path: '/search', builder: (context, state) => const SearchScreen()),
      GoRoute(path: '/library', builder: (context, state) => const LibraryScreen()),
      GoRoute(
        path: '/tutor',
        builder: (context, state) => Scaffold(
          body: SafeArea(
            child: TutorView(
              initialSubjectId: state.uri.queryParameters['subject'],
              lessonTitle: state.uri.queryParameters['lesson'],
              showBack: true,
            ),
          ),
        ),
      ),
      GoRoute(path: '/studio', builder: (context, state) => const StudioScreen()),
      GoRoute(path: '/studio/brain', builder: (context, state) => const BrainScreen()),
      GoRoute(path: '/director', builder: (context, state) => const DirectorScreen()),
      GoRoute(
        path: '/studio/lesson/:subjectId',
        builder: (context, state) => LessonFormScreen(subjectId: state.pathParameters['subjectId']!),
      ),
      GoRoute(
        path: '/studio/question/:subjectId',
        builder: (context, state) => QuestionFormScreen(subjectId: state.pathParameters['subjectId']!),
      ),
      GoRoute(
        path: '/studio/announce/:subjectId',
        builder: (context, state) => AnnounceFormScreen(subjectId: state.pathParameters['subjectId']!),
      ),
      GoRoute(path: '/admin', builder: (context, state) => const AdminScreen()),
      GoRoute(path: '/admin/announce', builder: (context, state) => const AnnounceFormScreen()),
      GoRoute(
        path: '/quiz/:quizId',
        builder: (context, state) => QuizScreen(quizId: state.pathParameters['quizId']!),
      ),
      GoRoute(
        path: '/lesson/:subjectId/:lessonId',
        builder: (context, state) => LessonScreen(
          subjectId: state.pathParameters['subjectId']!,
          lessonId: state.pathParameters['lessonId']!,
        ),
      ),
    ],
  );
});
