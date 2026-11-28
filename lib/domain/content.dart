import 'package:flutter/foundation.dart';

/// Course content, top to bottom (guide, phase 1):
/// Track (مكثّفات / المنهاج الكامل / التأسيس) → Subject → Section (قسم) →
/// Unit (وحدة) → Lesson (درس).

enum TrackKind {
  /// Intensive summaries before the exams (launch: before June 2027).
  intensive,

  /// The full curriculum (from next school year).
  fullCourse,

  /// Foundation from earlier years, sold separately.
  foundation,
}

@immutable
class Track {
  const Track({required this.id, required this.kind, required this.title, required this.subtitle});

  final String id;
  final TrackKind kind;
  final String title;
  final String subtitle;
}

@immutable
class Subject {
  const Subject({
    required this.id,
    required this.trackId,
    required this.title,
    required this.glyph,
    required this.teacherName,
    required this.sections,
  });

  final String id;
  final String trackId;
  final String title;

  /// One or two characters shown in the subject's badge.
  final String glyph;
  final String teacherName;
  final List<Section> sections;

  Iterable<Unit> get units => sections.expand((s) => s.units);
  Iterable<Lesson> get lessons => units.expand((u) => u.lessons);
  int get lessonCount => lessons.length;
  int get fileCount => lessons.fold(0, (n, l) => n + l.attachments.length);
}

@immutable
class Section {
  const Section({required this.id, required this.title, required this.units});

  final String id;
  final String title;
  final List<Unit> units;
}

@immutable
class Unit {
  const Unit({required this.id, required this.title, required this.lessons});

  final String id;
  final String title;
  final List<Lesson> lessons;
}

@immutable
class Lesson {
  const Lesson({
    required this.id,
    required this.title,
    required this.minutes,
    this.isFree = false,
    this.videoId,
    this.attachments = const [],
  });

  final String id;
  final String title;
  final int minutes;

  /// Open without a subscription (a taste of the subject).
  final bool isFree;

  /// Bunny Stream video id; null until the teacher uploads it.
  final String? videoId;
  final List<Attachment> attachments;
}

@immutable
class Attachment {
  const Attachment({required this.id, required this.title, required this.sizeKb});

  final String id;
  final String title;
  final int sizeKb;

  String get sizeLabel => sizeKb >= 1024 ? '${(sizeKb / 1024).toStringAsFixed(1)} MB' : '$sizeKb KB';
}

/// Where a lesson sits, for navigation (previous / next) and breadcrumbs.
@immutable
class LessonRef {
  const LessonRef({required this.subject, required this.section, required this.unit, required this.lesson, required this.index});

  final Subject subject;
  final Section section;
  final Unit unit;
  final Lesson lesson;

  /// 1-based position inside its unit.
  final int index;
}

extension SubjectLookup on Subject {
  /// All lessons in order with their place in the tree.
  List<LessonRef> get lessonRefs => [
        for (final section in sections)
          for (final unit in section.units)
            for (var i = 0; i < unit.lessons.length; i++)
              LessonRef(subject: this, section: section, unit: unit, lesson: unit.lessons[i], index: i + 1),
      ];

  LessonRef? refOf(String lessonId) {
    for (final r in lessonRefs) {
      if (r.lesson.id == lessonId) return r;
    }
    return null;
  }

  LessonRef? nextAfter(String lessonId) {
    final refs = lessonRefs;
    final i = refs.indexWhere((r) => r.lesson.id == lessonId);
    return i >= 0 && i + 1 < refs.length ? refs[i + 1] : null;
  }
}

/// A change the teacher makes to their subject's outline (guide v1.13):
/// sections, units and lessons can be added, renamed, moved and deleted.
enum OutlineAction { addSection, addUnit, rename, delete, moveUp, moveDown }

@immutable
class OutlineChange {
  const OutlineChange(this.action, {this.targetId, this.title});

  const OutlineChange.addSection(String title) : this(OutlineAction.addSection, title: title);
  const OutlineChange.addUnit(String sectionId, String title) : this(OutlineAction.addUnit, targetId: sectionId, title: title);
  const OutlineChange.rename(String id, String title) : this(OutlineAction.rename, targetId: id, title: title);
  const OutlineChange.delete(String id) : this(OutlineAction.delete, targetId: id);
  const OutlineChange.move(String id, {required bool up}) : this(up ? OutlineAction.moveUp : OutlineAction.moveDown, targetId: id);

  final OutlineAction action;

  /// The section, unit or lesson the change is about (the section for
  /// [OutlineAction.addUnit]).
  final String? targetId;
  final String? title;
}
