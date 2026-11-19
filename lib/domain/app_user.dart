import 'package:flutter/foundation.dart';

/// A signed-in account (student, teacher or staff; the role comes later).
@immutable
class AppUser {
  const AppUser({required this.id, required this.phone});

  final String id;

  /// +9639XXXXXXXX
  final String phone;
}
