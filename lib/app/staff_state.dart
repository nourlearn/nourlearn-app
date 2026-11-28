import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'exams_state.dart';
import 'session.dart';

/// The name a team member shows on their dashboard (guide v1.13): the Google
/// account name until they set their own from the ☰ menu. Saved with the
/// account, so it follows them to every device.
class StaffNameController extends Notifier<String?> {
  @override
  String? build() {
    loadStudentApp(ref, (app) {
      final saved = app['staffName'];
      if (ref.mounted && saved is String && saved.trim().isNotEmpty) state = saved.trim();
    });
    return null;
  }

  void set(String name) {
    final clean = name.trim();
    if (clean.isEmpty) return;
    state = clean;
    saveStudentApp(ref, 'staffName', clean);
  }
}

final staffNameProvider = NotifierProvider<StaffNameController, String?>(StaffNameController.new);

/// What the dashboards call the signed-in team member.
final staffDisplayNameProvider = Provider<String>((ref) {
  final own = ref.watch(staffNameProvider);
  if (own != null) return own;
  final s = ref.watch(sessionProvider);
  return (s.user?.displayName ?? s.profile?.fullName ?? '').trim();
});

/// The first word of the name, for greetings.
String firstNameOf(String name) {
  final parts = name.trim().split(RegExp(r'\s+'));
  if (parts.isEmpty) return '';
  // «نور الدين», «عبد الله»: keep compound first names whole.
  if (parts.length > 1 && (parts[1] == 'الدين' || parts.first == 'عبد' || parts.first == 'أبو')) {
    return '${parts[0]} ${parts[1]}';
  }
  return parts.first;
}
