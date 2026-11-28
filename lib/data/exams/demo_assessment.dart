import '../../domain/big_exam.dart';
import '../../domain/placement.dart';
import 'assessment_repository.dart';

/// Demo: one comprehensive exam in two days, sample admission averages (not
/// real numbers), and a hand-checked placement bank for foundation maths.
class DemoAssessmentRepository implements AssessmentRepository {
  DemoAssessmentRepository({this.delay = const Duration(milliseconds: 250)}) {
    final now = DateTime.now();
    final start = DateTime(now.year, now.month, now.day, 18).add(const Duration(days: 2));
    for (final t in const [('intensive', 'المكثّفات'), ('full', 'المنهاج الكامل')]) {
      _exams.add(ScheduledExam(id: 'big-${t.$1}-1', title: 'الامتحان الشامل ١ · ${t.$2}', trackId: t.$1, startsAt: start, minutes: 60));
    }
  }

  final Duration delay;
  final List<ScheduledExam> _exams = [];

  List<Cutoff> _cutoffs = const [
    Cutoff('الطب البشري', 95),
    Cutoff('طب الأسنان', 93),
    Cutoff('الصيدلة', 90),
    Cutoff('الهندسة المعلوماتية', 86),
    Cutoff('الهندسة المعمارية', 84),
    Cutoff('الهندسة المدنية', 80),
    Cutoff('الهندسة الميكانيكية والكهربائية', 78),
    Cutoff('العلوم', 62),
  ];

  static List<String> _rotate(List<String> rightFirst, int shift) => [
        ...rightFirst.sublist(rightFirst.length - shift),
        ...rightFirst.sublist(0, rightFirst.length - shift),
      ];

  /// (topic, level, text, options with the right one first).
  static const _bank = <(String, int, String, List<String>)>[
    ('الكسور', 1, '1/2 + 1/4 = ؟', ['3/4', '2/6', '1/6', '2/4']),
    ('الكسور', 2, '(2/3) ÷ (4/9) = ؟', ['3/2', '8/27', '2/3', '4/3']),
    ('الكسور', 3, '1 ÷ (1 + 1/2) = ؟', ['2/3', '3/2', '1/3', '2']),
    ('المعادلات', 1, 'حل المعادلة 2x + 3 = 11 هو:', ['x = 4', 'x = 7', 'x = 5.5', 'x = 3']),
    ('المعادلات', 2, 'حلول المعادلة x² = 9 هي:', ['x = 3 أو x = −3', 'x = 3 فقط', 'x = 9', 'x = 4.5']),
    ('المعادلات', 3, 'حلول المعادلة x² − 5x + 6 = 0 هي:', ['x = 2 أو x = 3', 'x = −2 أو x = −3', 'x = 1 أو x = 6', 'x = −1 أو x = −6']),
    ('القوى والجذور', 1, '2³ = ؟', ['8', '6', '9', '5']),
    ('القوى والجذور', 2, '√(16 × 9) = ؟', ['12', '25', '144', '7']),
    ('القوى والجذور', 3, '2⁵ × 2⁻² = ؟', ['8', '1/8', '16', '4']),
    ('التوابع والمستقيم', 1, 'ميل المستقيم y = 3x + 2 هو:', ['3', '2', '5', '−3']),
    ('التوابع والمستقيم', 2, 'إذا f(x) = x² − 1 فإنّ f(3) = ؟', ['8', '9', '5', '10']),
    ('التوابع والمستقيم', 3, 'ميل المستقيم المار بالنقطتين (1, 2) و (3, 6) هو:', ['2', '4', '1/2', '3']),
  ];

  Future<void> _wait() => Future<void>.delayed(delay);

  @override
  bool get isDemo => true;

  @override
  Future<List<ScheduledExam>> scheduled() async {
    await _wait();
    return [..._exams]..sort((a, b) => a.startsAt.compareTo(b.startsAt));
  }

  @override
  Future<void> schedule(ScheduledExam exam) async {
    await _wait();
    _exams.removeWhere((e) => e.id == exam.id);
    _exams.add(exam);
  }

  @override
  Future<void> cancel(String examId) async {
    await _wait();
    _exams.removeWhere((e) => e.id == examId);
  }

  @override
  Future<List<Cutoff>> cutoffs() async {
    await _wait();
    return _cutoffs;
  }

  @override
  Future<void> saveCutoffs(List<Cutoff> cutoffs) async {
    await _wait();
    _cutoffs = List.unmodifiable(cutoffs);
  }

  @override
  Future<List<PlacementQuestion>> placementBank() async {
    await _wait();
    return [
      for (var i = 0; i < _bank.length; i++)
        PlacementQuestion(
          id: 'pl-$i',
          topic: _bank[i].$1,
          level: _bank[i].$2,
          text: _bank[i].$3,
          options: _rotate(_bank[i].$4, i % 4),
          correct: i % 4,
        ),
    ];
  }
}
