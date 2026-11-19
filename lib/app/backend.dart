import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'session.dart';

/// Demo builds (`--dart-define=DEMO=true`) keep every repository in memory;
/// real builds use Firebase for sign-in, profiles, roles and content.
const bool kDemoBackend = bool.fromEnvironment('DEMO');

/// Whether this run uses the demo data (true in tests and demo builds).
final isDemoProvider = Provider<bool>((ref) => ref.watch(authRepositoryProvider).isDemo);
