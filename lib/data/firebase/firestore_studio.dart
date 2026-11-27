import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../domain/exams.dart';
import '../../domain/studio.dart';
import '../../domain/team.dart';
import '../exams/exam_repository.dart';
import '../studio/studio_repository.dart';
import 'codec.dart';

DateTime _date(Object? v) => v is String ? (DateTime.tryParse(v) ?? DateTime(2026)) : DateTime(2026);
String _now() => DateTime.now().toIso8601String();

Map<String, dynamic> _announcementToMap(Announcement a) => {
      'title': a.title,
      'body': a.body,
      'audience': a.audience.name,
      if (a.target != null) 'target': a.target,
      'authorName': a.authorName,
      'createdAt': a.createdAt.toIso8601String(),
    };

Announcement _announcementFromMap(String id, Map<String, dynamic> d) => Announcement(
      id: id,
      title: d['title'] as String? ?? '',
      body: d['body'] as String? ?? '',
      audience: Audience.values.firstWhere((a) => a.name == d['audience'], orElse: () => Audience.all),
      target: d['target'] as String?,
      authorName: d['authorName'] as String? ?? '',
      createdAt: _date(d['createdAt']),
    );

/// Teacher submissions and their review, announcements and forwarded tutor
/// questions, in Firestore. Approving publishes in the same transaction.
class FirestoreStudioRepository implements StudioRepository {
  FirestoreStudioRepository({FirebaseFirestore? db, FirebaseAuth? auth})
      : _db = db ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance;

  final FirebaseFirestore _db;
  final FirebaseAuth _auth;

  String get _uid => _auth.currentUser?.uid ?? '';

  @override
  bool get isDemo => false;

  Map<String, dynamic> _toMap(Submission s) => {
        'kind': s.kind.name,
        'subjectId': s.subjectId,
        'authorName': s.authorName,
        'authorUid': _uid,
        'createdAt': s.createdAt.toIso8601String(),
        'status': s.status.name,
        if (s.lesson != null)
          'lesson': {
            'unitId': s.lesson!.unitId,
            'unitTitle': s.lesson!.unitTitle,
            'title': s.lesson!.title,
            'minutes': s.lesson!.minutes,
            if (s.lesson!.videoId != null) 'videoId': s.lesson!.videoId,
            'isFree': s.lesson!.isFree,
            'attachments': s.lesson!.attachments,
            if (s.lesson!.publishAt != null) 'publishAt': s.lesson!.publishAt!.toIso8601String(),
          },
        if (s.question != null)
          'question': {
            'unitId': s.question!.unitId,
            'unitTitle': s.question!.unitTitle,
            'text': s.question!.text,
            'options': s.question!.options,
            'correct': s.question!.correct,
            if (s.question!.explanation != null) 'explanation': s.question!.explanation,
            if (s.question!.imageId != null) 'imageId': s.question!.imageId,
          },
        if (s.announcement != null) 'announcement': _announcementToMap(s.announcement!),
      };

  Submission _fromDoc(String id, Map<String, dynamic> d) {
    final l = d['lesson'] is Map ? Map<String, dynamic>.from(d['lesson'] as Map) : null;
    final q = d['question'] is Map ? Map<String, dynamic>.from(d['question'] as Map) : null;
    final a = d['announcement'] is Map ? Map<String, dynamic>.from(d['announcement'] as Map) : null;
    return Submission(
      id: id,
      kind: SubmissionKind.values.firstWhere((k) => k.name == d['kind'], orElse: () => SubmissionKind.lesson),
      subjectId: d['subjectId'] as String? ?? '',
      authorName: d['authorName'] as String? ?? '',
      createdAt: _date(d['createdAt']),
      status: ReviewStatus.values.firstWhere((s) => s.name == d['status'], orElse: () => ReviewStatus.pending),
      reviewNote: d['reviewNote'] as String?,
      lesson: l == null
          ? null
          : LessonDraft(
              unitId: l['unitId'] as String? ?? '',
              unitTitle: l['unitTitle'] as String? ?? '',
              title: l['title'] as String? ?? '',
              minutes: (l['minutes'] as num?)?.toInt() ?? 0,
              videoId: l['videoId'] as String?,
              isFree: l['isFree'] as bool? ?? false,
              attachments: [for (final f in (l['attachments'] as List?) ?? const []) '$f'],
              publishAt: l['publishAt'] is String ? DateTime.tryParse(l['publishAt'] as String) : null,
            ),
      question: q == null
          ? null
          : QuestionDraft(
              unitId: q['unitId'] as String? ?? '',
              unitTitle: q['unitTitle'] as String? ?? '',
              text: q['text'] as String? ?? '',
              options: [for (final o in (q['options'] as List?) ?? const []) '$o'],
              correct: (q['correct'] as num?)?.toInt() ?? 0,
              explanation: q['explanation'] as String?,
              imageId: q['imageId'] as String?,
            ),
      announcement: a == null ? null : _announcementFromMap(id, a),
    );
  }

