/// The smart tutor (guide sections 7 and 20). With the server: a Cloud
/// Function finds the teacher's own passages (RAG) and asks the model in the
/// teacher's style; it is locked during the scheduled exams.
abstract interface class TutorRepository {
  bool get isDemo;

  Future<String> ask({required String subjectId, required String question, String? lessonTitle});
}
