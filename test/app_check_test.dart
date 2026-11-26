import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nourlearn/app/app_check.dart';

void main() {
  test('App Check stays off unless the build turns it on (guide v1.11)', () {
    bool want({bool web = false, TargetPlatform p = TargetPlatform.android, bool on = false, String key = ''}) =>
        appCheckWanted(web: web, platform: p, androidOn: on, webKey: key);
    expect(want(), isFalse);
    expect(want(on: true), isTrue);
    expect(want(p: TargetPlatform.windows, on: true), isFalse);
    expect(want(web: true), isFalse);
    expect(want(web: true, key: 'site-key'), isTrue);
  });
}
