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
        message: 'غيّرت موبايلي وبدي انقل حسابي عليه.',
        createdAt: DateTime.now().subtract(const Duration(hours: 4)),
      ),
    );
  }

  final Duration delay;
  final List<SupportTicket> _tickets = [];
  int _seq = 0;

  final List<FaqEntry> _faqs = [
    const FaqEntry(question: 'كيف بشترك؟', answer: 'من «حسابي» ← «اشتراكي» ← «اشتراك جديد». بتحوّل بشام كاش أو سيريتل كاش وبتكتب رقم العملية، وبيتفعّل اشتراكك خلال ساعات.'),
    const FaqEntry(question: 'أنا طالب بالمعهد، كيف بفعّل حسابي؟', answer: 'اطلب كود التفعيل من إدارة المعهد، وفوت من «حسابي» ← «اشتراكي» ← «كود المعهد».'),
    const FaqEntry(question: 'على كم جهاز بقدر افتح حسابي؟', answer: 'موبايل وكمبيوتر (الويب بينحسب كمبيوتر). إذا بدك تنقل لجهاز جديد ابعت طلب «نقل الجهاز» من الدعم.'),
    const FaqEntry(question: 'شو بيصير لما يخلص اشتراكي؟', answer: 'الفيديوهات المنزّلة بتتسكّر، بس ملاحظاتك ونتائجك بتضل محفوظة لما تجدّد.'),
    const FaqEntry(question: 'ليش المدرس الذكي مسكّر؟', answer: 'بيتسكّر وقت الامتحان الشامل والتجريبي، أو إذا خلصت أسئلتك لليوم. بيرجع بعد الامتحان أو تاني يوم.'),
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
