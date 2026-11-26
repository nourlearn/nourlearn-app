import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:flutter/foundation.dart';

/// App Check (guide v1.11): ready but OFF unless the build turns it on.
/// The APK is downloaded outside Google Play and Windows has no App Check,
/// so enforcing it now would lock students out. Turn on with:
///   --dart-define=APP_CHECK=on                 (Android, Play Integrity)
///   --dart-define=APP_CHECK_WEB_KEY=<site key> (web, reCAPTCHA v3)
/// The reCAPTCHA site key is public by design; still, it comes from the
/// build, not from the code.
const _android = String.fromEnvironment('APP_CHECK') == 'on';
const _webKey = String.fromEnvironment('APP_CHECK_WEB_KEY');

/// Whether this build should start App Check (pure, tested).
bool appCheckWanted({required bool web, required TargetPlatform platform, required bool androidOn, required String webKey}) {
  if (web) return webKey.isNotEmpty;
  return platform == TargetPlatform.android && androidOn;
}

Future<void> startAppCheck() async {
  if (!appCheckWanted(web: kIsWeb, platform: defaultTargetPlatform, androidOn: _android, webKey: _webKey)) return;
  try {
    await FirebaseAppCheck.instance.activate(
      providerAndroid: const AndroidPlayIntegrityProvider(),
      providerWeb: kIsWeb ? ReCaptchaV3Provider(_webKey) : null,
    );
  } catch (_) {
    // Never block the app on App Check: the console decides enforcement.
  }
}
