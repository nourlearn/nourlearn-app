import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/images/image_store.dart';

/// Question pictures (guide v1.13): memory by default, Firestore in real builds.
final imageStoreProvider = Provider<ImageStore>((ref) => InMemoryImageStore());

final imageBytesProvider = FutureProvider.family<Uint8List?, String>(
  (ref, id) => ref.watch(imageStoreProvider).load(id),
);
