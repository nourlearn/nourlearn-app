import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/auth/auth_repository.dart';
import '../data/auth/demo_auth.dart';

/// Where the students list comes from: demo by default, Firestore in real
/// builds (main.dart). Guide v1.10.
final studentsDirectoryProvider = Provider<StudentsDirectory>((ref) => DemoStudentsDirectory());

/// All students, newest first. Loaded once per visit to the dashboard (one
/// read per student on Firestore) and refreshed with the refresh button.
final studentsProvider = FutureProvider<List<StudentRow>>((ref) async {
  final list = await ref.watch(studentsDirectoryProvider).all();
  final sorted = [...list]..sort((a, b) {
      final x = a.joinedAt, y = b.joinedAt;
      if (x == null && y == null) return 0;
      if (x == null) return 1;
      if (y == null) return -1;
      return y.compareTo(x);
    });
  return sorted;
});
