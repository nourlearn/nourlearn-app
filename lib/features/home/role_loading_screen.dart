import 'package:flutter/material.dart';

import '../../app/theme.dart';
import '../../widgets/brand_mark.dart';
import '../../widgets/motion.dart';

/// A moment after sign-in while the app checks who you are (student,
/// teacher, administration), so each one lands straight in their own app.
class RoleLoadingScreen extends StatelessWidget {
  const RoleLoadingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: DecoratedBox(
        decoration: const BoxDecoration(gradient: NoorColors.splashGradient),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const PulseRing(color: Colors.white, radius: 30, child: NoorLogo(size: 84, glow: true)),
              const SizedBox(height: 22),
              Text('لحظة…', style: TextStyle(fontSize: 17, color: Colors.white.withValues(alpha: 0.9))),
            ],
          ),
        ),
      ),
    );
  }
}
