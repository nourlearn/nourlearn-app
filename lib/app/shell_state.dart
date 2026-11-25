import 'package:flutter_riverpod/flutter_riverpod.dart';

/// True while the full math keyboard is open in the tutor, so the bottom bar
/// steps aside and the student has the whole screen to write.
class MathKeyboardOpen extends Notifier<bool> {
  @override
  bool build() => false;

  void set(bool open) => state = open;
}

final mathKeyboardOpenProvider = NotifierProvider<MathKeyboardOpen, bool>(MathKeyboardOpen.new);
