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
      'في النهايات الخطوة الأولى: عوّض القيمة مباشرة.\n'
          '• إذا ظهر عدد، فهو الإجابة.\n'
          '• إذا ظهر 0/0، حلّل البسط والمقام واختصر العامل المشترك، ثم عوّض من جديد.\n'
          'مثال: (x² − 4)/(x − 2) = (x − 2)(x + 2)/(x − 2) = x + 2، فعندما x → 2 تكون النهاية 4.',
    ),
    (
      ['اشتق', 'مشتق', 'مشتقه'],
      'يقيس المشتق سرعة تغيّر التابع. أهم القواعد:\n'
          '• (xⁿ)′ = n·xⁿ⁻¹\n'
          '• (sin x)′ = cos x و (cos x)′ = −sin x\n'
          '• (eˣ)′ = eˣ و (ln x)′ = 1/x\n'
          'وإذا كان f′(a) = 0، فادرس إشارة المشتق قبل a وبعدها لتعرف إن كانت عظمى أم صغرى.',
    ),
    (
      ['تكامل', 'اصلي'],
      'التكامل عكس الاشتقاق: ابحث عن تابع مشتقه هو التابع المعطى.\n'
          'مثلاً ∫2x dx = x² + c. وفي التكامل المحدود من a إلى b نحسب F(b) − F(a).',
    ),
    (
      ['عقدي', 'عقديه', 'تخيلي'],
      'العدد العقدي z = a + bi، و i² = −1.\n'
          'طويلته |z| = √(a² + b²). مثلاً |3 + 4i| = 5.',
    ),
    (
      ['متتالي', 'متتاليه'],
      'في المتتالية الحسابية: uₙ = u₀ + n·r.\n'
          'وفي الهندسية: uₙ = u₀·qⁿ. حدّد أولاً إن كان الفرق ثابتاً (حسابية) أم النسبة ثابتة (هندسية).',
    ),
    (
      ['لوغاريتم', 'ln', 'اسي'],
      'ln و e تابعان عكسيان: ln(eˣ) = x و e^(ln x) = x.\n'
          'وقواعد ln: ln(ab) = ln a + ln b و ln(aⁿ) = n·ln a.',
    ),
    (
      ['احتمال', 'احتمالات'],
      'الاحتمال = عدد الحالات المناسبة ÷ عدد كل الحالات الممكنة.\n'
          'وإذا كان الحدثان مستقلين: P(A و B) = P(A) × P(B).',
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
        if (keys.any(q.contains)) return '$context$answer\n\n(رد تجريبي. يشرح المدرس الحقيقي من ملفات أستاذك وبأسلوبه.)';
      }
    }
    return '$contextسؤال جميل! في هذه النسخة التجريبية يعطي المدرس الذكي ردوداً جاهزة عن الرياضيات فقط '
        '(النهايات، الاشتقاق، التكامل، العقدية، المتتاليات، اللوغاريتم، الاحتمالات).\n'
        'وعندما يُزوَّد بشروحات أستاذ المادة سيجيبك خطوة بخطوة. وإذا كنت مستعجلاً، فحوّل السؤال إلى الأستاذ.';
  }
}
