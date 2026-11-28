import 'package:flutter_test/flutter_test.dart';
import 'package:nourlearn/data/tutor/demo_tutor.dart';
import 'package:nourlearn/data/tutor/tutor_repository.dart';

void main() {
  test('real builds: no sample answers, the teacher is suggested', () async {
    const repo = PendingTutorRepository();
    expect(repo.canAnswer, isFalse);
    expect(repo.isDemo, isFalse);
    final answer = await repo.ask(subjectId: 'intensive-math', question: 'اشرحلي النهايات');
    expect(answer, contains('تحويل إلى الأستاذ'));
    expect(DemoTutorRepository(delay: Duration.zero).canAnswer, isTrue);
  });
}
