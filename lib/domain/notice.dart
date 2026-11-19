import 'package:flutter/foundation.dart';

enum NoticeKind { announcement, payment, answer }

/// One line in the student's notifications.
@immutable
class AppNotice {
  const AppNotice({
    required this.id,
    required this.kind,
    required this.title,
    required this.body,
    required this.at,
    this.route,
  });

  final String id;
  final NoticeKind kind;
  final String title;
  final String body;
  final DateTime at;

  /// Where tapping it goes.
  final String? route;
}
