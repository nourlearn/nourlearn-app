import 'package:flutter_test/flutter_test.dart';
import 'package:nourlearn/data/exams/demo_assessment.dart';
import 'package:nourlearn/data/firebase/firestore_assessment.dart';
import 'package:nourlearn/domain/placement.dart';

void main() {
  test('teachers add placement questions per subject (guide v1.13)', () async {
    final r = DemoAssessmentRepository(delay: Duration.zero);
    final before = (await r.placementBank()).length;
    const q = PlacementQuestion(id: '', topic: 'المعادلات', level: 2, text: 'x + 1 = 3', options: ['2', '3', '4', '1'], correct: 0);
    await r.addPlacement('math', q);
    final mine = await r.placementOf('math');
    expect(mine.single.topic, 'المعادلات');
    expect(await r.placementOf('physics'), isEmpty);
    expect((await r.placementBank()).length, before + 1);
    await r.deletePlacement(mine.single.id);
    expect(await r.placementOf('math'), isEmpty);
  });

  test('placement documents round trip', () {
    const q = PlacementQuestion(id: 'x', topic: 'القوى', level: 3, text: r'$2^5$', options: ['32', '16', '10', '25'], correct: 0);
    final m = placementToMap('math', q);
    expect(m['subjectKey'], 'math');
    final back = placementFromMap('x', m);
    expect(back.level, 3);
    expect(back.options.length, 4);
  });
}
