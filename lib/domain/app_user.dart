import 'package:flutter/foundation.dart';

/// A signed-in account (student, teacher or staff; the role comes later).
@immutable
class AppUser {
  const AppUser({required this.id, this.phone, this.email, this.displayName, this.photoUrl});

  final String id;

  /// +9639XXXXXXXX when the account was verified by SMS, otherwise null.
  final String? phone;

  /// Set for Google accounts.
  final String? email;
  final String? displayName;

  /// The Google account picture, shown on the team dashboards.
  final String? photoUrl;

  /// Signed in with Google: the mobile number is asked for in the profile step
  /// and confirmed on the first Sham Cash payment (guide v1.3).
  bool get needsPhone => phone == null;
}
