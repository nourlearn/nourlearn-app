import '../../domain/support.dart';

abstract interface class SupportRepository {
  bool get isDemo;

  /// WhatsApp / Telegram contacts shown on the support page.
  Future<Map<String, String>> contacts();

  /// Set by the administration (label → number or handle).
  Future<void> updateContacts(Map<String, String> contacts);

  Future<List<SupportTicket>> tickets({String? userId});
  Future<SupportTicket> open({required String userId, required String studentName, required TicketKind kind, required String message});
  Future<void> reply(String ticketId, String text);
  Future<List<FaqEntry>> faqs();
  Future<void> publishFaq(FaqEntry entry);
}
