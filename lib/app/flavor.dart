/// Build flavors from the project guide (section 16).
///
/// Chosen at build time with `--dart-define=FLAVOR=<name>`:
/// - `play`: Google Play build, no payment screens (consumption only).
/// - `apk`: Android build from the website, with the Sham Cash payment flow.
/// - `windows`: desktop build.
/// - `web`: browser build.
enum AppFlavor {
  play('غوغل بلاي'),
  apk('أندرويد'),
  windows('ويندوز'),
  web('ويب');

  const AppFlavor(this.label);

  /// Arabic name shown in the app (e.g. on the version line).
  final String label;

  static AppFlavor get current {
    const name = String.fromEnvironment('FLAVOR', defaultValue: 'apk');
    return AppFlavor.values.firstWhere(
      (f) => f.name == name,
      orElse: () => AppFlavor.apk,
    );
  }

  /// Payment screens are hidden on the Google Play build.
  bool get showsPayments => this != AppFlavor.play;
}
