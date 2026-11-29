import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:nourlearn/data/tutor/server_tutor_repository.dart';
import 'package:nourlearn/data/tutor/tutor_repository.dart';

void main() {
  test('no server yet: the student is told the tutor is coming (guide v1.14)', () async {
    final repo = ServerTutorRepository(serverUrl: () async => null, idToken: () async => 't');
    expect(await repo.ask(subjectId: 'intensive-math', question: 'سؤال'), PendingTutorRepository.message);
    expect(repo.canAnswer, isFalse);
  });

  test('the server answers with the signed-in token', () async {
    late http.Request sent;
    final client = MockClient((req) async {
      sent = req;
      return http.Response(jsonEncode({'answer': 'نحلّل البسط', 'left': 14, 'limit': 15}), 200,
          headers: {'content-type': 'application/json; charset=utf-8'});
    });
    final repo = ServerTutorRepository(serverUrl: () async => 'https://1-2-3-4.sslip.io/', idToken: () async => 'TOKEN', client: client);
    expect(await repo.ask(subjectId: 'intensive-math', question: 'كيف؟', lessonTitle: 'النهايات'), 'نحلّل البسط');
    expect(repo.canAnswer, isTrue);
    expect(sent.url.toString(), 'https://1-2-3-4.sslip.io/tutor/ask');
    expect(sent.headers['authorization'], 'Bearer TOKEN');
    expect(jsonDecode(sent.body), {'subjectId': 'intensive-math', 'question': 'كيف؟', 'lessonTitle': 'النهايات'});
  });

  test('server refusals become clear messages', () {
    expect(ServerTutorRepository.answerFor(402, '{"error":"no_subscription"}'), ServerTutorRepository.noSubscription);
    expect(ServerTutorRepository.answerFor(429, '{"error":"daily_limit"}'), ServerTutorRepository.dailyLimit);
    expect(ServerTutorRepository.answerFor(423, '{"error":"exam_running"}'), ServerTutorRepository.examRunning);
    expect(ServerTutorRepository.answerFor(503, '{"error":"tutor_not_ready"}'), PendingTutorRepository.message);
    expect(ServerTutorRepository.answerFor(500, 'oops'), ServerTutorRepository.offline);
  });

  test('a network failure does not crash the chat', () async {
    final client = MockClient((req) async => throw Exception('no network'));
    final repo = ServerTutorRepository(serverUrl: () async => 'https://x.sslip.io', idToken: () async => 'T', client: client);
    expect(await repo.ask(subjectId: 'intensive-math', question: 'س'), ServerTutorRepository.offline);
  });
}
