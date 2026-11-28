import 'package:flutter_test/flutter_test.dart';
import 'package:nourlearn/data/studio/brain_notes.dart';

void main() {
  test('«شروحاتي» form checks (guide v1.11)', () {
    expect(BrainNote.problem(title: '', unit: '', body: 'x'), 'اكتب عنواناً للشرح');
    expect(BrainNote.problem(title: 'عنوان', unit: '', body: '  '), 'اكتب الشرح نفسه');
    expect(BrainNote.problem(title: 'عنوان', unit: '', body: 'x' * (BrainNote.maxBody + 1)), contains('طويل'));
    expect(BrainNote.problem(title: 'عنوان', unit: 'الوحدة ٣', body: 'شرح'), isNull);
  });

  test('notes are saved, edited and deleted per subject', () async {
    final r = InMemoryBrainNotes();
    await r.save('math', title: 'أ', unit: '', body: 'ب', authorUid: 'u');
    final id = (await r.list('math')).single.id;
    await r.save('math', id: id, title: 'أ٢', unit: '', body: 'ب', authorUid: 'u');
    expect((await r.list('math')).single.title, 'أ٢');
    expect(await r.list('physics'), isEmpty);
    await r.delete('math', id);
    expect(await r.list('math'), isEmpty);
  });
}
