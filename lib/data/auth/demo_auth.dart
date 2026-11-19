import '../../domain/app_user.dart';
import '../../domain/student_profile.dart';
import 'auth_repository.dart';

/// Stand-in until the Firebase projects exist: Google sign-in returns a demo
/// account, no SMS is sent and the code is always [code]. Profiles live in
/// memory for the session.
class DemoAuthRepository implements AuthRepository {
  DemoAuthRepository({this.delay = const Duration(milliseconds: 700)});

  static const code = '123456';

  /// Simulated network time, so loading states can be seen.
  final Duration delay;

  @override
  bool get isDemo => true;

  @override
  Future<AppUser?> signInWithGoogle() async {
    await Future<void>.delayed(delay);
    return const AppUser(id: 'demo-google', email: 'student@gmail.com', displayName: 'طالب تجريبي');
  }

  @override
  Future<String> sendCode(String phoneE164) async {
    await Future<void>.delayed(delay);
    return 'demo:$phoneE164';
  }

  @override
  Future<AppUser> verifyCode({required String verificationId, required String code}) async {
    await Future<void>.delayed(delay);
    if (code != DemoAuthRepository.code) {
      throw const AuthException('الرمز غلط، تأكّد منه وجرّب مرة تانية');
    }
    final phone = verificationId.replaceFirst('demo:', '');
    return AppUser(id: 'demo-$phone', phone: phone);
  }

  @override
  Future<void> signOut() async {}
}

class InMemoryProfileRepository implements ProfileRepository {
  final _profiles = <String, StudentProfile>{};

  @override
  Future<StudentProfile?> load(String userId) async => _profiles[userId];

  @override
  Future<void> save(String userId, StudentProfile profile) async {
    _profiles[userId] = profile;
  }
}
