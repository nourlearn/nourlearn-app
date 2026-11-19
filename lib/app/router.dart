import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/auth/code_screen.dart';
import '../features/auth/phone_screen.dart';
import '../features/auth/profile_setup_screen.dart';
import '../domain/billing.dart';
import '../features/billing/activate_screen.dart';
import '../features/billing/payment_screen.dart';
import '../features/billing/plans_screen.dart';
import '../features/billing/subscription_screen.dart';
import '../features/exams/quiz_screen.dart';
import '../features/home/home_shell.dart';
import '../features/lesson/lesson_screen.dart';
import '../features/subjects/subject_screen.dart';
import '../features/welcome/welcome_screen.dart';
import 'session.dart';

abstract final class Routes {
  static const home = '/';
  static const welcome = '/welcome';
  static const phone = '/auth/phone';
  static const code = '/auth/code';
  static const profile = '/auth/profile';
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

final routerProvider = Provider<GoRouter>((ref) {
  final refresh = ValueNotifier<int>(0);
  ref.listen(sessionProvider, (previous, next) => refresh.value++);
  ref.onDispose(refresh.dispose);

  return GoRouter(
    initialLocation: Routes.welcome,
    refreshListenable: refresh,
    redirect: (context, state) => guard(ref.read(sessionProvider), state.matchedLocation),
    routes: [
      GoRoute(path: Routes.home, builder: (context, state) => const HomeShell()),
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
