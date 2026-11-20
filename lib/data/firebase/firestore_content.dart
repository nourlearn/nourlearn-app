import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/content.dart';
import '../content/content_repository.dart';
import 'codec.dart';

/// tracks/{id} and subjects/{id} (see firestore.rules for who may write).
class FirestoreContentRepository implements ContentRepository {
  FirestoreContentRepository({FirebaseFirestore? db}) : _db = db ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  @override
  bool get isDemo => false;

  @override
  Future<List<Track>> tracks() async {
    final snap = await _db.collection('tracks').orderBy('order').get();
    return [for (final d in snap.docs) trackFromMap(d.id, d.data())];
  }

  @override
  Future<List<Subject>> subjects(String trackId) async {
    final snap = await _db.collection('subjects').where('trackId', isEqualTo: trackId).get();
    final docs = [...snap.docs]
      ..sort((a, b) => ((a.data()['order'] as num?) ?? 0).compareTo((b.data()['order'] as num?) ?? 0));
    return [for (final d in docs) subjectFromMap(d.id, d.data())];
  }

  @override
  Future<Subject?> subject(String subjectId) async {
    final d = await _db.collection('subjects').doc(subjectId).get();
    final data = d.data();
    return data == null ? null : subjectFromMap(d.id, data);
  }

  @override
  Future<void> addSection(String subjectId, String title) => editSections(_db, subjectId, (sections) {
        sections.add({'id': '$subjectId-s${sections.length}', 'title': title, 'units': <Object>[]});
      });

  @override
  Future<void> addUnit(String subjectId, String sectionId, String title) => editSections(_db, subjectId, (sections) {
        final section = sections.firstWhere((s) => s['id'] == sectionId);
        final units = section['units'] as List<Map<String, dynamic>>;
        units.add({'id': '$sectionId-u${units.length}', 'title': title, 'lessons': <Object>[]});
      });
}

/// Read-modify-write of a subject's outline in one transaction, with every
/// nested list made editable.
Future<void> editSections(
  FirebaseFirestore db,
  String subjectId,
  void Function(List<Map<String, dynamic>> sections) change,
) =>
    db.runTransaction((tx) async {
      final ref = db.collection('subjects').doc(subjectId);
      final snap = await tx.get(ref);
      final sections = editableSections(snap.data()?['sections']);
      change(sections);
      tx.update(ref, {'sections': sections, 'updatedAt': DateTime.now().toIso8601String()});
    });
