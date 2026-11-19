import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/team_state.dart';
import '../../app/theme.dart';
import '../../domain/team.dart';
import '../../widgets/noor_fields.dart';
import '../billing/billing_widgets.dart';

/// Staff, teachers and their permissions.
class TeamTab extends ConsumerStatefulWidget {
  const TeamTab({super.key});

  @override
  ConsumerState<TeamTab> createState() => _TeamTabState();
}

class _TeamTabState extends ConsumerState<TeamTab> {
  final _name = TextEditingController();
  final _contact = TextEditingController();
  StaffRole _role = StaffRole.employee;

  @override
  void dispose() {
    _name.dispose();
    _contact.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = NoorPalette.of(context);
    final staff = ref.watch(staffProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final m in staff)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Panel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(m.name, style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700)),
                            Text(m.contact, textDirection: TextDirection.ltr, style: TextStyle(fontSize: 13, color: palette.muted)),
                          ],
                        ),
                      ),
                      Tag(m.role.label),
                      if (m.role != StaffRole.admin)
                        IconButton(
                          tooltip: 'شيل من الفريق',
                          onPressed: () {
                            ref.read(staffProvider.notifier).remove(m.id);
                            ref.read(auditProvider.notifier).add('شال عضو من الفريق', m.name);
                          },
                          icon: const Icon(Icons.person_remove_outlined, size: 20),
                        ),
                    ],
                  ),
                  if (m.role == StaffRole.teacher)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text('بيدير محتوى مادته من لوحة الأستاذ', style: TextStyle(fontSize: 13, color: palette.muted)),
                    )
                  else ...[
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        for (final p in Permission.values)
                          FilterChip(
                            label: Text(p.label, style: const TextStyle(fontSize: 12.5)),
                            selected: m.permissions.contains(p),
                            onSelected: m.role == StaffRole.admin
                                ? null
                                : (_) {
                                    ref.read(staffProvider.notifier).toggle(m.id, p);
                                    ref.read(auditProvider.notifier).add('عدّل الصلاحيات', '${m.name}: ${p.label}');
                                  },
                          ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
        const SectionLabel('ضيف للفريق'),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final r in StaffRole.values.where((r) => r != StaffRole.admin))
              ChoiceChip(label: Text(r.label), selected: r == _role, onSelected: (_) => setState(() => _role = r)),
          ],
        ),
        const SizedBox(height: 10),
        NoorTextField(label: 'الاسم', controller: _name),
        const SizedBox(height: 10),
        NoorTextField(
          label: 'الإيميل أو الموبايل',
          controller: _contact,
          textDirection: TextDirection.ltr,
          textAlign: TextAlign.right,
        ),
        const SizedBox(height: 10),
        FilledButton(
          onPressed: () {
            if (_name.text.trim().isEmpty || _contact.text.trim().isEmpty) return;
            ref.read(staffProvider.notifier).add(name: _name.text.trim(), contact: _contact.text.trim(), role: _role);
            ref.read(auditProvider.notifier).add('ضاف للفريق', '${_name.text.trim()} (${_role.label})');
            _name.clear();
            _contact.clear();
          },
          child: const Text('ضيف'),
        ),
        const SizedBox(height: 8),
        Text(
          'لما نربط السيرفر، العضو الجديد بيوصله إيميل أو رسالة ليفوت بحسابه، والصلاحيات بتنفحص على السيرفر كمان.',
          style: TextStyle(fontSize: 12.5, height: 1.6, color: palette.muted),
        ),
      ],
    );
  }
}

/// Who did what, newest first.
class AuditTab extends ConsumerWidget {
  const AuditTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = NoorPalette.of(context);
    final log = ref.watch(auditProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final e in log)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 82,
                  child: Text(
                    '${shortDate(e.at)}\n${e.at.hour}:${e.at.minute.toString().padLeft(2, '0')}',
                    style: TextStyle(fontSize: 12, color: palette.muted),
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('${e.actor}: ${e.action}', style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700)),
                      Text(e.detail, style: TextStyle(fontSize: 13.5, color: palette.muted)),
                    ],
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
