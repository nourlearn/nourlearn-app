import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../../domain/app_user.dart';
import '../../domain/student_profile.dart';
import '../../firebase_options.dart';
import '../auth/auth_repository.dart';

AppUser? _toAppUser(User? u) =>
    u == null ? null : AppUser(id: u.uid, email: u.email, phone: u.phoneNumber, displayName: u.displayName, photoUrl: u.photoURL);

/// Google sign-in with Firebase Auth: a popup on the web, the system account
/// picker on Android. The phone + SMS way needs the paid plan, so it is off.
class FirebaseAuthRepository implements AuthRepository {
  FirebaseAuthRepository({FirebaseAuth? auth}) : _auth = auth ?? FirebaseAuth.instance;

  final FirebaseAuth _auth;
  bool _googleReady = false;

  @override
  bool get isDemo => false;

  /// The account kept from the last visit, if any.
  AppUser? get currentUser => _toAppUser(_auth.currentUser);

  static bool get supportsGoogle => kIsWeb || defaultTargetPlatform == TargetPlatform.android;

  @override
  Future<AppUser?> signInWithGoogle() async {
    try {
      if (kIsWeb) {
        final cred = await _auth.signInWithPopup(GoogleAuthProvider());
        return _toAppUser(cred.user);
      }
      if (!supportsGoogle) {
        throw const AuthException('على الحاسوب، افتح المنصة من المتصفح وادخل بحساب Google من هناك.');
      }
      final google = GoogleSignIn.instance;
      if (!_googleReady) {
        await google.initialize(serverClientId: DefaultFirebaseOptions.googleServerClientId);
        _googleReady = true;
      }
      final account = await google.authenticate();
      final idToken = account.authentication.idToken;
      if (idToken == null) throw const AuthException('تعذّر إكمال الدخول بـGoogle، حاول مرة أخرى');
      final cred = await _auth.signInWithCredential(GoogleAuthProvider.credential(idToken: idToken));
      return _toAppUser(cred.user);
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) return null;
      throw AuthException('تعذّر الدخول بـGoogle. تأكّد من الاتصال بالإنترنت وحاول مرة أخرى (${e.code.name})');
    } on FirebaseAuthException catch (e) {
      if (e.code == 'popup-closed-by-user' || e.code == 'cancelled-popup-request') return null;
      if (e.code == 'network-request-failed') throw const AuthException('لا يوجد اتصال بالإنترنت');
      throw AuthException('تعذّر الدخول (${e.code})');
    }
  }

  @override
  Future<String> sendCode(String phoneE164) async =>
      throw const AuthException('يتفعّل الدخول برقم الهاتف قريباً. ادخل الآن بحساب Google.');

  @override
  Future<AppUser> verifyCode({required String verificationId, required String code}) async =>
      throw const AuthException('يتفعّل الدخول برقم الهاتف قريباً.');

  @override
  Future<void> signOut() async {
    await _auth.signOut();
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android && _googleReady) {
      try {
        await GoogleSignIn.instance.signOut();
      } catch (_) {
        // Already signed out of Google; nothing to do.
      }
    }
  }
}

/// users/{uid}: the details a student fills in once. Only the owner (and the
/// administration) can read them; see firestore.rules.
class FirestoreProfileRepository implements ProfileRepository {
  FirestoreProfileRepository({FirebaseFirestore? db}) : _db = db ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  DocumentReference<Map<String, dynamic>> _doc(String uid) => _db.collection('users').doc(uid);

  @override
  Future<StudentProfile?> load(String userId) async {
    final snap = await _doc(userId).get();
    final d = snap.data();
    if (d == null || d['fullName'] == null) return null;
    return StudentProfile(
      fullName: d['fullName'] as String,
      phone: (d['phone'] as String?) ?? '',
      governorate: (d['governorate'] as String?) ?? '',
      parentPhone: (d['parentPhone'] as String?) ?? '',
      targetSpecialization: (d['targetSpecialization'] as String?) ?? '',
    );
  }

  @override
  Future<void> save(String userId, StudentProfile p) async {
    // createdAt once, on the first save: the admin dashboard counts new
    // students by it (guide v1.10).
    var first = false;
    try {
      first = (await _doc(userId).get()).data()?['createdAt'] == null;
    } catch (_) {
      first = false;
    }
    await _doc(userId).set({
      'fullName': p.fullName,
      'phone': p.phone,
      'governorate': p.governorate,
      'parentPhone': p.parentPhone,
      'targetSpecialization': p.targetSpecialization,
      'updatedAt': FieldValue.serverTimestamp(),
      if (first) 'createdAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }
}

/// Every student who finished the details step, for the admin dashboard
/// (guide v1.10). Only the administration and the institute director may
/// list users (firestore.rules). One read per student, so the dashboard
/// loads it once and refreshes on demand.
class FirestoreStudentsDirectory implements StudentsDirectory {
  FirestoreStudentsDirectory({FirebaseFirestore? db}) : _db = db ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  @override
  Future<List<StudentRow>> all() async {
    final snap = await _db.collection('users').limit(5000).get();
    DateTime? time(Object? v) => v is Timestamp ? v.toDate() : (v is String ? DateTime.tryParse(v) : null);
    return [
      for (final doc in snap.docs)
        if (doc.data()['fullName'] is String)
          StudentRow(
            id: doc.id,
            profile: StudentProfile(
              fullName: doc.data()['fullName'] as String,
              phone: (doc.data()['phone'] as String?) ?? '',
              governorate: (doc.data()['governorate'] as String?) ?? '',
              parentPhone: (doc.data()['parentPhone'] as String?) ?? '',
              targetSpecialization: (doc.data()['targetSpecialization'] as String?) ?? '',
            ),
            joinedAt: time(doc.data()['createdAt']) ?? time(doc.data()['updatedAt']),
          ),
    ];
  }
}
