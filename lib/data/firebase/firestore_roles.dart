import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/app_user.dart';
import '../../domain/studio.dart';

/// config/roles: who is admin, teacher (and of which subject) or director,
/// by Google email. The same document is what firestore.rules checks.
class FirestoreRoles {
  FirestoreRoles({FirebaseFirestore? db}) : _db = db ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  /// The role and, for a teacher, the subject key (math, physics…).
  Future<(UserRole, String?)> roleOf(AppUser user) async {
    final email = user.email?.toLowerCase();
    if (email == null) return (UserRole.student, null);
    final d = (await _db.collection('config').doc('roles').get()).data() ?? const {};
    List<String> list(String k) => [for (final e in (d[k] as List?) ?? const []) '$e'.toLowerCase()];
    if (list('admins').contains(email)) return (UserRole.admin, null);
    final teachers = Map<String, dynamic>.from((d['teachers'] as Map?) ?? const {});
    for (final e in teachers.entries) {
      if (e.key.toLowerCase() == email) return (UserRole.teacher, '${e.value}');
    }
    if (list('directors').contains(email)) return (UserRole.director, null);
    if (list('employees').contains(email)) return (UserRole.employee, null);
    return (UserRole.student, null);
  }
}