  @override
  Future<List<Submission>> submissions({String? subjectId, ReviewStatus? status}) async {
    Query<Map<String, dynamic>> q = _db.collection('submissions');
    // A teacher may only read their own submissions (firestore.rules).
    if (subjectId != null) q = q.where('subjectId', isEqualTo: subjectId).where('authorUid', isEqualTo: _uid);
    if (status != null) q = q.where('status', isEqualTo: status.name);
    final snap = await q.get();
    return [for (final d in snap.docs) _fromDoc(d.id, d.data())]..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  @override
  Future<Submission> submit(Submission submission) async {
    final ref = _db.collection('submissions').doc();
    await ref.set(_toMap(submission));
    return submission.withId(ref.id);
  }

  @override
  Future<Submission> review(String submissionId, {required bool approve, String? note}) {
    final ref = _db.collection('submissions').doc(submissionId);
    return _db.runTransaction((tx) async {
      final snap = await tx.get(ref);
      final data = snap.data();
      if (data == null) throw StateError('missing');
      final s = _fromDoc(snap.id, data);
      if (s.status != ReviewStatus.pending) throw StateError('already reviewed');

      // Reads first (Firestore transactions), then writes.
      final subjectRef = _db.collection('subjects').doc(s.subjectId);
      final subjectSnap = approve && s.kind == SubmissionKind.lesson ? await tx.get(subjectRef) : null;

      if (approve) {
        switch (s.kind) {
          case SubmissionKind.lesson:
            final d = s.lesson!;
            final sections = editableSections(subjectSnap?.data()?['sections']);
            final lesson = {
              'id': '${d.unitId}-l${DateTime.now().millisecondsSinceEpoch}',
              'title': d.title,
              'minutes': d.minutes,
              'isFree': d.isFree,
              if (d.videoId != null) 'videoId': d.videoId,
              'attachments': [
                for (var i = 0; i < d.attachments.length; i++)
                  {'id': '${snap.id}-a$i', 'title': d.attachments[i], 'sizeKb': 0},
              ],
              if (d.publishAt != null) 'publishAt': d.publishAt!.toIso8601String(),
            };
            var placed = false;
            for (final section in sections) {
              for (final unit in section['units'] as List<Map<String, dynamic>>) {
                if (unit['id'] == d.unitId) {
                  (unit['lessons'] as List).add(lesson);
                  placed = true;
                }
              }
            }
            if (!placed) throw StateError('unit ${d.unitId} not found');
            tx.update(subjectRef, {'sections': sections, 'updatedAt': _now()});
          case SubmissionKind.question:
            final d = s.question!;
            final q = Question(
              id: '${d.unitId}-q${DateTime.now().millisecondsSinceEpoch}',
              text: d.text,
              options: d.options,
              correct: d.correct,
              explanation: d.explanation,
              imageId: d.imageId,
            );
            tx.set(
              _db.collection('banks').doc(s.subjectId),
              {
                'units': {
                  d.unitId: {
                    'title': d.unitTitle,
                    'questions': FieldValue.arrayUnion([questionToMap(q)]),
                  },
                },
              },
              SetOptions(merge: true),
            );
          case SubmissionKind.announcement:
            tx.set(_db.collection('announcements').doc(), _announcementToMap(s.announcement!));
        }
      }
      final status = approve ? ReviewStatus.approved : ReviewStatus.rejected;
      tx.update(ref, {'status': status.name, 'reviewNote': note, 'reviewedAt': _now()});
      return s.reviewed(status, note);
    });
  }

  @override
  Future<List<Announcement>> announcements() async {
    final snap = await _db.collection('announcements').orderBy('createdAt', descending: true).limit(50).get();
    return [for (final d in snap.docs) _announcementFromMap(d.id, d.data())];
  }

  @override
  Future<Announcement> publishAnnouncement(Announcement announcement) async {
    await _db.collection('announcements').add(_announcementToMap(announcement));
    return announcement;
  }

  ForwardedQuestion _forwardedFromDoc(String id, Map<String, dynamic> d) => ForwardedQuestion(
        id: id,
        subjectId: d['subjectId'] as String? ?? '',
        studentId: d['studentId'] as String? ?? '',
        studentName: d['studentName'] as String? ?? '',
        text: d['text'] as String? ?? '',
        askedAt: _date(d['askedAt']),
        answer: d['answer'] as String?,
        answeredAt: d['answeredAt'] is String ? DateTime.tryParse(d['answeredAt'] as String) : null,
      );

  @override
  Future<List<ForwardedQuestion>> forwarded({String? subjectKey, String? studentId}) async {
    Query<Map<String, dynamic>> q = _db.collection('forwarded');
    if (subjectKey != null) q = q.where('subjectKey', isEqualTo: subjectKey);
    if (studentId != null) q = q.where('studentId', isEqualTo: studentId);
    final snap = await q.get();
    return [for (final d in snap.docs) _forwardedFromDoc(d.id, d.data())]..sort((a, b) => b.askedAt.compareTo(a.askedAt));
  }

  @override
  Future<ForwardedQuestion> forward({
    required String subjectId,
    required String studentId,
    required String studentName,
    required String text,
  }) async {
    final now = DateTime.now();
    final ref = await _db.collection('forwarded').add({
      'subjectId': subjectId,
      'subjectKey': subjectKeyOf(subjectId),
      'studentId': studentId,
      'studentName': studentName,
      'text': text,
      'askedAt': now.toIso8601String(),
    });
    return ForwardedQuestion(id: ref.id, subjectId: subjectId, studentId: studentId, studentName: studentName, text: text, askedAt: now);
  }

  @override
  Future<void> answerForwarded(String questionId, String answer) =>
      _db.collection('forwarded').doc(questionId).update({'answer': answer, 'answeredAt': _now()});

  @override
  Future<TeacherStats> stats(String subjectKey) async => const TeacherStats(
        subscribers: 0,
        lessonViews: 0,
        averageQuizPercent: 0,
        monthIncomeSyp: 0,
        sharePercent: 0,
        topQuestions: [],
      );
}

/// banks/{subjectId}: the published questions of a subject.
class FirestoreExamRepository implements ExamRepository {
  FirestoreExamRepository({FirebaseFirestore? db}) : _db = db ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  @override
  Future<List<Quiz>> quizzesForSubject(String subjectId) async {
    final d = await _db.collection('banks').doc(subjectId).get();
    return quizzesFromBank(subjectId, d.data() ?? const {});
  }

