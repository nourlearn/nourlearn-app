import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';

/// Pictures for questions (guide v1.13). Until paid Storage exists they live
/// in Firestore as bytes, one document each, so a bank stays small and a
/// picture is read only when it is shown.
abstract interface class ImageStore {
  /// The largest picture accepted (Firestore documents stop at 1 MB).
  static const maxBytes = 600 * 1024;

  /// Saves the picture and returns its id.
  Future<String> save(Uint8List bytes, {required String mime, required String uid});
  Future<Uint8List?> load(String id);
}

/// Arabic error, or null when the picture can be saved (pure, tested).
String? imageProblem(int bytes, String mime) {
  if (!const {'image/png', 'image/jpeg', 'image/webp'}.contains(mime)) return 'الصورة لازم تكون PNG أو JPG أو WEBP';
  if (bytes > ImageStore.maxBytes) {
    return 'الصورة كبيرة (${(bytes / 1024).round()} كيلوبايت). صغّرها لأقل من ${ImageStore.maxBytes ~/ 1024} كيلوبايت.';
  }
  return null;
}

String mimeOf(String fileName) {
  final n = fileName.toLowerCase();
  if (n.endsWith('.png')) return 'image/png';
  if (n.endsWith('.jpg') || n.endsWith('.jpeg')) return 'image/jpeg';
  if (n.endsWith('.webp')) return 'image/webp';
  return 'application/octet-stream';
}

class InMemoryImageStore implements ImageStore {
  final _images = <String, Uint8List>{};
  var _next = 0;

  @override
  Future<String> save(Uint8List bytes, {required String mime, required String uid}) async {
    final id = 'img${_next++}';
    _images[id] = bytes;
    return id;
  }

  @override
  Future<Uint8List?> load(String id) async => _images[id];
}

/// images/{id} = {data: bytes, mime, uid, createdAt}; firestore.rules check
/// who writes and the size.
class FirestoreImageStore implements ImageStore {
  FirestoreImageStore({FirebaseFirestore? db}) : _db = db ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  @override
  Future<String> save(Uint8List bytes, {required String mime, required String uid}) async {
    final ref = _db.collection('images').doc();
    await ref.set({
      'data': Blob(bytes),
      'mime': mime,
      'uid': uid,
      'createdAt': FieldValue.serverTimestamp(),
    });
    return ref.id;
  }

  @override
  Future<Uint8List?> load(String id) async {
    final d = (await _db.collection('images').doc(id).get()).data();
    final data = d?['data'];
    return data is Blob ? data.bytes : null;
  }
}
