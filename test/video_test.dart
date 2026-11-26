import 'package:flutter_test/flutter_test.dart';
import 'package:nourlearn/domain/video.dart';

void main() {
  group('lesson videos (guide v1.11)', () {
    test('the Bunny embed address carries the token and the unix expiry', () {
      final url = bunnyEmbedUrl(
        libraryId: '12345',
        videoId: 'abc-def',
        token: 'f00d',
        expires: DateTime.utc(2026, 12, 1),
      );
      expect(url.host, 'iframe.mediadelivery.net');
      expect(url.path, '/embed/12345/abc-def');
      expect(url.queryParameters['token'], 'f00d');
      expect(url.queryParameters['expires'], '${DateTime.utc(2026, 12, 1).millisecondsSinceEpoch ~/ 1000}');
    });

    test('until the server is live the app says why there is no video', () async {
      const gate = PendingVideoGate();
      final none = await gate.ticket(lessonId: 'l1', videoId: null, deviceId: 'd');
      expect(none.ticket, isNull);
      expect(none.reason, VideoUnavailable.noVideo);
      final pending = await gate.ticket(lessonId: 'l1', videoId: 'v1', deviceId: 'd');
      expect(pending.reason, VideoUnavailable.serverPending);
    });

    test('a ticket is valid until it expires', () {
      final t = VideoTicket(embedUrl: Uri.parse('https://x'), expiresAt: DateTime(2026, 1, 1, 12));
      expect(t.validAt(DateTime(2026, 1, 1, 11)), isTrue);
      expect(t.validAt(DateTime(2026, 1, 1, 13)), isFalse);
    });
  });
}
