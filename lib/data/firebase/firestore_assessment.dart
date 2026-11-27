import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/big_exam.dart';
import '../../domain/exams.dart';
import '../../domain/placement.dart';
import '../exams/assessment_repository.dart';
import '../exams/demo_assessment.dart';

Map<String, dynamic> examToMap(ScheduledExam e) => {
      'title': e.title,
      'trackId': e.trackId,
      'startsAt': Timestamp.fromDate(e.startsAt),
      'minutes': e.minutes,
    };

ScheduledExam examFromMap(String id, Map<String, dynamic> d) => ScheduledExam(
      id: id,
      title: d['title'] as String? ?? '',
      trackId: d['trackId'] as String? ?? '',
      startsAt: d['startsAt'] is Timestamp ? (d['startsAt'] as Timestamp).toDate() : DateTime(2026),
      minutes: (d['minutes'] as num?)?.toInt() ?? 60,
    );

/// config/cutoffs (guide v1.13). Old documents stored percents: they are
/// turned into totals of the full mark.
CutoffTable cutoffsFromMap(Map<String, dynamic>? d) {
  final max = (d?['maxTotal'] as num?)?.toDouble() ?? CutoffTable.defaultMaxTotal;
  double? valueOf(Map e) {
    final total = (e['total'] as num?)?.toDouble();
    if (total != null) return total;
    final percent = (e['percent'] as num?)?.toDouble();
    return percent == null ? null : percent * max / 100;
  }

  return CutoffTable(maxTotal: max, items: [
    for (final e in (d?['items'] as List?) ?? const [])
      if (e is Map && e['name'] is String && valueOf(e) != null) Cutoff(e['name'] as String, valueOf(e)!),
  ]);
}

Map<String, dynamic> cutoffsToMap(CutoffTable t) => {
      'maxTotal': t.maxTotal,
      'items': [
        for (final c in t.items) {'name': c.specialization, 'total': c.total},
      ],
      'updatedAt': DateTime.now().toIso8601String(),
    };

Map<String, dynamic> attemptToMap(QuizAttempt a, String uid) => {
      'uid': uid,
      'quizId': a.quizId,
      'answers': a.answers,
      'correctCount': a.correctCount,
      'total': a.total,
      'seconds': a.seconds,
      'at': a.at.toIso8601String(),
    };

QuizAttempt attemptFromMap(Map<String, dynamic> d) => QuizAttempt(
      quizId: d['quizId'] as String? ?? '',
      answers: {
        for (final e in Map<String, dynamic>.from((d['answers'] as Map?) ?? const {}).entries)
          if (e.value is num) e.key: (e.value as num).toInt(),
      },
      correctCount: (d['correctCount'] as num?)?.toInt() ?? 0,
      total: (d['total'] as num?)?.toInt() ?? 0,
      seconds: (d['seconds'] as num?)?.toInt() ?? 0,
      at: DateTime.tryParse(d['at'] as String? ?? '') ?? DateTime(2026),
    );

/// bigExams/{id} (set by the administration) and config/cutoffs. The
/// foundation placement bank is still the hand-checked one in the app.
class FirestoreAssessmentRepository implements AssessmentRepository {
  FirestoreAssessmentRepository({FirebaseFirestore? db}) : _db = db ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> get _exams => _db.collection('bigExams');
  DocumentReference<Map<String, dynamic>> get _cutoffs => _db.collection('config').doc('cutoffs');

  @override
  bool get isDemo => false;

  @override
  Future<List<ScheduledExam>> scheduled() async {
    final snap = await _exams.get();
    return [for (final d in snap.docs) examFromMap(d.id, d.data())]..sort((a, b) => a.startsAt.compareTo(b.startsAt));
  }

  @override
  Future<void> schedule(ScheduledExam exam) => _exams.doc(exam.id).set(examToMap(exam));

  @override
  Future<void> cancel(String examId) => _exams.doc(examId).delete();

