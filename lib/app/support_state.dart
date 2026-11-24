import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/support/demo_support.dart';
import '../data/support/support_repository.dart';
import '../domain/support.dart';
import 'exams_state.dart';
import 'session.dart';

final supportRepositoryProvider = Provider<SupportRepository>((ref) => DemoSupportRepository());

final myTicketsProvider = FutureProvider<List<SupportTicket>>((ref) {
  final userId = ref.watch(sessionProvider).user?.id;
  return userId == null ? Future.value(const []) : ref.watch(supportRepositoryProvider).tickets(userId: userId);
});

final allTicketsProvider = FutureProvider<List<SupportTicket>>((ref) => ref.watch(supportRepositoryProvider).tickets());

final faqsProvider = FutureProvider<List<FaqEntry>>((ref) => ref.watch(supportRepositoryProvider).faqs());

final supportContactsProvider =
    FutureProvider<Map<String, String>>((ref) => ref.watch(supportRepositoryProvider).contacts());

/// Videos saved for offline viewing: lesson id → size in MB. With the real
/// player they are encrypted inside the app and lock when the plan ends.
class DownloadsController extends Notifier<Map<String, int>> {
  @override
  Map<String, int> build() => const {};

  bool has(String lessonId) => state.containsKey(lessonId);

  /// About 9 MB a minute at the medium quality.
  void download(String lessonId, int minutes) => state = {...state, lessonId: minutes * 9};

  void remove(String lessonId) => state = {...state}..remove(lessonId);

  void clear() => state = const {};
}

final downloadsProvider = NotifierProvider<DownloadsController, Map<String, int>>(DownloadsController.new);

@immutable
class NotificationPrefs {
  const NotificationPrefs({
    this.newLessons = true,
    this.studyReminder = true,
    this.reminderHour = 17,
    this.exams = true,
    this.subscription = true,
  });

  final bool newLessons;
  final bool studyReminder;
  final int reminderHour;
  final bool exams;
  final bool subscription;

  NotificationPrefs copyWith({bool? newLessons, bool? studyReminder, int? reminderHour, bool? exams, bool? subscription}) =>
      NotificationPrefs(
        newLessons: newLessons ?? this.newLessons,
        studyReminder: studyReminder ?? this.studyReminder,
        reminderHour: reminderHour ?? this.reminderHour,
        exams: exams ?? this.exams,
        subscription: subscription ?? this.subscription,
      );
}

class NotificationPrefsController extends Notifier<NotificationPrefs> {
  @override
  NotificationPrefs build() {
    loadStudentApp(ref, (app) {
      final d = app['notifications'];
      if (!ref.mounted || d is! Map) return;
      const base = NotificationPrefs();
      state = NotificationPrefs(
        newLessons: d['newLessons'] as bool? ?? base.newLessons,
        studyReminder: d['studyReminder'] as bool? ?? base.studyReminder,
        reminderHour: (d['reminderHour'] as num?)?.toInt() ?? base.reminderHour,
        exams: d['exams'] as bool? ?? base.exams,
        subscription: d['subscription'] as bool? ?? base.subscription,
      );
    });
    return const NotificationPrefs();
  }

  void update(NotificationPrefs prefs) {
    state = prefs;
    saveStudentApp(ref, 'notifications', {
      'newLessons': prefs.newLessons,
      'studyReminder': prefs.studyReminder,
      'reminderHour': prefs.reminderHour,
      'exams': prefs.exams,
      'subscription': prefs.subscription,
    });
  }
}

final notificationPrefsProvider =
    NotifierProvider<NotificationPrefsController, NotificationPrefs>(NotificationPrefsController.new);
