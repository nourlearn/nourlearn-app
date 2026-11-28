import '../../domain/support.dart';
import 'support_repository.dart';

class DemoSupportRepository implements SupportRepository {
  DemoSupportRepository({this.delay = const Duration(milliseconds: 250)}) {
    _tickets.add(
      SupportTicket(
        id: 't-seed-1',
        userId: 'student-omar',
        studentName: 'عمر الحلبي',
        kind: TicketKind.device,
        message: 'غيّرت هاتفي وأريد نقل حسابي إليه.',
        createdAt: DateTime.now().subtract(const Duration(hours: 4)),
      ),
    );
  }

  final Duration delay;
  final List<SupportTicket> _tickets = [];
  int _seq = 0;

  final List<FaqEntry> _faqs = [
    const FaqEntry(question: 'كيف أشترك؟', answer: 'من «حسابي» ← «اشتراكي» ← «اشتراك جديد». تحوّل بشام كاش أو سيريتل كاش وتكتب رقم العملية، ويُفعَّل اشتراكك خلال ساعات.'),
    const FaqEntry(question: 'أنا طالب في المعهد، كيف أفعّل حسابي؟', answer: 'اطلب كود التفعيل من إدارة المعهد، وأدخله من «حسابي» ← «اشتراكي» ← «كود المعهد».'),
    const FaqEntry(question: 'على كم جهاز أستطيع فتح حسابي؟', answer: 'هاتف وحاسوب (الويب يُحسب حاسوباً). إذا أردت النقل إلى جهاز جديد أرسل طلب «نقل الجهاز» من الدعم.'),
    const FaqEntry(question: 'ماذا يحدث عندما ينتهي اشتراكي؟', answer: 'تُقفل الفيديوهات المنزّلة، لكن ملاحظاتك ونتائجك تبقى محفوظة حتى تجدّد.'),
    const FaqEntry(question: 'لماذا المدرس الذكي مغلق؟', answer: 'يُغلق أثناء الامتحان الشامل والتجريبي، أو إذا انتهت أسئلتك لليوم. يعود بعد الامتحان أو في اليوم التالي.'),
  ];

  Future<void> _wait() => Future<void>.delayed(delay);

  @override
  bool get isDemo => true;

  Map<String, String> _contacts = const {'واتساب (تجريبي)': '+963 900 000 000', 'تلغرام (تجريبي)': '@noor_platform'};

  @override
  Future<Map<String, String>> contacts() async {
    await _wait();
    return _contacts;
  }

  @override
  Future<void> updateContacts(Map<String, String> contacts) async {
    await _wait();
    _contacts = Map.unmodifiable(contacts);
  }

  @override
  Future<List<SupportTicket>> tickets({String? userId}) async {
    await _wait();
    return _tickets.where((t) => userId == null || t.userId == userId).toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  @override
  Future<SupportTicket> open({
    required String userId,
    required String studentName,
    required TicketKind kind,
    required String message,
  }) async {
    await _wait();
    final t = SupportTicket(
      id: 't-${DateTime.now().microsecondsSinceEpoch}-${_seq++}',
      userId: userId,
      studentName: studentName,
      kind: kind,
      message: message,
      createdAt: DateTime.now(),
    );
    _tickets.add(t);
    return t;
  }

  @override
  Future<void> reply(String ticketId, String text) async {
    await _wait();
    final i = _tickets.indexWhere((t) => t.id == ticketId);
    if (i >= 0) _tickets[i] = _tickets[i].answered(text);
  }

  @override
  Future<List<FaqEntry>> faqs() async {
    await _wait();
    return List.unmodifiable(_faqs);
  }

  @override
  Future<void> publishFaq(FaqEntry entry) async {
    await _wait();
    _faqs.insert(0, entry);
  }
}
