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
}
