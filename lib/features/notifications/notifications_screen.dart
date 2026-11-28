import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/notices_state.dart';
import '../../app/theme.dart';
import '../../domain/notice.dart';
import '../../widgets/noor_icon.dart';
import '../../widgets/segmented.dart';
import '../billing/billing_widgets.dart';

class NotificationsScreen extends ConsumerStatefulWidget {
  const NotificationsScreen({super.key});

  @override
  ConsumerState<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends ConsumerState<NotificationsScreen> {
  DateTime? _seenBefore;

  @override
  void initState() {
    super.initState();
    _seenBefore = ref.read(noticesSeenProvider);
    // Opening the page reads everything; new ones stay highlighted this time.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ref.read(noticesSeenProvider.notifier).markAll();
    });
  }

  @override
  Widget build(BuildContext context) {
    final palette = NoorPalette.of(context);
    return Scaffold(
      body: SafeArea(
        child: ref.watch(noticesProvider).when(
              loading: () => const AsyncStateView(),
              error: (e, _) => AsyncStateView(error: e),
              data: (notices) => RefreshIndicator(
                onRefresh: () => ref.refresh(noticesProvider.future),
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
                  children: [
                    const PageHeader(title: 'الإشعارات'),
                    const SizedBox(height: 16),
                    if (notices.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 40),
                        child: Text('لا توجد إشعارات بعد.', textAlign: TextAlign.center, style: TextStyle(color: palette.muted)),
                      ),
                    for (final n in notices)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: _NoticeTile(
                          notice: n,
                          isNew: _seenBefore == null || n.at.isAfter(_seenBefore!),
                        ),
                      ),
                  ],
                ),
              ),
            ),
      ),
    );
  }
}

class _NoticeTile extends StatelessWidget {
  const _NoticeTile({required this.notice, required this.isNew});

  final AppNotice notice;
  final bool isNew;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final palette = NoorPalette.of(context);
    final icon = switch (notice.kind) {
      NoticeKind.announcement => NoorIcons.bell,
      NoticeKind.payment => NoorIcons.wallet,
      NoticeKind.answer => NoorIcons.tutor,
    };
    return Material(
      color: scheme.surfaceContainer,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: isNew ? scheme.primary.withValues(alpha: 0.6) : palette.border),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: notice.route == null ? null : () => context.push(notice.route!),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(color: scheme.surfaceContainerHigh, borderRadius: BorderRadius.circular(12)),
                alignment: Alignment.center,
                child: NoorIcon(icon, size: 21, color: isNew ? palette.accentText : null),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(notice.title, style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700)),
                        ),
                        Text(shortDate(notice.at), style: TextStyle(fontSize: 12, color: palette.muted)),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(notice.body, style: TextStyle(fontSize: 14, height: 1.6, color: palette.muted)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
