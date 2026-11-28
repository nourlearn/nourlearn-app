import '../../domain/exams.dart';
import 'exam_repository.dart';

/// Sample question bank for mathematics only, until teachers add their own.
/// Every answer here was checked by hand; other subjects stay empty on purpose.
class DemoExamRepository implements ExamRepository {
  DemoExamRepository({this.delay = const Duration(milliseconds: 250)});

  final Duration delay;

  /// (section, unit) → questions as (text, options with the right one first, explanation).
  static final Map<(int, int), List<(String, List<String>, String)>> _bank = {
    (0, 0): [
      ('النهاية lim (x→2) (x² − 4)/(x − 2) تساوي:', ['4', '0', '2', 'غير معرّفة'],
          'نحلّل البسط: (x − 2)(x + 2)، ونختصر (x − 2)، ونعوّض x = 2 فتكون النتيجة 4.'),
      ('النهاية lim (x→+∞) 1/x تساوي:', ['0', '1', '+∞', '−∞'], 'كلما كبر المقام اقترب الكسر من الصفر.'),
      ('التابع f(x) = |x| عند x = 0:', ['مستمر', 'غير مستمر', 'غير معرّف', 'مستمر من اليمين فقط'],
          'النهاية من اليمين ومن اليسار صفر، وتساوي f(0) = 0، فهو مستمر.'),
    ],
    (0, 1): [
      ('إذا كان f(x) = x² + 3x فإنّ f′(2) تساوي:', ['7', '10', '4', '13'], 'f′(x) = 2x + 3، ونعوّض x = 2 فتكون النتيجة 7.'),
      ('مشتق التابع f(x) = sin x هو:', ['cos x', '−cos x', 'sin x', '−sin x'], 'مشتق الجيب هو التجيب.'),
      ('إذا كان f′(a) = 0 و f″(a) > 0 فإنّ a:', ['قيمة صغرى محلية', 'قيمة عظمى محلية', 'نقطة انعطاف حتماً', 'لا يمكن الحكم'],
          'المشتق الثاني موجب، أي أن المنحني مقعّر نحو الأعلى، فالنقطة صغرى محلية.'),
    ],
    (0, 2): [
      ('التكامل ∫ من 0 إلى 1 لـ 2x dx يساوي:', ['1', '2', '1/2', '0'], 'التابع الأصلي x²، ونحسب 1² − 0² = 1.'),
      ('تابع أصلي لـ f(x) = 3x² هو:', ['x³', '6x', '3x³', 'x³/3'], 'مشتق x³ هو 3x².'),
    ],
    (0, 3): [
      ('مشتق ln x (على x > 0) هو:', ['1/x', 'x', 'eˣ', 'ln x'], 'من القواعد الأساسية: (ln x)′ = 1/x.'),
      ('(eˣ)′ تساوي:', ['eˣ', 'x·eˣ⁻¹', 'ln x', '1'], 'مشتق التابع الأسي هو التابع نفسه.'),
      ('ln(e²) تساوي:', ['2', 'e', '1', 'e²'], 'ln و e تابعان عكسيان: ln(e²) = 2.'),
    ],
    (1, 0): [
      ('i² تساوي:', ['−1', '1', 'i', '−i'], 'بالتعريف i² = −1.'),
      ('طويلة العدد z = 3 + 4i تساوي:', ['5', '7', '25', '1'], '|z| = √(3² + 4²) = √25 = 5.'),
    ],
    (1, 1): [
      ('متتالية حسابية حدّها الأول u₀ = 2 وأساسها 3، فإنّ u₄ تساوي:', ['14', '11', '17', '12'], 'uₙ = u₀ + n·r = 2 + 4 × 3 = 14.'),
      ('متتالية هندسية u₀ = 1 وأساسها 2، فإنّ u₃ تساوي:', ['8', '6', '4', '16'], 'uₙ = u₀ · qⁿ = 1 × 2³ = 8.'),
    ],
    (1, 2): [
      ('رمينا حجر نرد متوازناً مرة واحدة. احتمال ظهور عدد زوجي:', ['1/2', '1/3', '1/6', '2/3'], 'توجد ٣ أعداد زوجية من ٦: 3/6 = 1/2.'),
      ('عدد طرق اختيار ٢ من ٥ (دون ترتيب):', ['10', '20', '25', '5'], 'C(5, 2) = 5 × 4 / 2 = 10.'),
    ],
    (2, 0): [
      ('المسافة بين النقطة A(1, 2, 2) والمبدأ O تساوي:', ['3', '5', '√5', '9'], '√(1² + 2² + 2²) = √9 = 3.'),
      ('الشعاعان u(1, 0, 0) و v(0, 1, 0):', ['متعامدان', 'متوازيان', 'متساويان', 'مرتبطان خطياً'], 'جداؤهما السلمي صفر، فهما متعامدان.'),
    ],
  };

