import '../../domain/content.dart';
import '../../domain/exams.dart';

/// Content documents ↔ models. A subject is one document holding its
/// sections, units and lessons, so opening a subject is a single read.
Track trackFromMap(String id, Map<String, dynamic> d) => Track(
      id: id,
      kind: TrackKind.values.firstWhere((k) => k.name == d['kind'], orElse: () => TrackKind.intensive),
      title: d['title'] as String? ?? '',
      subtitle: d['subtitle'] as String? ?? '',
    );

List<Map<String, dynamic>> _list(Object? v) =>
    v is List ? [for (final e in v) if (e is Map) Map<String, dynamic>.from(e)] : const [];

Attachment attachmentFromMap(Map<String, dynamic> d) => Attachment(
      id: d['id'] as String? ?? '',
      title: d['title'] as String? ?? '',
      sizeKb: (d['sizeKb'] as num?)?.toInt() ?? 0,
    );

Lesson lessonFromMap(Map<String, dynamic> d) => Lesson(
      id: d['id'] as String? ?? '',
      title: d['title'] as String? ?? '',
      minutes: (d['minutes'] as num?)?.toInt() ?? 0,
      isFree: d['isFree'] as bool? ?? false,
      videoId: d['videoId'] as String?,
      attachments: [for (final a in _list(d['attachments'])) attachmentFromMap(a)],
    );

Subject subjectFromMap(String id, Map<String, dynamic> d) {
  final now = DateTime.now();
  bool visible(Map<String, dynamic> l) {
    final at = l['publishAt'];
    if (at is String) {
      final t = DateTime.tryParse(at);
      if (t != null && t.isAfter(now)) return false;
    }
    return true;
  }

  return Subject(
    id: id,
    trackId: d['trackId'] as String? ?? '',
    title: d['title'] as String? ?? '',
    glyph: d['glyph'] as String? ?? '',
    teacherName: d['teacherName'] as String? ?? '',
    sections: [
      for (final s in _list(d['sections']))
        Section(
          id: s['id'] as String? ?? '',
          title: s['title'] as String? ?? '',
          units: [
            for (final u in _list(s['units']))
              Unit(
                id: u['id'] as String? ?? '',
                title: u['title'] as String? ?? '',
                lessons: [for (final l in _list(u['lessons'])) if (visible(l)) lessonFromMap(l)],
              ),
          ],
        ),
    ],
  );
}

Map<String, dynamic> lessonToMap(Lesson l, {DateTime? publishAt}) => {
      'id': l.id,
      'title': l.title,
      'minutes': l.minutes,
      'isFree': l.isFree,
      if (l.videoId != null) 'videoId': l.videoId,
      'attachments': [
        for (final a in l.attachments) {'id': a.id, 'title': a.title, 'sizeKb': a.sizeKb},
      ],
      if (publishAt != null) 'publishAt': publishAt.toIso8601String(),
    };

/// Deep, editable copy of a subject's sections (sections → units → lessons).
List<Map<String, dynamic>> editableSections(Object? raw) => [
      for (final s in _list(raw))
        <String, dynamic>{
          ...s,
          'units': <Map<String, dynamic>>[
            for (final u in _list(s['units']))
              <String, dynamic>{
                ...u,
                'lessons': <Map<String, dynamic>>[for (final l in _list(u['lessons'])) l],
              },
          ],
        },
    ];

/// The next free number for a new id: one more than the largest in use, so
/// an id is never reused after a delete (guide v1.13).
int _nextIndex(Iterable<Object?> ids, String marker) {
  final re = RegExp('-$marker(\\d+)\$');
  var next = 0;
  for (final id in ids) {
    final m = re.firstMatch('$id');
    if (m != null) {
      final n = int.parse(m.group(1)!) + 1;
      if (n > next) next = n;
    }
  }
  return next;
}

bool _moveIn(List<Map<String, dynamic>> list, String id, int delta) {
  final i = list.indexWhere((e) => e['id'] == id);
  if (i < 0) return false;
  final j = i + delta;
  if (j >= 0 && j < list.length) {
    final item = list.removeAt(i);
    list.insert(j, item);
  }
  return true;
}

