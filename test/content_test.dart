import 'package:flutter_test/flutter_test.dart';
import 'package:nourlearn/app/learning.dart';
import 'package:nourlearn/data/content/demo_content.dart';
import 'package:nourlearn/domain/content.dart';

void main() {
  final repo = DemoContentRepository(delay: Duration.zero);

  test('every track has subjects; foundation has only math, physics and Arabic', () async {
    final tracks = await repo.tracks();
    expect(tracks.map((t) => t.kind), [TrackKind.intensive, TrackKind.fullCourse, TrackKind.foundation]);
    expect((await repo.subjects('intensive')).length, 6);
    expect((await repo.subjects('foundation')).map((s) => s.title), ['الرياضيات', 'الفيزياء', 'اللغة العربية']);
  });

  test('only the first lesson of a subject is free, and lessons chain in order', () async {
    final math = (await repo.subject('intensive-math'))!;
    final refs = math.lessonRefs;
    expect(refs.where((r) => r.lesson.isFree).map((r) => r.lesson.id), [refs.first.lesson.id]);
    expect(math.nextAfter(refs.first.lesson.id)!.lesson.id, refs[1].lesson.id);
    expect(math.nextAfter(refs.last.lesson.id), isNull);
    expect(refs.first.index, 1);
  });

  test('locked lessons open only with a subscription', () async {
    final math = (await repo.subject('intensive-math'))!;
    final free = math.lessonRefs.first.lesson;
    final paid = math.lessonRefs[1].lesson;
    expect(canOpenLesson(free, subscribed: false), isTrue);
    expect(canOpenLesson(paid, subscribed: false), isFalse);
    expect(canOpenLesson(paid, subscribed: true), isTrue);
  });

  test('progress ratio counts completed lessons of the subject', () async {
    final math = (await repo.subject('intensive-math'))!;
    final ids = math.lessons.map((l) => l.id).toList();
    final progress = LearningProgress(completed: {ids[0], ids[1]});
    expect(progress.ratioFor(math), closeTo(2 / ids.length, 1e-9));
  });
}