  @override
  Future<CutoffTable> cutoffs() async {
    final d = (await _cutoffs.get()).data();
    // Sample numbers until the administration enters last year's averages.
    if (d == null) return DemoAssessmentRepository(delay: Duration.zero).cutoffs();
    return cutoffsFromMap(d);
  }

  @override
  Future<void> saveCutoffs(CutoffTable table) => _cutoffs.set(cutoffsToMap(table));

  /// placement/{id} (guide v1.13): the teachers' bank; the built-in demo
  /// questions until the first one is written.
  @override
  Future<List<PlacementQuestion>> placementBank() async {
    final snap = await _db.collection('placement').limit(500).get();
    if (snap.docs.isEmpty) return DemoAssessmentRepository(delay: Duration.zero).placementBank();
    return [for (final d in snap.docs) placementFromMap(d.id, d.data())];
  }

  @override
  Future<List<PlacementQuestion>> placementOf(String subjectKey) async {
    final snap = await _db.collection('placement').where('subjectKey', isEqualTo: subjectKey).get();
    return [for (final d in snap.docs) placementFromMap(d.id, d.data())];
  }

  @override
  Future<void> addPlacement(String subjectKey, PlacementQuestion q) =>
      _db.collection('placement').add(placementToMap(subjectKey, q));

  @override
  Future<void> deletePlacement(String id) => _db.collection('placement').doc(id).delete();
}

PlacementQuestion placementFromMap(String id, Map<String, dynamic> d) => PlacementQuestion(
      id: id,
      topic: d['topic'] as String? ?? '',
      level: (d['level'] as num?)?.toInt() ?? 2,
      text: d['text'] as String? ?? '',
      options: [for (final o in (d['options'] as List?) ?? const []) '$o'],
      correct: (d['correct'] as num?)?.toInt() ?? 0,
    );

Map<String, dynamic> placementToMap(String subjectKey, PlacementQuestion q) => {
      'subjectKey': subjectKey,
      'topic': q.topic,
      'level': q.level,
      'text': q.text,
      'options': q.options,
      'correct': q.correct,
    };

/// users/{uid}/attempts: a student's finished quizzes and comprehensive
/// exams (one per exam: its id is the exam id), plus when they last read
/// their notifications.
class FirestoreStudentRecords {
  FirestoreStudentRecords({FirebaseFirestore? db}) : _db = db ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> _attempts(String uid) =>
      _db.collection('users').doc(uid).collection('attempts');

  Future<List<QuizAttempt>> attempts(String uid) async {
    final snap = await _attempts(uid).get();
    return [for (final d in snap.docs) attemptFromMap(d.data())]..sort((a, b) => a.at.compareTo(b.at));
  }

  Future<void> addAttempt(String uid, QuizAttempt a) {
    final data = attemptToMap(a, uid);
    if (a.quizId.startsWith('big-')) return _attempts(uid).doc(a.quizId).set(data);
    return _attempts(uid).add(data);
  }

  /// users/{uid}.app: progress, notes, favourites and settings, so they
  /// follow the student to another device.
  Future<Map<String, dynamic>> appState(String uid) async {
    final d = (await _db.collection('users').doc(uid).get()).data();
    return d?['app'] is Map ? Map<String, dynamic>.from(d!['app'] as Map) : const {};
  }

  /// Replaces one key of users/{uid}.app (whole value, so removals stick).
  Future<void> saveApp(String uid, String key, Object value) => _db.collection('users').doc(uid).set(
        {
          'app': {key: value},
        },
        SetOptions(mergeFields: [FieldPath(['app', key])]),
      );

  Future<DateTime?> noticesSeenAt(String uid) async {
    final d = (await _db.collection('users').doc(uid).get()).data();
    return d?['noticesSeenAt'] is String ? DateTime.tryParse(d!['noticesSeenAt'] as String) : null;
  }

  Future<void> markNoticesSeen(String uid, DateTime at) =>
      _db.collection('users').doc(uid).set({'noticesSeenAt': at.toIso8601String()}, SetOptions(merge: true));
}
