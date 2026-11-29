import 'dart:convert';

import 'package:http/http.dart' as http;

import 'tutor_repository.dart';

/// The real smart tutor through the platform's server (guide v1.14): the
/// server checks the subscription, the daily limit and the exam lock, and
/// answers in the teacher's style. Until the server exists (no
/// config/server) it behaves like [PendingTutorRepository].
class ServerTutorRepository implements TutorRepository {
  ServerTutorRepository({required this.serverUrl, required this.idToken, http.Client? client})
      : _client = client ?? http.Client();

  /// Reads config/server.url (null when there is no server yet).
  final Future<String?> Function() serverUrl;

  /// The signed-in user's Firebase ID token.
  final Future<String?> Function() idToken;
  final http.Client _client;

  String? _url;
  bool _looked = false;

  static const offline = 'تعذّر الاتصال بالمدرس الذكي. تحقّق من الاتصال بالإنترنت وحاول مرة أخرى.';
  static const noSubscription = 'هذه المادة غير مشمولة باشتراكك. اشترك فيها لتسأل المدرس الذكي.';
  static const dailyLimit = 'انتهت أسئلة اليوم. تعود غداً، أو اشترك في الباقة المميّزة لأسئلة أكثر.';
  static const examRunning = 'المدرس الذكي مغلق حتى ينتهي الامتحان الشامل.';

  @override
  bool get isDemo => false;

  /// The server counts the questions itself; the app counts too once it
  /// knows the server is there.
  @override
  bool get canAnswer => _url != null;

  Future<String?> _server() async {
    if (_url != null || _looked) return _url;
    try {
      final u = (await serverUrl())?.trim();
      if (u != null && u.startsWith('https://')) _url = u.endsWith('/') ? u.substring(0, u.length - 1) : u;
      _looked = true;
    } catch (_) {
      // Try again next question.
    }
    return _url;
  }

  @override
  Future<String> ask({required String subjectId, required String question, String? lessonTitle}) async {
    final base = await _server();
    if (base == null) return PendingTutorRepository.message;
    final token = await idToken();
    if (token == null) return offline;
    final http.Response res;
    try {
      res = await _client
          .post(
            Uri.parse('$base/tutor/ask'),
            headers: {'authorization': 'Bearer $token', 'content-type': 'application/json'},
            body: jsonEncode({
              'subjectId': subjectId,
              'question': question,
              if (lessonTitle != null) 'lessonTitle': lessonTitle,
            }),
          )
          .timeout(const Duration(seconds: 90));
    } catch (_) {
      return offline;
    }
    return answerFor(res.statusCode, res.body);
  }

  /// The text the student sees for a server reply.
  static String answerFor(int status, String body) {
    Map<String, dynamic> data = const {};
    try {
      final d = jsonDecode(body);
      if (d is Map<String, dynamic>) data = d;
    } catch (_) {
      // Not JSON.
    }
    if (status == 200) {
      final a = data['answer'];
      return a is String && a.trim().isNotEmpty ? a.trim() : offline;
    }
    return switch (data['error']) {
      'no_subscription' => noSubscription,
      'daily_limit' => dailyLimit,
      'exam_running' => examRunning,
      'tutor_not_ready' => PendingTutorRepository.message,
      _ => offline,
    };
  }
}
