import '../../domain/app_user.dart';
import '../../domain/student_profile.dart';

/// Sign-in by phone. Every provider (Firebase, a local SMS gateway, Google
/// sign-in as the fallback) sits behind this interface (guide, rule 5).
abstract interface class AuthRepository {
  /// True for the demo implementation; the code screen then shows the demo code.
  bool get isDemo;

  /// Sends a code by SMS and returns an id to verify it with.
  Future<String> sendCode(String phoneE164);

  /// Checks the code. Throws [AuthException] with an Arabic message on failure.
  Future<AppUser> verifyCode({required String verificationId, required String code});

  Future<void> signOut();
}

/// Where the student profile is kept (Firestore later).
abstract interface class ProfileRepository {
  Future<StudentProfile?> load(String userId);
  Future<void> save(String userId, StudentProfile profile);
}

/// A failure the student should read, already in Arabic.
class AuthException implements Exception {
  const AuthException(this.message);

  final String message;

  @override
  String toString() => message;
}
