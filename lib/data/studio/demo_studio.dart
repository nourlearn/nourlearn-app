import '../../domain/content.dart';
import '../../domain/exams.dart';
import '../../domain/studio.dart';
import 'studio_repository.dart';

typedef PublishLesson = void Function(String unitId, Lesson lesson, {DateTime? publishAt});
typedef PublishQuestion = void Function({required String unitId, required String unitTitle, required Question question});

/// In-memory studio. Approving calls the publish callbacks so the lesson or
/// question shows up for students straight away, as the server will.
class DemoStudioRepository implements StudioRepository {
  DemoStudioRepository({this.delay = const Duration(milliseconds: 250), this.publishLesson, this.publishQuestion}) {
    final now = DateTime.now();
    _submissions.addAll([
      Submission(
        id: 'sub-seed-1',
        kind: SubmissionKind.lesson,
        subjectId: 'intensive-physics',
        authorName: 'أستاذ الفيزياء',
        createdAt: now.subtract(const Duration(hours: 5)),
        lesson: const LessonDraft(
          unitId: 'intensive-physics-s0-u0',
          unitTitle: 'الوحدة الأولى',
          title: 'مراجعة سريعة قبل الاختبار',
          minutes: 24,
          videoId: 'demo-video-1',
          attachments: ['ملخص الوحدة.pdf'],
        ),
      ),
      Submission(
        id: 'sub-seed-2',
        kind: SubmissionKind.announcement,
        subjectId: 'intensive-chemistry',
        authorName: 'أستاذ الكيمياء',
        createdAt: now.subtract(const Duration(hours: 1)),
        announcement: Announcement(
          id: 'ann-seed-2',
          title: 'جلسة أسئلة يوم الخميس',
          body: 'رح جاوب على أكتر الأسئلة اللي وصلتني من المدرس الذكي بدرس جديد.',
          audience: Audience.subject,
          target: 'intensive-chemistry',
          authorName: 'أستاذ الكيمياء',
          createdAt: now.subtract(const Duration(hours: 1)),
        ),
      ),
    ]);
    _announcements.add(
      Announcement(
        id: 'ann-seed-1',
        title: 'أهلاً بمنصة نون',
        body: 'أول درس بكل مادة مجاني. جرّب الاختبارات واسأل المدرس الذكي.',
        audience: Audience.all,
        authorName: 'إدارة المنصة',
        createdAt: now.subtract(const Duration(days: 1)),
      ),
    );
    _forwarded.addAll([
      ForwardedQuestion(
        id: 'fq-seed-1',
        subjectId: 'intensive-math',
        studentId: 'student-rama',
        studentName: 'راما الأحمد',
        text: 'ليش بالنهايات منحلّل البسط قبل ما نعوّض؟',
        askedAt: now.subtract(const Duration(hours: 7)),
      ),
      ForwardedQuestion(
        id: 'fq-seed-2',
        subjectId: 'intensive-math',
        studentId: 'student-omar',
        studentName: 'عمر الحلبي',
        text: 'كيف بعرف إذا النقطة انعطاف أو لا؟',
        askedAt: now.subtract(const Duration(hours: 2)),
      ),
    ]);
  }

  final Duration delay;
  final PublishLesson? publishLesson;
  final PublishQuestion? publishQuestion;

  final List<Submission> _submissions = [];
  final List<Announcement> _announcements = [];
  final List<ForwardedQuestion> _forwarded = [];
  int _seq = 0;

  Future<void> _wait() => Future<void>.delayed(delay);
  String _id(String prefix) => '$prefix-${DateTime.now().microsecondsSinceEpoch}-${_seq++}';

  @override
  bool get isDemo => true;

