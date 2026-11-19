import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/content/content_repository.dart';
import '../data/content/demo_content.dart';
import '../domain/content.dart';

/// Swap for the Firestore implementation once the Firebase projects exist.
final contentRepositoryProvider = Provider<ContentRepository>((ref) => DemoContentRepository());

final tracksProvider = FutureProvider<List<Track>>((ref) => ref.watch(contentRepositoryProvider).tracks());

final subjectsProvider = FutureProvider.family<List<Subject>, String>(
  (ref, trackId) => ref.watch(contentRepositoryProvider).subjects(trackId),
);

final subjectProvider = FutureProvider.family<Subject?, String>(
  (ref, subjectId) => ref.watch(contentRepositoryProvider).subject(subjectId),
);

/// The track the student is browsing (المكثّفات by default before the exams).
class SelectedTrack extends Notifier<String> {
  @override
  String build() => 'intensive';

  void select(String trackId) => state = trackId;
}

final selectedTrackProvider = NotifierProvider<SelectedTrack, String>(SelectedTrack.new);

/// Free lessons are open to everyone; the rest need a subscription.
bool canOpenLesson(Lesson lesson, {required bool subscribed}) => lesson.isFree || subscribed;

@immutable
class LearningProgress {
  const LearningProgress({
    this.completed = const {},
    this.lastSubjectId,
    this.lastLessonId,
    this.notes = const {},
  });

  final Set<String> completed;
  final String? lastSubjectId;
  final String? lastLessonId;

  /// lessonId → the student's own notes.
  final Map<String, String> notes;

  bool isDone(String lessonId) => completed.contains(lessonId);

  /// 0..1 over the subject's lessons.
  double ratioFor(Subject subject) {
    final total = subject.lessonCount;
    if (total == 0) return 0;
    final done = subject.lessons.where((l) => completed.contains(l.id)).length;
    return done / total;
  }

  LearningProgress copyWith({
    Set<String>? completed,
    String? lastSubjectId,
    String? lastLessonId,
    Map<String, String>? notes,
  }) =>
      LearningProgress(
        completed: completed ?? this.completed,
        lastSubjectId: lastSubjectId ?? this.lastSubjectId,
        lastLessonId: lastLessonId ?? this.lastLessonId,
        notes: notes ?? this.notes,
      );
}

/// Kept in memory for now; saved per student in Firestore later.
class ProgressController extends Notifier<LearningProgress> {
  @override
  LearningProgress build() => const LearningProgress();

  void opened({required String subjectId, required String lessonId}) =>
      state = state.copyWith(lastSubjectId: subjectId, lastLessonId: lessonId);

  void setDone(String lessonId, bool done) {
    final next = {...state.completed};
    if (done) {
      next.add(lessonId);
    } else {
      next.remove(lessonId);
    }
    state = state.copyWith(completed: next);
  }

  void saveNote(String lessonId, String text) {
    final next = {...state.notes};
    if (text.trim().isEmpty) {
      next.remove(lessonId);
    } else {
      next[lessonId] = text;
    }
    state = state.copyWith(notes: next);
  }
}

final progressProvider = NotifierProvider<ProgressController, LearningProgress>(ProgressController.new);

/// Lessons the student starred (lesson ids; the subject id is their prefix).
class FavoritesController extends Notifier<List<String>> {
  @override
  List<String> build() => const [];

  bool isFavorite(String lessonId) => state.contains(lessonId);

  void toggle(String lessonId) =>
      state = state.contains(lessonId) ? [...state.where((id) => id != lessonId)] : [lessonId, ...state];
}

final favoritesProvider = NotifierProvider<FavoritesController, List<String>>(FavoritesController.new);

