import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nourlearn/app/exams_state.dart';
import 'package:nourlearn/app/learning.dart';
import 'package:nourlearn/app/theme.dart';
import 'package:nourlearn/data/content/demo_content.dart';
import 'package:nourlearn/data/exams/demo_exams.dart';
import 'package:nourlearn/data/firebase/codec.dart';
import 'package:nourlearn/domain/content.dart';
import 'package:nourlearn/domain/exams.dart';
import 'package:nourlearn/features/studio/studio_screen.dart';

void main() {
  test('subject documents: nested outline, scheduled lessons hidden', () {
    final future = DateTime.now().add(const Duration(days: 3)).toIso8601String();
    final s = subjectFromMap('full-physics', {
      'trackId': 'full',
      'title': 'الفيزياء',
      'sections': [
        {
          'id': 'full-physics-s0',
          'title': 'الميكانيك',
          'units': [
            {
              'id': 'full-physics-s0-u0',
              'title': 'الحركة',
              'lessons': [
                {'id': 'a', 'title': 'درس', 'minutes': 20, 'isFree': true},
                {'id': 'b', 'title': 'لاحقاً', 'minutes': 20, 'publishAt': future},
              ],
            },
          ],
        },
      ],
    });
    expect(s.units.single.title, 'الحركة');
    expect(s.lessons.map((l) => l.id), ['a']);
    expect(s.lessons.single.isFree, isTrue);
  });

  test('editable outline copies can grow at every level', () {
    final sections = editableSections([
      {
        'id': 'x-s0',
        'title': 't',
        'units': [
          {'id': 'x-s0-u0', 'title': 'u', 'lessons': []},
        ],
      },
    ]);
    (sections.first['units'] as List<Map<String, dynamic>>).add({'id': 'x-s0-u1', 'title': 'v', 'lessons': []});
    ((sections.first['units'] as List).first['lessons'] as List).add({'id': 'l'});
    expect((sections.first['units'] as List).length, 2);
  });

  test('a bank becomes unit quizzes in outline order, first free, plus a model', () {
    Map<String, dynamic> q(String id, int correct) => {
          'id': id,
          'text': 'سؤال $id',
          'options': ['أ', 'ب', 'ج', 'د'],
          'correct': correct,
        };
    final quizzes = quizzesFromBank('full-biology', {
      'units': {
        'full-biology-s1-u0': {'title': 'الوراثة', 'questions': [q('c', 2)]},
        'full-biology-s0-u1': {'title': 'الخلية', 'questions': [q('b', 1)]},
        'full-biology-s0-u0': {'title': 'المدخل', 'questions': [q('a', 0), q('a2', 3)]},
        'full-biology-s0-u2': {'title': 'فاضية', 'questions': []},
      },
    });
    expect(quizzes.map((x) => x.id), [
      'full-biology-quiz-00',
      'full-biology-quiz-01',
      'full-biology-quiz-10',
      'full-biology-model-1',
    ]);
    expect(quizzes.first.isFree, isTrue);
    expect(quizzes.first.title, 'اختبار: المدخل');
    expect(quizzes.last.kind, QuizKind.examModel);
    expect(quizzes.last.questions.length, 4);
    expect(quizzesFromBank('x', const {}), isEmpty);
    expect(questionFromMap(questionToMap(quizzes[2].questions.single)).correct, 2);
  });

  test('demo outline editing adds sections and units with stable ids', () async {
    final repo = DemoContentRepository(delay: Duration.zero);
    await repo.addSection('full-physics', 'الكهرباء');
    var s = (await repo.subject('full-physics'))!;
    final added = s.sections.last;
    expect(added.title, 'الكهرباء');
    await repo.addUnit('full-physics', added.id, 'التيار');
    s = (await repo.subject('full-physics'))!;
    expect(s.sections.last.units.single.id, '${added.id}-u0');
  });

  test('outline changes: rename, move, delete, and ids are never reused (guide v1.13)', () async {
    final repo = DemoContentRepository(delay: Duration.zero);
    const id = 'intensive-math';
    var s = (await repo.subject(id))!;
    expect(s.sections.map((x) => x.title), ['التحليل', 'الجبر', 'الهندسة']);

    await repo.editOutline(id, OutlineChange.rename(s.sections[1].id, 'الجبر والأعداد'));
    await repo.editOutline(id, OutlineChange.move(s.sections[2].id, up: true));
    s = (await repo.subject(id))!;
    expect(s.sections.map((x) => x.title), ['التحليل', 'الهندسة', 'الجبر والأعداد']);

    // Delete the last section, then add one: it gets a new number.
    await repo.editOutline(id, OutlineChange.delete(s.sections.last.id));
    await repo.editOutline(id, const OutlineChange.addSection('الإحصاء'));
    s = (await repo.subject(id))!;
    expect(s.sections.map((x) => x.title), ['التحليل', 'الهندسة', 'الإحصاء']);
    expect(s.sections.last.id, '$id-s3');

    // Units and lessons too.
    final unit = s.sections.first.units.first;
    await repo.editOutline(id, OutlineChange.delete(unit.lessons.first.id));
    await repo.editOutline(id, OutlineChange.delete(s.sections.first.units.last.id));
    s = (await repo.subject(id))!;
    expect(s.sections.first.units.first.lessons.length, unit.lessons.length - 1);
    expect(s.sections.first.units.length, 3);
    expect(() => applyOutlineChange(id, sectionsToMaps(s.sections), const OutlineChange.delete('nope')), throwsStateError);
  });

  testWidgets('a teacher adds a section from the dashboard', (tester) async {
    tester.view.physicalSize = const Size(1200, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          contentRepositoryProvider.overrideWithValue(DemoContentRepository(delay: Duration.zero)),
          examRepositoryProvider.overrideWithValue(DemoExamRepository(delay: Duration.zero)),
        ],
        child: MaterialApp(
          theme: buildNoorTheme(Brightness.dark),
          home: const Directionality(textDirection: TextDirection.rtl, child: StudioScreen()),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('دروس المنهاج'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('المكثّفة'));
    await tester.pumpAndSettle();
    await tester.tap(find.text(StudioScreen.newSectionLabel));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, 'قسم تجريبي');
    await tester.tap(find.text('إضافة').last);
    await tester.pumpAndSettle();
    expect(find.text('قسم تجريبي'), findsOneWidget);
    await tester.tap(find.text('قسم تجريبي'));
    await tester.pumpAndSettle();
    expect(find.text('لا توجد وحدات في هذا القسم بعد.'), findsOneWidget);
  });
}
