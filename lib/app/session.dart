import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/auth/auth_repository.dart';
import '../data/auth/demo_auth.dart';
import '../domain/app_user.dart';
import '../domain/student_profile.dart';

/// Demo by default (tests, demo builds); main.dart swaps in Firebase.
final authRepositoryProvider = Provider<AuthRepository>((ref) => DemoAuthRepository());
final profileRepositoryProvider = Provider<ProfileRepository>((ref) => InMemoryProfileRepository());

@immutable
class Session {
  const Session({this.user, this.profile});

  final AppUser? user;
  final StudentProfile? profile;

  bool get signedIn => user != null;

  /// Signed in, but the first-time details are still missing.
  bool get needsProfile => user != null && profile == null;
}

class SessionController extends Notifier<Session> {
  @override
  Session build() => const Session();

  AuthRepository get _auth => ref.read(authRepositoryProvider);
  ProfileRepository get _profiles => ref.read(profileRepositoryProvider);

  /// Returns false when the student closed the account picker.
  Future<bool> signInWithGoogle() async {
    final user = await _auth.signInWithGoogle();
    if (user == null) return false;
    final profile = await _profiles.load(user.id);
    state = Session(user: user, profile: profile);
    return true;
  }

  /// Puts back the account kept from the last visit (real builds).
  Future<void> restore(AppUser user) async {
    StudentProfile? profile;
    try {
      profile = await _profiles.load(user.id);
    } catch (_) {
      profile = null;
    }
    state = Session(user: user, profile: profile);
  }

  Future<String> sendCode(String phoneE164) => _auth.sendCode(phoneE164);

  Future<void> verifyCode({required String verificationId, required String code}) async {
    final user = await _auth.verifyCode(verificationId: verificationId, code: code);
    final profile = await _profiles.load(user.id);
    state = Session(user: user, profile: profile);
  }

  Future<void> saveProfile(StudentProfile profile) async {
    final user = state.user;
    if (user == null) return;
    await _profiles.save(user.id, profile);
    state = Session(user: user, profile: profile);
  }

  Future<void> signOut() async {
    await _auth.signOut();
    state = const Session();
  }
}

final sessionProvider = NotifierProvider<SessionController, Session>(SessionController.new);