  static final Map<(int, int), String> _unitTitles = {
    (0, 0): 'النهايات والاستمرار',
    (0, 1): 'الاشتقاق وتطبيقاته',
    (0, 2): 'التكامل',
    (0, 3): 'التوابع اللوغاريتمية والأسية',
    (1, 0): 'الأعداد العقدية',
    (1, 1): 'المتتاليات',
    (1, 2): 'الاحتمالات',
    (2, 0): 'الهندسة في الفضاء',
  };

  /// Builds a question, moving the right answer to a different place each time.
  static Question _question(String id, int n, (String, List<String>, String) q) {
    final (text, options, explanation) = q;
    final shift = n % options.length;
    final rotated = [...options.sublist(options.length - shift), ...options.sublist(0, options.length - shift)];
    return Question(id: id, text: text, options: rotated, correct: shift, explanation: explanation);
  }

  /// Questions published from the teacher dashboard: unit id → questions.
  final Map<String, List<Question>> _added = {};
  final Map<String, String> _addedUnitTitles = {};

  /// Demo stand-in for the Cloud Function that publishes an approved question.
  void addQuestion({required String unitId, required String unitTitle, required Question question}) {
    (_added[unitId] ??= []).add(question);
    _addedUnitTitles[unitId] = unitTitle;
  }

  static final _unitKey = RegExp(r'-s(\d+)-u(\d+)$');

  List<Quiz> _build(String subjectId) {
    final hasBank = subjectId.endsWith('-math');
    final keys = <(int, int)>{
      if (hasBank) ..._bank.keys,
      for (final unitId in _added.keys)
        if (unitId.startsWith('$subjectId-s'))
          if (_unitKey.firstMatch(unitId) case final m?) (int.parse(m.group(1)!), int.parse(m.group(2)!)),
    }.toList()
      ..sort((a, b) => a.$1 != b.$1 ? a.$1 - b.$1 : a.$2 - b.$2);

    var n = 0;
    final unitQuizzes = <Quiz>[];
    final all = <Question>[];
    for (final key in keys) {
      final (s, u) = key;
      final unitId = '$subjectId-s$s-u$u';
      final bank = hasBank ? (_bank[key] ?? const []) : const <(String, List<String>, String)>[];
      final questions = [
        for (var i = 0; i < bank.length; i++) _question('$subjectId-q$s$u$i', n++, bank[i]),
        ...?_added[unitId],
      ];
      if (questions.isEmpty) continue;
      all.addAll(questions);
      unitQuizzes.add(Quiz(
        id: '$subjectId-quiz-$s$u',
        subjectId: subjectId,
        unitId: unitId,
        title: 'اختبار: ${(hasBank ? _unitTitles[key] : null) ?? _addedUnitTitles[unitId] ?? ''}',
        kind: QuizKind.unit,
        minutes: questions.length * 2,
        questions: questions,
        isFree: s == 0 && u == 0,
      ));
    }
    if (all.isEmpty) return const [];
    return [
      ...unitQuizzes,
      Quiz(
        id: '$subjectId-model-1',
        subjectId: subjectId,
        title: 'نموذج امتحاني ١',
        kind: QuizKind.examModel,
        minutes: 40,
        questions: all,
      ),
    ];
  }

  @override
  Future<List<Quiz>> quizzesForSubject(String subjectId) async {
    await Future<void>.delayed(delay);
    return _build(subjectId);
  }

  @override
  Future<Quiz?> quiz(String quizId) async {
    await Future<void>.delayed(delay);
    final subjectId = quizId.split('-quiz-').first.split('-model-').first;
    for (final q in _build(subjectId)) {
      if (q.id == quizId) return q;
    }
    return null;
  }
}
