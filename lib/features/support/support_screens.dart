import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/session.dart';
import '../../app/support_state.dart';
import '../../app/theme.dart';
import '../../domain/support.dart';
import '../../widgets/action_card.dart';
import '../../widgets/noor_fields.dart';
import '../../widgets/noor_icon.dart';
import '../../widgets/segmented.dart';
import '../billing/billing_widgets.dart';

/// Support: contacts, a new ticket, and my tickets with the replies.
class SupportScreen extends ConsumerStatefulWidget {
  const SupportScreen({super.key, this.kind});

  /// Preselected (e.g. «نقل الجهاز» from the settings).
  final TicketKind? kind;

  static const sendLabel = 'إرسال إلى الدعم';

  @override
  ConsumerState<SupportScreen> createState() => _SupportScreenState();
}

class _SupportScreenState extends ConsumerState<SupportScreen> {
  late TicketKind _kind = widget.kind ?? TicketKind.general;
  final _message = TextEditingController();
  String? _error;
  bool _sending = false;

  @override
  void dispose() {
    _message.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (_message.text.trim().length < 5) {
      setState(() => _error = 'اكتب المشكلة ببضع كلمات');
      return;
    }
    setState(() {
      _error = null;
      _sending = true;
    });
    final session = ref.read(sessionProvider);
    await ref.read(supportRepositoryProvider).open(
          userId: session.user?.id ?? '',
          studentName: session.profile?.fullName ?? '',
          kind: _kind,
          message: _message.text.trim(),
        );
    _message.clear();
    ref.invalidate(myTicketsProvider);
    ref.invalidate(allTicketsProvider);
    if (!mounted) return;
    setState(() => _sending = false);
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('وصل طلبك إلى الإدارة، وسيصلك الرد هنا')));
  }

  @override
  Widget build(BuildContext context) {
    final palette = NoorPalette.of(context);
    final contacts = ref.watch(supportContactsProvider).value ?? const <String, String>{};
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
          children: [
            const PageHeader(title: 'الدعم', subtitle: 'نرد عادةً في اليوم نفسه.'),
            const SizedBox(height: 16),
            ActionCard(
              icon: NoorIcons.help,
              title: 'الأسئلة الشائعة',
              subtitle: 'ربما تجد إجابتك هنا',
              onTap: () => context.push('/faq'),
            ),
            const SizedBox(height: 10),
            if (contacts.isNotEmpty)
              Panel(
                child: Column(
                  children: [for (final e in contacts.entries) CopyRow(label: e.key, value: e.value)],
                ),
              ),
            const SectionLabel('طلب جديد'),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final k in TicketKind.values)
                  ChoiceChip(label: Text(k.label), selected: k == _kind, onSelected: (_) => setState(() => _kind = k)),
              ],
            ),
            const SizedBox(height: 12),
            NoorTextField(
              label: 'رسالتك',
              controller: _message,
              hint: _kind == TicketKind.device ? 'ما الجهاز الجديد؟ ولماذا تريد النقل؟' : 'أخبرنا بما حدث',
              maxLines: 5,
              errorText: _error,
            ),
            const SizedBox(height: 12),
            FilledButton(onPressed: _sending ? null : _send, child: const Text(SupportScreen.sendLabel)),
            const SectionLabel('طلباتي'),
            ref.watch(myTicketsProvider).when(
                  loading: () => const AsyncStateView(),
                  error: (e, _) => AsyncStateView(error: e),
                  data: (tickets) => tickets.isEmpty
                      ? Text('لم ترسل طلبات.', style: TextStyle(color: palette.muted))
                      : Column(
                          children: [
                            for (final t in tickets)
                              Padding(padding: const EdgeInsets.only(bottom: 10), child: TicketTile(ticket: t)),
                          ],
                        ),
                ),
          ],
        ),
      ),
    );
  }
}

/// One ticket; staff pass [actions] to reply.
class TicketTile extends StatelessWidget {
  const TicketTile({super.key, required this.ticket, this.showStudent = false, this.actions});

  final SupportTicket ticket;
  final bool showStudent;
  final Widget? actions;

  @override
  Widget build(BuildContext context) {
    final palette = NoorPalette.of(context);
    final t = ticket;
    return Panel(
      highlight: !t.closed,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Tag(t.kind.label, color: palette.muted),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  showStudent ? '${t.studentName} · ${shortDate(t.createdAt)}' : shortDate(t.createdAt),
                  style: TextStyle(fontSize: 12.5, color: palette.muted),
                ),
              ),
              Tag(t.closed ? 'تم الرد' : 'مفتوح'),
            ],
          ),
          const SizedBox(height: 8),
          Text(t.message, style: const TextStyle(fontSize: 15, height: 1.6)),
          if (t.reply != null) ...[
            const SizedBox(height: 8),
            Text('رد الإدارة: ${t.reply}', style: TextStyle(fontSize: 14.5, height: 1.6, color: palette.accentText)),
          ],
          if (actions != null) ...[const SizedBox(height: 10), actions!],
        ],
      ),
    );
  }
}

class FaqScreen extends ConsumerWidget {
  const FaqScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    final palette = NoorPalette.of(context);
    return Scaffold(
      body: SafeArea(
        child: ref.watch(faqsProvider).when(
              loading: () => const AsyncStateView(),
              error: (e, _) => AsyncStateView(error: e),
              data: (faqs) => ListView(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
                children: [
                  const PageHeader(title: 'الأسئلة الشائعة'),
                  const SizedBox(height: 16),
                  for (final f in faqs)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Material(
                        color: scheme.surfaceContainer,
                        clipBehavior: Clip.antiAlias,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                          side: BorderSide(color: palette.border),
                        ),
                        child: ExpansionTile(
                          shape: const Border(),
                          collapsedShape: const Border(),
                          title: Text(f.question, style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700)),
                          subtitle: f.subjectTitle == null
                              ? null
                              : Text('من أستاذ ${f.subjectTitle}', style: TextStyle(fontSize: 12.5, color: palette.accentText)),
                          childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                          expandedCrossAxisAlignment: CrossAxisAlignment.start,
                          children: [Text(f.answer, style: TextStyle(fontSize: 14.5, height: 1.7, color: palette.muted))],
                        ),
                      ),
                    ),
                  const SizedBox(height: 10),
                  OutlinedButton(onPressed: () => context.push('/support'), child: const Text('لم أجد إجابتي، أريد التواصل مع الدعم')),
                ],
              ),
            ),
      ),
    );
  }
}
