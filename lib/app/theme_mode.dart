import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'exams_state.dart';

/// White is the default look (guide v1.6); the student can switch to night.
class ThemeModeController extends Notifier<ThemeMode> {
  @override
  ThemeMode build() {
    loadStudentApp(ref, (app) {
      if (ref.mounted && app['theme'] == 'dark') state = ThemeMode.dark;
    });
    return ThemeMode.light;
  }

  void set(ThemeMode mode) {
    state = mode;
    saveStudentApp(ref, 'theme', mode == ThemeMode.light ? 'light' : 'dark');
  }

  /// Switches to the opposite of what is currently on screen.
  void toggle(Brightness current) => set(current == Brightness.dark ? ThemeMode.light : ThemeMode.dark);
}

final themeModeProvider =
    NotifierProvider<ThemeModeController, ThemeMode>(ThemeModeController.new);