  @override
  Future<Quiz?> quiz(String quizId) async {
    final cut = quizId.contains('-quiz-') ? quizId.indexOf('-quiz-') : quizId.indexOf('-model-');
    if (cut < 0) return null;
    final list = await quizzesForSubject(quizId.substring(0, cut));
    for (final q in list) {
      if (q.id == quizId) return q;
    }
    return null;
  }
}

/// config/roles edited from the admin dashboard: admins, teachers (with
/// their subject) and directors, by Google email; names kept alongside.
class FirestoreTeamRepository {
  FirestoreTeamRepository({FirebaseFirestore? db}) : _db = db ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  DocumentReference<Map<String, dynamic>> get _ref => _db.collection('config').doc('roles');

  Future<List<StaffMember>> members() async {
    final d = (await _ref.get()).data() ?? const {};
    final names = Map<String, dynamic>.from((d['names'] as Map?) ?? const {});
    String name(String e) => (names[e] as String?) ?? e;
    return [
      for (final e in (d['admins'] as List?) ?? const [])
        StaffMember(id: '$e', name: name('$e'), contact: '$e', role: StaffRole.admin, permissions: StaffRole.admin.defaults),
      for (final e in Map<String, dynamic>.from((d['teachers'] as Map?) ?? const {}).entries)
        StaffMember(id: e.key, name: name(e.key), contact: e.key, role: StaffRole.teacher, permissions: const {}, subjectKey: '${e.value}'),
      for (final e in (d['directors'] as List?) ?? const [])
        StaffMember(id: '$e', name: name('$e'), contact: '$e', role: StaffRole.director, permissions: StaffRole.director.defaults),
      for (final e in (d['employees'] as List?) ?? const [])
        StaffMember(id: '$e', name: name('$e'), contact: '$e', role: StaffRole.employee, permissions: StaffRole.employee.defaults),
    ];
  }

  Future<void> add({required String name, required String email, required StaffRole role, String? subjectKey}) {
    final e = email.trim().toLowerCase();
    return _ref.set({
      'names': {e: name},
      if (role == StaffRole.admin) 'admins': FieldValue.arrayUnion([e]),
      if (role == StaffRole.director) 'directors': FieldValue.arrayUnion([e]),
      if (role == StaffRole.employee) 'employees': FieldValue.arrayUnion([e]),
      if (role == StaffRole.teacher) 'teachers': {e: subjectKey},
    }, SetOptions(merge: true));
  }

  // Emails contain dots, so the teacher entry is addressed with a FieldPath.
  Future<void> remove(StaffMember m) => _ref.update(<Object, Object?>{
        if (m.role == StaffRole.admin) 'admins': FieldValue.arrayRemove([m.contact]),
        if (m.role == StaffRole.director) 'directors': FieldValue.arrayRemove([m.contact]),
        if (m.role == StaffRole.employee) 'employees': FieldValue.arrayRemove([m.contact]),
        if (m.role == StaffRole.teacher) FieldPath(['teachers', m.contact]): FieldValue.delete(),
      });
}
