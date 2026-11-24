import 'tutor_repository.dart';

/// Ready-made answers so the conversation can be tried. They say plainly that
/// they are samples; the real tutor answers from the teacher's material.
class DemoTutorRepository implements TutorRepository {
  DemoTutorRepository({this.delay = const Duration(milliseconds: 700)});

  final Duration delay;

  @override
  bool get canAnswer => true;

  static const _math = <(List<String>, String)>[
    (
      ['نهاي', 'نهايه', 'lim'],
      'بالنهايات أول خطوة: عوّض القيمة مباشرة.\n'
          '• إذا طلع رقم، هو الجواب.\n'
          '• إذا طلع 0/0، حلّل البسط والمقام واختصر العامل المشترك، وبعدين عوّض من جديد.\n'
          'مثال: (x² − 4)/(x − 2) = (x − 2)(x + 2)/(x − 2) = x + 2، فلما x → 2 النهاية 4.',
    ),
    (
      ['اشتق', 'مشتق', 'مشتقه'],
      'المشتق بيقيس سرعة تغيّر التابع. أهم القواعد:\n'
          '• (xⁿ)′ = n·xⁿ⁻¹\n'
          '• (sin x)′ = cos x و (cos x)′ = −sin x\n'
          '• (eˣ)′ = eˣ و (ln x)′ = 1/x\n'
          'وإذا f′(a) = 0، شوف إشارة المشتق قبل وبعد a لتعرف إذا عظمى أو صغرى.',
    ),
    (
      ['تكامل', 'اصلي'],
      'التكامل عكس الاشتقاق: دوّر على تابع مشتقه هو التابع اللي معك.\n'
          'مثلاً ∫2x dx = x² + c. وبالتكامل المحدود من a لـ b منحسب F(b) − F(a).',
    ),
    (
      ['عقدي', 'عقديه', 'تخيلي'],
      'العدد العقدي z = a + bi، و i² = −1.\n'
          'طويلته |z| = √(a² + b²). مثلاً |3 + 4i| = 5.',
    ),
    (
      ['متتالي', 'متتاليه'],
      'بالمتتالية الحسابية: uₙ = u₀ + n·r.\n'
          'بالهندسية: uₙ = u₀·qⁿ. حدّد أول شي إذا الفرق ثابت (حسابية) أو النسبة ثابتة (هندسية).',
    ),
    (
      ['لوغاريتم', 'ln', 'اسي'],
      'ln و e عكس بعض: ln(eˣ) = x و e^(ln x) = x.\n'
          'وقواعد ln: ln(ab) = ln a + ln b و ln(aⁿ) = n·ln a.',
    ),
    (
      ['احتمال', 'احتمالات'],
      'الاحتمال = عدد الحالات المناسبة ÷ عدد كل الحالات الممكنة.\n'
          'وإذا الحدثين مستقلين: P(A و B) = P(A) × P(B).',
    ),
  ];

  static String _normalize(String s) => s
      .replaceAll(RegExp('[ً-ْـ]'), '')
      .replaceAll(RegExp('[أإآ]'), 'ا')
      .replaceAll('ة', 'ه')
      .replaceAll('ى', 'ي')
      .toLowerCase();

  @override
  bool get isDemo => true;

  @override
  Future<String> ask({required String subjectId, required String question, String? lessonTitle}) async {
    await Future<void>.delayed(delay);
    final q = _normalize(question);
    final context = lessonTitle == null ? '' : 'عن درس «$lessonTitle»: ';
    if (subjectId.endsWith('-math')) {
      for (final (keys, answer) in _math) {
        if (keys.any(q.contains)) return '$context$answer\n\n(رد تجريبي. المدرس الحقيقي بيشرح من ملفات أستاذك وبأسلوبه.)';
      }
    }
    return '$contextسؤال حلو! بهالنسخة التجريبية المدرس الذكي بيعطي ردود جاهزة عن الرياضيات بس '
        '(النهايات، الاشتقاق، التكامل، العقدية، المتتاليات، اللوغاريتم، الاحتمالات).\n'
        'لما يتعبّى بشروحات أستاذ المادة رح يجاوبك خطوة خطوة. وإذا مستعجل، حوّل السؤال للأستاذ.';
  }
}
