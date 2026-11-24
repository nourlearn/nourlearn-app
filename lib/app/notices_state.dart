import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/billing.dart';
import '../domain/notice.dart';
import '../domain/studio.dart';
import 'billing_state.dart';
import 'exams_state.dart';
import 'session.dart';
import 'studio_state.dart';

/// The student's feed: announcements meant for them, their payment requests
/// and the teachers' answers. With Firebase these also arrive as push (FCM).
final noticesProvider = FutureProvider<List<AppNotice>>((ref) async {
  final session = ref.watch(sessionProvider);
  final userId = session.user?.id;
  if (userId == null) return const [];
  final announcements = await ref.watch(announcementsProvider.future);
  final billing = await ref.watch(billingProvider.future);
  final answers = await ref.watch(myForwardedProvider(userId).future);
  final now = DateTime.now();

  bool reaches(Announcement a) => switch (a.audience) {
        Audience.all => true,
        Audience.governorate => a.target == session.profile?.governorate,
        Audience.subject => a.target != null && billing.covers(a.target!, now),
      };

  final list = <AppNotice>[
    for (final a in announcements.where(reaches))
      AppNotice(id: a.id, kind: NoticeKind.announcement, title: a.title, body: '${a.body}\n— ${a.authorName}', at: a.createdAt),
    for (final p in billing.payments)
      AppNotice(
        id: 'pay-${p.id}-${p.status.name}',
        kind: NoticeKind.payment,
        title: switch (p.status) {
          PaymentStatus.pending => 'وصل طلب اشتراكك',
          PaymentStatus.approved => 'تفعّل اشتراكك 🎉',
          PaymentStatus.rejected => 'ما قدرنا نفعّل طلبك',
        },
        body: p.status == PaymentStatus.rejected && p.rejectReason != null
            ? '${p.choice.label}\nالسبب: ${p.rejectReason}'
            : p.choice.label,
        at: p.createdAt,
        route: '/subscription',
      ),
    for (final q in answers.where((q) => q.answered))
      AppNotice(
        id: 'ans-${q.id}',
        kind: NoticeKind.answer,
        title: 'جاوبك الأستاذ',
        body: '«${q.text}»\n${q.answer}',
        at: q.answeredAt ?? q.askedAt,
      ),
  ]..sort((a, b) => b.at.compareTo(a.at));
  return list;
});

/// When the student last opened the notifications.
class NoticesSeen extends Notifier<DateTime?> {
  @override
  DateTime? build() {
    final uid = ref.watch(sessionProvider.select((s) => s.user?.id));
    final records = ref.watch(studentRecordsProvider);
    if (uid != null && records != null) {
      records.noticesSeenAt(uid).then((at) {
        if (ref.mounted && at != null && (state == null || at.isAfter(state!))) state = at;
      }, onError: (Object _) {});
    }
    return null;
  }

  void markAll() {
    final now = DateTime.now();
    state = now;
    final uid = ref.read(sessionProvider).user?.id;
    if (uid != null) ref.read(studentRecordsProvider)?.markNoticesSeen(uid, now).catchError((Object _) {});
  }
}

final noticesSeenProvider = NotifierProvider<NoticesSeen, DateTime?>(NoticesSeen.new);

final unreadNoticesProvider = Provider<int>((ref) {
  final seen = ref.watch(noticesSeenProvider);
  final notices = ref.watch(noticesProvider).value ?? const <AppNotice>[];
  return notices.where((n) => seen == null || n.at.isAfter(seen)).length;
});
