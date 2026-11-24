import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/support.dart';
import '../support/support_repository.dart';

DateTime _date(Object? v) => v is String ? (DateTime.tryParse(v) ?? DateTime(2026)) : DateTime(2026);

Map<String, dynamic> ticketToMap(SupportTicket t) => {
      'userId': t.userId,
      'studentName': t.studentName,
      'kind': t.kind.name,
      'message': t.message,
      'createdAt': t.createdAt.toIso8601String(),
      'closed': t.closed,
    };

SupportTicket ticketFromMap(String id, Map<String, dynamic> d) => SupportTicket(
      id: id,
      userId: d['userId'] as String? ?? '',
      studentName: d['studentName'] as String? ?? '',
      kind: TicketKind.values.firstWhere((k) => k.name == d['kind'], orElse: () => TicketKind.general),
      message: d['message'] as String? ?? '',
      createdAt: _date(d['createdAt']),
      reply: d['reply'] as String?,
      closed: d['closed'] as bool? ?? false,
    );

/// tickets/{id} (a student's own, answered by the administration),
/// faqs/{id} and config/support (the WhatsApp / Telegram contacts).
class FirestoreSupportRepository implements SupportRepository {
  FirestoreSupportRepository({FirebaseFirestore? db}) : _db = db ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> get _tickets => _db.collection('tickets');
  CollectionReference<Map<String, dynamic>> get _faqs => _db.collection('faqs');
  DocumentReference<Map<String, dynamic>> get _config => _db.collection('config').doc('support');

  @override
  bool get isDemo => false;

  @override
  Future<Map<String, String>> contacts() async {
    final d = (await _config.get()).data();
    final raw = d?['contacts'] is Map ? Map<String, dynamic>.from(d!['contacts'] as Map) : const <String, dynamic>{};
    return {for (final e in raw.entries) if ('${e.value}'.trim().isNotEmpty) e.key: '${e.value}'.trim()};
  }

  @override
  Future<void> updateContacts(Map<String, String> contacts) =>
      _config.set({'contacts': contacts}, SetOptions(merge: true));

  @override
  Future<List<SupportTicket>> tickets({String? userId}) async {
    final q = userId == null ? _tickets : _tickets.where('userId', isEqualTo: userId);
    final snap = await q.get();
    return [for (final d in snap.docs) ticketFromMap(d.id, d.data())]..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  @override
  Future<SupportTicket> open({
    required String userId,
    required String studentName,
    required TicketKind kind,
    required String message,
  }) async {
    final ref = _tickets.doc();
    final t = SupportTicket(
      id: ref.id,
      userId: userId,
      studentName: studentName,
      kind: kind,
      message: message,
      createdAt: DateTime.now(),
    );
    await ref.set(ticketToMap(t));
    return t;
  }

  @override
  Future<void> reply(String ticketId, String text) => _tickets.doc(ticketId).update({
        'reply': text,
        'closed': true,
        'repliedAt': DateTime.now().toIso8601String(),
      });

  @override
  Future<List<FaqEntry>> faqs() async {
    final snap = await _faqs.get();
    final docs = [...snap.docs]
      ..sort((a, b) => '${b.data()['createdAt'] ?? ''}'.compareTo('${a.data()['createdAt'] ?? ''}'));
    return [
      for (final d in docs)
        FaqEntry(
          question: d.data()['question'] as String? ?? '',
          answer: d.data()['answer'] as String? ?? '',
          subjectTitle: d.data()['subjectTitle'] as String?,
        ),
    ];
  }

  @override
  Future<void> publishFaq(FaqEntry entry) => _faqs.add({
        'question': entry.question,
        'answer': entry.answer,
        if (entry.subjectTitle != null) 'subjectTitle': entry.subjectTitle,
        'createdAt': DateTime.now().toIso8601String(),
      });
}
