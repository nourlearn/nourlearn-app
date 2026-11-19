import '../../domain/content.dart';

/// Read side of the course content (Firestore later; the catalog is cached
/// on the device so it opens in under two seconds, guide phase 1).
abstract interface class ContentRepository {
  bool get isDemo;
  Future<List<Track>> tracks();
  Future<List<Subject>> subjects(String trackId);
  Future<Subject?> subject(String subjectId);
}
