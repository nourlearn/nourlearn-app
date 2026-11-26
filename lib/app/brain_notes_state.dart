import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/studio/brain_notes.dart';

/// «شروحاتي» (guide v1.11): memory by default, Firestore in real builds.
final brainNotesRepositoryProvider = Provider<BrainNotesRepository>((ref) => InMemoryBrainNotes());

final brainNotesProvider = FutureProvider.family<List<BrainNote>, String>(
  (ref, subjectKey) => ref.watch(brainNotesRepositoryProvider).list(subjectKey),
);
