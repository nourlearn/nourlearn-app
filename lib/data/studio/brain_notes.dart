import 'package:cloud_firestore/cloud_firestore.dart';

/// «شروحاتي» (guide v1.11): an explanation the teacher writes or pastes for
/// their subject's tutor. Stored as text so teachers can start before file
/// uploads exist; the tutor will search them (RAG) once it is live.
class BrainNote {
  const BrainNote({
    required this.id,
    required this.title,
    required this.unit,
    required this.body,
    this.updatedAt,
  });

  final String id;
  final String title;

  /// Free text: the unit or chapter («التكامل», «الوحدة ٣»…).
  final String unit;
  final String body;
  final DateTime? updatedAt;

  static const maxBody = 20000;
  static const maxTitle = 120;
  static const maxUnit = 80;

  /// Arabic error for the form, or null when it can be saved (pure, tested).
  static String? problem({required String title, required String unit, required String body}) {
    if (title.trim().isEmpty) return 'اكتب عنواناً للشرح';
    if (title.trim().length > maxTitle) return 'العنوان طويل (الحد $maxTitle حرف)';
    if (unit.trim().length > maxUnit) return 'اسم الوحدة طويل (الحد $maxUnit حرف)';
    if (body.trim().isEmpty) return 'اكتب الشرح نفسه';
    if (body.trim().length > maxBody) return 'الشرح طويل (الحد $maxBody حرف). قسّمه إلى شرحين';
    return null;
  }
}

abstract interface class BrainNotesRepository {
  Future<List<BrainNote>> list(String subjectKey);

  /// Creates a note when [id] is null, otherwise replaces it.
  Future<void> save(String subjectKey, {String? id, required String title, required String unit, required String body, required String authorUid});
  Future<void> delete(String subjectKey, String id);
}

class InMemoryBrainNotes implements BrainNotesRepository {
  final _notes = <String, List<BrainNote>>{};
  var _next = 0;

  @override
  Future<List<BrainNote>> list(String subjectKey) async => [...?_notes[subjectKey]];

  @override
  Future<void> save(String subjectKey, {String? id, required String title, required String unit, required String body, required String authorUid}) async {
    final list = _notes.putIfAbsent(subjectKey, () => []);
    final note = BrainNote(id: id ?? 'n${_next++}', title: title.trim(), unit: unit.trim(), body: body.trim(), updatedAt: DateTime.now());
    final i = list.indexWhere((n) => n.id == note.id);
    if (i >= 0) {
      list[i] = note;
    } else {
      list.insert(0, note);
    }
  }

  @override
  Future<void> delete(String subjectKey, String id) async => _notes[subjectKey]?.removeWhere((n) => n.id == id);
}

/// brain/{subjectKey}/notes/{id}; firestore.rules check the owner and sizes.
class FirestoreBrainNotes implements BrainNotesRepository {
  FirestoreBrainNotes({FirebaseFirestore? db}) : _db = db ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> _col(String key) => _db.collection('brain').doc(key).collection('notes');

  @override
  Future<List<BrainNote>> list(String subjectKey) async {
    final snap = await _col(subjectKey).orderBy('updatedAt', descending: true).limit(500).get();
    return [
      for (final d in snap.docs)
        BrainNote(
          id: d.id,
          title: (d.data()['title'] as String?) ?? '',
          unit: (d.data()['unit'] as String?) ?? '',
          body: (d.data()['body'] as String?) ?? '',
          updatedAt: (d.data()['updatedAt'] as Timestamp?)?.toDate(),
        ),
    ];
  }

  @override
  Future<void> save(String subjectKey, {String? id, required String title, required String unit, required String body, required String authorUid}) {
    final ref = id == null ? _col(subjectKey).doc() : _col(subjectKey).doc(id);
    return ref.set({
      'title': title.trim(),
      'unit': unit.trim(),
      'body': body.trim(),
      'authorUid': authorUid,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  @override
  Future<void> delete(String subjectKey, String id) => _col(subjectKey).doc(id).delete();
}
