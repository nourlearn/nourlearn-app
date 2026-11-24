import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/team.dart';

Map<String, dynamic> styleToMap(TutorStyle s) => {
      'instructions': s.instructions,
      'examples': [
        for (final (q, a) in s.examples) {'q': q, 'a': a},
      ],
      'updatedAt': DateTime.now().toIso8601String(),
    };

TutorStyle styleFromMap(Map<String, dynamic> d) => TutorStyle(
      instructions: d['instructions'] as String? ?? '',
      examples: [
        for (final e in (d['examples'] as List?) ?? const [])
          if (e is Map) ('${e['q'] ?? ''}', '${e['a'] ?? ''}'),
      ],
    );

/// brain/{subjectKey}: the teacher's instructions and model answers for
/// their subject's tutor. (The files wait for Storage on the paid plan.)
class FirestoreBrainRepository {
  FirestoreBrainRepository({FirebaseFirestore? db}) : _db = db ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  /// Only the subjects this user may read (a teacher: their own).
  Future<Map<String, TutorStyle>> styles(Iterable<String> subjectKeys) async {
    final out = <String, TutorStyle>{};
    for (final key in subjectKeys) {
      try {
        final d = (await _db.collection('brain').doc(key).get()).data();
        if (d != null) out[key] = styleFromMap(d);
      } on FirebaseException {
        // Not this user's subject.
      }
    }
    return out;
  }

  Future<void> save(String subjectKey, TutorStyle style) =>
      _db.collection('brain').doc(subjectKey).set(styleToMap(style));
}

/// audit/{id}: append-only log of what the administration did.
class FirestoreAuditRepository {
  FirestoreAuditRepository({FirebaseFirestore? db}) : _db = db ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  Future<List<AuditEntry>> recent({int limit = 200}) async {
    final snap = await _db.collection('audit').orderBy('at', descending: true).limit(limit).get();
    return [
      for (final d in snap.docs)
        AuditEntry(
          at: DateTime.tryParse(d.data()['at'] as String? ?? '') ?? DateTime(2026),
          actor: d.data()['actor'] as String? ?? '',
          action: d.data()['action'] as String? ?? '',
          detail: d.data()['detail'] as String? ?? '',
        ),
    ];
  }

  Future<void> add(AuditEntry e, String uid) => _db.collection('audit').add({
        'at': e.at.toIso8601String(),
        'actor': e.actor,
        'action': e.action,
        'detail': e.detail,
        'uid': uid,
      });
}
