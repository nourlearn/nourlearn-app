import '../../domain/app_user.dart';
import '../../domain/student_profile.dart';

/// Sign-in. Google is the main way (guide v1.3); the phone + SMS code stays as
/// a second way. Every provider sits behind this interface (guide, rule 5).
abstract interface class AuthRepository {
  /// True for the demo implementation; screens then explain there is no real sign-in.
  bool get isDemo;

  /// Opens the Google account picker. Throws [AuthException] if it fails;
  /// returns null if the student closed the picker.
  Future<AppUser?> signInWithGoogle();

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

/// A student as the administration sees them in the students list.
class StudentRow {
  const StudentRow({required this.id, required this.profile, this.joinedAt});

  /// The account id (users/{id}).
  final String id;
  final StudentProfile profile;

  /// When the details were first saved; null for very old accounts.
  final DateTime? joinedAt;
}

/// All students, for the admin dashboard (guide v1.10).
abstract interface class StudentsDirectory {
  Future<List<StudentRow>> all();
}
