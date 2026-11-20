import '../../domain/content.dart';
import 'content_repository.dart';

/// Sample catalog until teachers upload real lessons. Mathematics follows the
/// broad shape of the scientific baccalaureate (to be corrected by the math
/// teacher); the other subjects use neutral placeholder names on purpose.
class DemoContentRepository implements ContentRepository {
  DemoContentRepository({this.delay = const Duration(milliseconds: 300)});

  final Duration delay;

  static const _tracks = [
    Track(id: 'intensive', kind: TrackKind.intensive, title: 'المكثّفات', subtitle: 'مراجعة مركّزة قبل امتحانات ٢٠٢٧'),
    Track(id: 'full', kind: TrackKind.fullCourse, title: 'المنهاج الكامل', subtitle: 'شرح كامل لكل الدروس'),
    Track(id: 'foundation', kind: TrackKind.foundation, title: 'التأسيس', subtitle: 'قواعد من السنين الماضية'),
  ];

  static final Map<String, List<Subject>> _byTrack = {
    for (final t in _tracks) t.id: _buildTrack(t),
  };

  static List<Subject> _buildTrack(Track track) {
    final lessonsPerUnit = switch (track.kind) {
      TrackKind.intensive => 3,
      TrackKind.fullCourse => 5,
      TrackKind.foundation => 3,
    };
    final subjects = <(String, String, String, List<(String, List<String>)>)>[
      (
        'math',
        'الرياضيات',
        'ر',
        [
          ('التحليل', ['النهايات والاستمرار', 'الاشتقاق وتطبيقاته', 'التكامل', 'التوابع اللوغاريتمية والأسية']),
          ('الجبر', ['الأعداد العقدية', 'المتتاليات', 'الاحتمالات']),
          ('الهندسة', ['الهندسة في الفضاء']),
        ],
      ),
      ('physics', 'الفيزياء', 'ف', _placeholderSections()),
      ('chemistry', 'الكيمياء', 'ك', _placeholderSections()),
      ('biology', 'علم الأحياء', 'ع', _placeholderSections()),
      ('arabic', 'اللغة العربية', 'ض', _placeholderSections()),
      ('english', 'اللغة الإنكليزية', 'E', _placeholderSections()),
    ];
    final included = track.kind == TrackKind.foundation
        ? subjects.where((s) => const {'math', 'physics', 'arabic'}.contains(s.$1))
        : subjects;

    return [
      for (final (key, title, glyph, sections) in included)
        Subject(
          id: '${track.id}-$key',
          trackId: track.id,
          title: title,
          glyph: glyph,
          teacherName: 'أستاذ المادة',
          sections: [
            for (var s = 0; s < sections.length; s++)
              Section(
                id: '${track.id}-$key-s$s',
                title: sections[s].$1,
                units: [
                  for (var u = 0; u < sections[s].$2.length; u++)
                    Unit(
                      id: '${track.id}-$key-s$s-u$u',
                      title: sections[s].$2[u],
                      lessons: [
                        for (var l = 0; l < lessonsPerUnit; l++)
                          Lesson(
                            id: '${track.id}-$key-s$s-u$u-l$l',
                            title: _lessonTitle(sections[s].$2[u], l, lessonsPerUnit),
                            minutes: 18 + (l * 7 + u * 5) % 20,
                            isFree: s == 0 && u == 0 && l == 0,
                            attachments: [
                              Attachment(id: 'a$s$u${l}n', title: 'نوطة الدرس', sizeKb: 640 + l * 210),
                              if (l == lessonsPerUnit - 1)
                                Attachment(id: 'a$s$u${l}x', title: 'تمارين محلولة', sizeKb: 1200 + u * 150),
                            ],
                          ),
                      ],
                    ),
                ],
              ),
          ],
        ),
    ];
  }

  static List<(String, List<String>)> _placeholderSections() => [
        ('القسم الأول', ['الوحدة الأولى', 'الوحدة الثانية']),
        ('القسم الثاني', ['الوحدة الثالثة']),
      ];

  static const _ordinals = ['الأول', 'الثاني', 'الثالث', 'الرابع', 'الخامس'];

  static String _lessonTitle(String unit, int index, int count) {
    if (index == count - 1) return '$unit: حل تمارين';
    return '$unit: الجزء ${_ordinals[index]}';
  }

  /// Lessons published from the teacher dashboard: unit id → lessons.
  final Map<String, List<Lesson>> _added = {};

  /// Scheduled lessons stay hidden until this time.
  final Map<String, DateTime> _publishAt = {};

  /// Demo stand-in for the Cloud Function that publishes an approved lesson.
  void addLesson(String unitId, Lesson lesson, {DateTime? publishAt}) {
    (_added[unitId] ??= []).add(lesson);
    if (publishAt != null) _publishAt[lesson.id] = publishAt;
  }

  /// Outline added from the teacher dashboard.
  final Map<String, List<Section>> _newSections = {};
  final Map<String, List<Unit>> _newUnits = {};

  @override
  Future<void> addSection(String subjectId, String title) async {
    await Future<void>.delayed(delay);
    final subject = await subjectOutline(subjectId);
    final n = subject?.sections.length ?? 0;
    (_newSections[subjectId] ??= []).add(Section(id: '$subjectId-s$n', title: title, units: const []));
  }

  @override
  Future<void> addUnit(String subjectId, String sectionId, String title) async {
    await Future<void>.delayed(delay);
    final subject = await subjectOutline(subjectId);
    final section = subject?.sections.where((s) => s.id == sectionId).toList() ?? const <Section>[];
    final n = section.isEmpty ? 0 : section.first.units.length;
    (_newUnits[sectionId] ??= []).add(Unit(id: '$sectionId-u$n', title: title, lessons: const []));
  }

  /// The subject with everything added so far (no delay).
  Future<Subject?> subjectOutline(String subjectId) async {
    for (final list in _byTrack.values) {
      for (final s in list) {
        if (s.id == subjectId) return _withAdded(s);
      }
    }
    return null;
  }

  Subject _withAdded(Subject subject) {
    if (_added.isEmpty && _newSections.isEmpty && _newUnits.isEmpty) return subject;
    final now = DateTime.now();
    bool visible(Lesson l) => !(_publishAt[l.id]?.isAfter(now) ?? false);
    return Subject(
      id: subject.id,
      trackId: subject.trackId,
      title: subject.title,
      glyph: subject.glyph,
      teacherName: subject.teacherName,
      sections: [
        for (final section in [...subject.sections, ...?_newSections[subject.id]])
          Section(
            id: section.id,
            title: section.title,
            units: [
              for (final unit in [...section.units, ...?_newUnits[section.id]])
                Unit(
                  id: unit.id,
                  title: unit.title,
                  lessons: [...unit.lessons, ...?_added[unit.id]?.where(visible)],
                ),
            ],
          ),
      ],
    );
  }

  @override
  bool get isDemo => true;

  @override
  Future<List<Track>> tracks() async {
    await Future<void>.delayed(delay);
    return _tracks;
  }

  @override
  Future<List<Subject>> subjects(String trackId) async {
    await Future<void>.delayed(delay);
    return [for (final s in _byTrack[trackId] ?? const <Subject>[]) _withAdded(s)];
  }

  @override
  Future<Subject?> subject(String subjectId) async {
    await Future<void>.delayed(delay);
    for (final list in _byTrack.values) {
      for (final s in list) {
        if (s.id == subjectId) return _withAdded(s);
      }
    }
    return null;
  }
}
