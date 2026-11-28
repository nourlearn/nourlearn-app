import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nourlearn/app/exams_state.dart';
import 'package:nourlearn/app/theme.dart';
import 'package:nourlearn/data/exams/demo_exams.dart';
import 'package:nourlearn/domain/exams.dart';
import 'package:nourlearn/features/exams/quiz_screen.dart';

void main() {
  final repo = DemoExamRepository(delay: Duration.zero);

  group('grading', () {
    const quiz = Quiz(
      id: 'q',
      subjectId: 's',
      title: 't',
      kind: QuizKind.unit,
      minutes: 1,
      questions: [
        Question(id: 'a', text: '1', options: ['x', 'y'], correct: 1),
        Question(id: 'b', text: '2', options: ['x', 'y'], correct: 0),
        Question(id: 'c', text: '3', options: ['x', 'y'], correct: 0),
      ],
    );

    test('counts right answers; unanswered counts as wrong', () {
      final a = grade(quiz, {'a': 1, 'b': 1}, seconds: 42);
      expect(a.correctCount, 1);
      expect(a.total, 3);
      expect(a.percent, 33);
      expect(a.seconds, 42);
    });

    test('best attempt is the one with most right answers', () {
      final attempts = {
        'q': [grade(quiz, {'a': 1}, seconds: 1), grade(quiz, {'a': 1, 'b': 0, 'c': 0}, seconds: 2)],
      };
      expect(attempts.bestFor('q')!.correctCount, 3);
      expect(attempts.bestFor('missing'), isNull);
    });
  });

  group('demo bank', () {
    test('math only; first unit quiz free; exam model holds every question', () async {
      expect(await repo.quizzesForSubject('intensive-physics'), isEmpty);
      final quizzes = await repo.quizzesForSubject('intensive-math');
      final units = quizzes.where((q) => q.kind == QuizKind.unit).toList();
      final model = quizzes.singleWhere((q) => q.kind == QuizKind.examModel);
      expect(units.where((q) => q.isFree).map((q) => q.id), ['intensive-math-quiz-00']);
      expect(model.questions.length, units.fold<int>(0, (n, q) => n + q.questions.length));
      expect(model.isFree, isFalse);
    });

    test('answer keys survive the shuffling', () async {
      final quiz = (await repo.quiz('intensive-math-quiz-01'))!;
      final derivative = quiz.questions.first;
      expect(derivative.text, contains("f′(2)"));
      expect(derivative.options[derivative.correct], '7');
      final positions = (await repo.quizzesForSubject('intensive-math'))
          .expand((q) => q.questions)
          .map((q) => q.correct)
          .toSet();
      expect(positions.length, greaterThan(1), reason: 'right answers should not always be in the same place');
    });
  });

  Widget quizApp(String quizId) => ProviderScope(
        overrides: [examRepositoryProvider.overrideWithValue(DemoExamRepository(delay: Duration.zero))],
        child: MaterialApp(
          theme: buildNoorTheme(Brightness.dark),
          home: Directionality(textDirection: TextDirection.rtl, child: QuizScreen(quizId: quizId)),
        ),
      );

  testWidgets('answering everything right gives a full score and a review', (tester) async {
    await tester.pumpWidget(quizApp('intensive-math-quiz-00'));
    await tester.pumpAndSettle();
    expect(find.text('السؤال 1 من 3'), findsOneWidget);

    await tester.tap(find.text('4'));
    await tester.tap(find.text(QuizScreen.nextLabel));
    await tester.pumpAndSettle();
    await tester.tap(find.text('0'));
    await tester.tap(find.text(QuizScreen.nextLabel));
    await tester.pumpAndSettle();
    await tester.tap(find.text('مستمر'));
    await tester.tap(find.text(QuizScreen.submitLabel));
    await tester.pumpAndSettle();

    expect(find.text('ممتاز!'), findsOneWidget);
    expect(find.textContaining('3 صحيحة من 3'), findsOneWidget);
    expect(find.text('مراجعة الإجابات'), findsOneWidget);
  });

  testWidgets('submitting with blanks asks first, then counts them wrong', (tester) async {
    await tester.pumpWidget(quizApp('intensive-math-quiz-00'));
    await tester.pumpAndSettle();

    await tester.tap(find.text(QuizScreen.nextLabel));
    await tester.pumpAndSettle();
    await tester.tap(find.text(QuizScreen.nextLabel));
    await tester.pumpAndSettle();
    await tester.tap(find.text(QuizScreen.submitLabel));
    await tester.pumpAndSettle();
    expect(find.text('توجد أسئلة لم تُجب عنها'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilledButton, QuizScreen.submitLabel).last);
    await tester.pumpAndSettle();
    expect(find.textContaining('0 صحيحة من 3'), findsOneWidget);
    expect(find.text('لم تُجب'), findsWidgets); // the review list is lazy; the rest is below the fold
  });
}
