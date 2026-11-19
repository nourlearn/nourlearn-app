import '../../domain/content.dart';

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
