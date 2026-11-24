import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/content/content_repository.dart';
import '../data/content/demo_content.dart';
import '../domain/content.dart';
import 'exams_state.dart';

/// Demo in memory; real builds override it with FirestoreContentRepository (main.dart).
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
  String build() {
    loadStudentApp(ref, (app) {
      if (ref.mounted && app['track'] is String) state = app['track'] as String;
    });
    return 'intensive';
  }

  void select(String trackId) {
    state = trackId;
    saveStudentApp(ref, 'track', trackId);
  }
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

/// Saved per student (users/{uid}.app.learning) in real builds.
class ProgressController extends Notifier<LearningProgress> {
  @override
  LearningProgress build() {
    loadStudentApp(ref, (app) {
      final d = app['learning'];
      if (!ref.mounted || d is! Map) return;
      state = LearningProgress(
        completed: {...state.completed, for (final e in (d['completed'] as List?) ?? const []) '$e'},
        lastSubjectId: state.lastSubjectId ?? d['lastSubjectId'] as String?,
        lastLessonId: state.lastLessonId ?? d['lastLessonId'] as String?,
        notes: {
          for (final e in Map<String, dynamic>.from((d['notes'] as Map?) ?? const {}).entries) e.key: '${e.value}',
          ...state.notes,
        },
      );
    });
    return const LearningProgress();
  }

  void _set(LearningProgress value) {
    state = value;
    saveStudentApp(ref, 'learning', {
      'completed': value.completed.toList(),
      if (value.lastSubjectId != null) 'lastSubjectId': value.lastSubjectId,
      if (value.lastLessonId != null) 'lastLessonId': value.lastLessonId,
      'notes': value.notes,
    });
  }

  void opened({required String subjectId, required String lessonId}) =>
      _set(state.copyWith(lastSubjectId: subjectId, lastLessonId: lessonId));

  void setDone(String lessonId, bool done) {
    final next = {...state.completed};
    if (done) {
      next.add(lessonId);
    } else {
      next.remove(lessonId);
    }
    _set(state.copyWith(completed: next));
  }

  void saveNote(String lessonId, String text) {
    final next = {...state.notes};
    if (text.trim().isEmpty) {
      next.remove(lessonId);
    } else {
      next[lessonId] = text;
    }
    _set(state.copyWith(notes: next));
  }
}

final progressProvider = NotifierProvider<ProgressController, LearningProgress>(ProgressController.new);

/// Lessons the student starred (lesson ids; the subject id is their prefix).
class FavoritesController extends Notifier<List<String>> {
  @override
  List<String> build() {
    loadStudentApp(ref, (app) {
      if (!ref.mounted || app['favorites'] is! List) return;
      final saved = [for (final e in app['favorites'] as List) '$e'];
      state = [...state, ...saved.where((id) => !state.contains(id))];
    });
    return const [];
  }

  void _set(List<String> value) {
    state = value;
    saveStudentApp(ref, 'favorites', value);
  }

  bool isFavorite(String lessonId) => state.contains(lessonId);

  void toggle(String lessonId) =>
      _set(state.contains(lessonId) ? [...state.where((id) => id != lessonId)] : [lessonId, ...state]);
}

final favoritesProvider = NotifierProvider<FavoritesController, List<String>>(FavoritesController.new);

