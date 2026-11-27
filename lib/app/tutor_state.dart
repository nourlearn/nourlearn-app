import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/tutor/demo_tutor.dart';
import '../data/tutor/tutor_repository.dart';
import '../domain/tutor.dart';
import 'billing_state.dart';
import 'session.dart';
import 'studio_state.dart';

final tutorRepositoryProvider = Provider<TutorRepository>((ref) => DemoTutorRepository());

/// Questions allowed today: the best active tier, or the free trial.
final tutorDailyLimitProvider = Provider<int>((ref) {
  final billing = ref.watch(billingProvider).value;
  final tier = billing?.bestTier(DateTime.now());
  if (tier == null) return trialTutorQuestions;
  // The administration sets the limits (guide v1.13).
  return ref.watch(pricesProvider).value?.tutorQuestionsOf(tier) ?? tier.tutorQuestions;
});

class TutorLimitReached implements Exception {
  const TutorLimitReached();
}

/// Conversations per subject, kept for the session (saved on the server later).
class TutorController extends Notifier<TutorState> {
  int _seq = 0;

  @override
  TutorState build() {
    ref.watch(sessionProvider.select((s) => s.user?.id));
    return const TutorState();
  }

  static bool _sameDay(DateTime? a, DateTime b) => a != null && a.year == b.year && a.month == b.month && a.day == b.day;

  int usedToday(DateTime now) => _sameDay(state.day, now) ? state.usedToday : 0;

  String _id() => 'm${DateTime.now().microsecondsSinceEpoch}-${_seq++}';

  void _append(String subjectId, TutorMessage m, {int? used, DateTime? day}) {
    state = TutorState(
      threads: {...state.threads, subjectId: [...state.thread(subjectId), m]},
      usedToday: used ?? state.usedToday,
      day: day ?? state.day,
    );
  }

  /// Sends a question and appends the answer. Throws [TutorLimitReached].
  Future<void> ask(String subjectId, String question, {String? lessonTitle}) async {
    final now = DateTime.now();
    final used = usedToday(now);
    final counts = ref.read(tutorRepositoryProvider).canAnswer;
    if (counts && used >= ref.read(tutorDailyLimitProvider)) throw const TutorLimitReached();
    _append(
      subjectId,
      TutorMessage(id: _id(), fromStudent: true, text: question.trim(), at: now),
      used: counts ? used + 1 : used,
      day: now,
    );
    final answer = await ref.read(tutorRepositoryProvider).ask(
          subjectId: subjectId,
          question: question,
          lessonTitle: lessonTitle,
        );
    if (!ref.mounted) return;
    _append(subjectId, TutorMessage(id: _id(), fromStudent: false, text: answer, at: DateTime.now()));
  }

  /// Sends the student's question to the subject's teacher.
  Future<void> forward(String subjectId, TutorMessage question) async {
    final session = ref.read(sessionProvider);
    await ref.read(studioRepositoryProvider).forward(
          subjectId: subjectId,
          studentId: session.user?.id ?? '',
          studentName: session.profile?.fullName ?? '',
          text: question.text,
        );
    if (!ref.mounted) return;
    final thread = [
      for (final m in state.thread(subjectId)) m.id == question.id ? m.markForwarded() : m,
      TutorMessage(
        id: _id(),
        fromStudent: false,
        note: true,
        text: 'وصل سؤالك للأستاذ. بيوصلك جوابه بالإشعارات.',
        at: DateTime.now(),
      ),
    ];
    state = TutorState(threads: {...state.threads, subjectId: thread}, usedToday: state.usedToday, day: state.day);
    ref.invalidate(forwardedForSubjectProvider);
    ref.invalidate(myForwardedProvider);
  }
}

final tutorProvider = NotifierProvider<TutorController, TutorState>(TutorController.new);