  @override
  Future<List<Submission>> submissions({String? subjectId, ReviewStatus? status}) async {
    await _wait();
    final list = _submissions
        .where((s) => (subjectId == null || s.subjectId == subjectId) && (status == null || s.status == status))
        .toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  @override
  Future<Submission> submit(Submission submission) async {
    await _wait();
    final saved = submission.withId(_id('sub'));
    _submissions.add(saved);
    return saved;
  }

  @override
  Future<Submission> review(String submissionId, {required bool approve, String? note}) async {
    await _wait();
    final i = _submissions.indexWhere((s) => s.id == submissionId);
    if (i < 0 || _submissions[i].status != ReviewStatus.pending) {
      throw StateError('already reviewed');
    }
    final s = _submissions[i].reviewed(approve ? ReviewStatus.approved : ReviewStatus.rejected, note);
    _submissions[i] = s;
    if (approve) _publish(s);
    return s;
  }

  void _publish(Submission s) {
    switch (s.kind) {
      case SubmissionKind.lesson:
        final d = s.lesson!;
        publishLesson?.call(
          d.unitId,
          Lesson(
            id: '${d.unitId}-x${s.id.hashCode.abs()}',
            title: d.title,
            minutes: d.minutes,
            isFree: d.isFree,
            videoId: d.videoId,
            attachments: [
              for (var i = 0; i < d.attachments.length; i++)
                Attachment(id: '${s.id}-a$i', title: d.attachments[i], sizeKb: 900 + i * 300),
            ],
          ),
          publishAt: d.publishAt,
        );
      case SubmissionKind.question:
        final d = s.question!;
        publishQuestion?.call(
          unitId: d.unitId,
          unitTitle: d.unitTitle,
          question: Question(
            id: '${d.unitId}-tq${s.id.hashCode.abs()}',
            text: d.text,
            options: d.options,
            correct: d.correct,
            explanation: d.explanation,
            imageId: d.imageId,
          ),
        );
      case SubmissionKind.announcement:
        _announcements.add(s.announcement!);
    }
  }

  @override
  Future<List<Announcement>> announcements() async {
    await _wait();
    return [..._announcements]..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  @override
  Future<Announcement> publishAnnouncement(Announcement announcement) async {
    await _wait();
    _announcements.add(announcement);
    return announcement;
  }

  @override
  Future<List<ForwardedQuestion>> forwarded({String? subjectKey, String? studentId}) async {
    await _wait();
    return _forwarded
        .where((q) =>
            (subjectKey == null || subjectKeyOf(q.subjectId) == subjectKey) &&
            (studentId == null || q.studentId == studentId))
        .toList()
      ..sort((a, b) => b.askedAt.compareTo(a.askedAt));
  }

  @override
  Future<ForwardedQuestion> forward({
    required String subjectId,
    required String studentId,
    required String studentName,
    required String text,
  }) async {
    await _wait();
    final q = ForwardedQuestion(
      id: _id('fq'),
      subjectId: subjectId,
      studentId: studentId,
      studentName: studentName,
      text: text,
      askedAt: DateTime.now(),
    );
    _forwarded.add(q);
    return q;
  }

  @override
  Future<void> answerForwarded(String questionId, String answer) async {
    await _wait();
    final i = _forwarded.indexWhere((q) => q.id == questionId);
    if (i >= 0) _forwarded[i] = _forwarded[i].answerWith(answer);
  }

  @override
  Future<TeacherStats> stats(String subjectKey) async {
    await _wait();
    final seed = subjectKey.codeUnits.fold<int>(0, (a, c) => a + c);
    return TeacherStats(
      subscribers: 40 + seed % 60,
      lessonViews: 600 + seed * 3,
      averageQuizPercent: 60 + seed % 25,
      monthIncomeSyp: (40 + seed % 60) * 900 * 40 ~/ 100,
      sharePercent: 40,
      topQuestions: const ['كيف منعرف نوع النقطة الحرجة؟', 'شو الفرق بين النهاية والقيمة؟', 'متى منستعمل التكامل بالتجزئة؟'],
    );
  }
}
