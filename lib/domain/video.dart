/// Playing a lesson video (guide v1.11). The app asks for a short-lived
/// «ticket»; only the server (with the Bunny key) can sign one, after
/// checking the subscription and that this device holds the student's slot.
class VideoTicket {
  const VideoTicket({required this.embedUrl, required this.expiresAt});

  final Uri embedUrl;
  final DateTime expiresAt;

  bool validAt(DateTime now) => now.isBefore(expiresAt);
}

/// Why there is no ticket.
enum VideoUnavailable {
  /// The teacher has not attached a Bunny video to this lesson yet.
  noVideo('لم يرفع الأستاذ فيديو هذا الدرس بعد'),

  /// The server that signs tickets is not live yet.
  serverPending('يتفعّل تشغيل الفيديوهات مع ربط Bunny والخادم'),

  /// The student has no access to this lesson.
  locked('هذا الدرس للمشتركين');

  const VideoUnavailable(this.message);
  final String message;
}

/// A ticket, or the reason there is none.
typedef VideoAnswer = ({VideoTicket? ticket, VideoUnavailable? reason});

abstract interface class VideoGate {
  Future<VideoAnswer> ticket({required String lessonId, required String? videoId, required String deviceId});
}

/// Until the server exists: say why, never pretend to play.
class PendingVideoGate implements VideoGate {
  const PendingVideoGate();

  @override
  Future<VideoAnswer> ticket({required String lessonId, required String? videoId, required String deviceId}) async {
    if (videoId == null || videoId.trim().isEmpty) return (ticket: null, reason: VideoUnavailable.noVideo);
    return (ticket: null, reason: VideoUnavailable.serverPending);
  }
}

/// Bunny Stream's embed address for a signed ticket. The token itself is
/// sha256(tokenKey + videoId + expires) and is made on the server only.
Uri bunnyEmbedUrl({
  required String libraryId,
  required String videoId,
  required String token,
  required DateTime expires,
}) {
  final unix = expires.toUtc().millisecondsSinceEpoch ~/ 1000;
  return Uri.https('iframe.mediadelivery.net', '/embed/$libraryId/$videoId', {
    'token': token,
    'expires': '$unix',
  });
}
