/// The smart tutor (guide sections 7 and 20). With the server: a Cloud
/// Function finds the teacher's own passages (RAG) and asks the model in the
/// teacher's style; it is locked during the scheduled exams.
abstract interface class TutorRepository {
  bool get isDemo;

  /// False until the real tutor is on the server: questions then don't count
  /// against the daily limit and the student is pointed to their teacher.
  bool get canAnswer;

  Future<String> ask({required String subjectId, required String question, String? lessonTitle});
}

/// Real builds before the server exists: no sample answers. The student is
/// told the truth and can forward the question to their teacher.
class PendingTutorRepository implements TutorRepository {
  const PendingTutorRepository();

  static const message = 'المدرس الذكي لسا عم يتعلّم من ملفات أساتذتك، وبيشتغل قريباً.\n'
      'هلق فيك تكبس «حوّل للأستاذ» تحت سؤالك، وبيوصلك جواب أستاذك بالإشعارات.';

  @override
  bool get isDemo => false;

  @override
  bool get canAnswer => false;

  @override
  Future<String> ask({required String subjectId, required String question, String? lessonTitle}) async => message;
}