/// Applies one outline change to editable sections (see [editableSections]).
/// Throws a [StateError] when the target is not there.
void applyOutlineChange(String subjectId, List<Map<String, dynamic>> sections, OutlineChange c) {
  final title = (c.title ?? '').trim();
  switch (c.action) {
    case OutlineAction.addSection:
      final n = _nextIndex(sections.map((s) => s['id']), 's');
      sections.add({'id': '$subjectId-s$n', 'title': title, 'units': <Map<String, dynamic>>[]});
      return;
    case OutlineAction.addUnit:
      final section = sections.firstWhere((s) => s['id'] == c.targetId, orElse: () => throw StateError('no section ${c.targetId}'));
      final units = section['units'] as List<Map<String, dynamic>>;
      final n = _nextIndex(units.map((u) => u['id']), 'u');
      units.add({'id': '${section['id']}-u$n', 'title': title, 'lessons': <Map<String, dynamic>>[]});
      return;
    case OutlineAction.rename:
    case OutlineAction.delete:
    case OutlineAction.moveUp:
    case OutlineAction.moveDown:
      final id = c.targetId;
      bool act(List<Map<String, dynamic>> list) {
        final i = list.indexWhere((e) => e['id'] == id);
        if (i < 0) return false;
        switch (c.action) {
          case OutlineAction.rename:
            list[i]['title'] = title;
          case OutlineAction.delete:
            list.removeAt(i);
          case OutlineAction.moveUp:
            _moveIn(list, id!, -1);
          default:
            _moveIn(list, id!, 1);
        }
        return true;
      }

      if (act(sections)) return;
      for (final s in sections) {
        final units = s['units'] as List<Map<String, dynamic>>;
        if (act(units)) return;
        for (final u in units) {
          if (act(u['lessons'] as List<Map<String, dynamic>>)) return;
        }
      }
      throw StateError('not found: $id');
  }
}

/// A subject's sections as editable maps (the demo edits the same way).
List<Map<String, dynamic>> sectionsToMaps(List<Section> sections) => [
      for (final s in sections)
        <String, dynamic>{
          'id': s.id,
          'title': s.title,
          'units': <Map<String, dynamic>>[
            for (final u in s.units)
              <String, dynamic>{
                'id': u.id,
                'title': u.title,
                'lessons': <Map<String, dynamic>>[for (final l in u.lessons) lessonToMap(l)],
              },
          ],
        },
    ];

final _unitKey = RegExp(r'-s(\d+)-u(\d+)$');

(int, int) _unitOrder(String unitId) {
  final m = _unitKey.firstMatch(unitId);
  return m == null ? (999, 999) : (int.parse(m.group(1)!), int.parse(m.group(2)!));
}

Question questionFromMap(Map<String, dynamic> d) => Question(
      id: d['id'] as String? ?? '',
      text: d['text'] as String? ?? '',
      options: [for (final o in (d['options'] as List?) ?? const []) '$o'],
      correct: (d['correct'] as num?)?.toInt() ?? 0,
      explanation: d['explanation'] as String?,
    );

Map<String, dynamic> questionToMap(Question q) => {
      'id': q.id,
      'text': q.text,
      'options': q.options,
      'correct': q.correct,
      if (q.explanation != null) 'explanation': q.explanation,
    };

/// banks/{subjectId} = {units: {unitId: {title, questions: [...]}}} → one quiz
/// per unit (the first one free) plus an exam model with every question.
List<Quiz> quizzesFromBank(String subjectId, Map<String, dynamic> data) {
  final units = Map<String, dynamic>.from((data['units'] as Map?) ?? const {});
  final ids = units.keys.toList()
    ..sort((a, b) {
      final (sa, ua) = _unitOrder(a);
      final (sb, ub) = _unitOrder(b);
      return sa != sb ? sa - sb : ua - ub;
    });
  final quizzes = <Quiz>[];
  final all = <Question>[];
  for (final unitId in ids) {
    final unit = Map<String, dynamic>.from(units[unitId] as Map);
    final questions = [for (final q in _list(unit['questions'])) questionFromMap(q)];
    if (questions.isEmpty) continue;
    all.addAll(questions);
    final (s, u) = _unitOrder(unitId);
    quizzes.add(Quiz(
      id: '$subjectId-quiz-$s$u',
      subjectId: subjectId,
      unitId: unitId,
      title: 'اختبار: ${unit['title'] ?? ''}',
      kind: QuizKind.unit,
      minutes: questions.length * 2,
      questions: questions,
      isFree: s == 0 && u == 0,
    ));
  }
  if (all.isEmpty) return const [];
  return [
    ...quizzes,
    Quiz(id: '$subjectId-model-1', subjectId: subjectId, title: 'نموذج امتحاني ١', kind: QuizKind.examModel, minutes: 40, questions: all),
  ];
}
