import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/session.dart';
import '../../app/team_state.dart';
import '../../widgets/segmented.dart';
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
                          tooltip: 'إزالة من الفريق',
                          onPressed: () {
                            ref.read(staffProvider.notifier).remove(m.id);
                            ref.read(auditProvider.notifier).add('إزالة عضو من الفريق', m.name);
                          },
                          icon: const Icon(Icons.person_remove_outlined, size: 20),
                        ),
                    ],
                  ),
                  if (m.role == StaffRole.teacher)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text('يدير محتوى مادته من لوحة الأستاذ', style: TextStyle(fontSize: 13, color: palette.muted)),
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
                                    ref.read(auditProvider.notifier).add('تعديل الصلاحيات', '${m.name}: ${p.label}');
                                  },
                          ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
        const SectionLabel('إضافة إلى الفريق'),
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
          label: 'البريد الإلكتروني أو الهاتف',
          controller: _contact,
          textDirection: TextDirection.ltr,
          textAlign: TextAlign.right,
        ),
        const SizedBox(height: 10),
        FilledButton(
          onPressed: () {
            if (_name.text.trim().isEmpty || _contact.text.trim().isEmpty) return;
            ref.read(staffProvider.notifier).add(name: _name.text.trim(), contact: _contact.text.trim(), role: _role);
            ref.read(auditProvider.notifier).add('إضافة إلى الفريق', '${_name.text.trim()} (${_role.label})');
            _name.clear();
            _contact.clear();
          },
          child: const Text('إضافة'),
        ),
        const SizedBox(height: 8),
        Text(
          'عند ربط الخادم يصل العضو الجديد بريد أو رسالة للدخول بحسابه، وتُفحص الصلاحيات على الخادم أيضاً.',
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

/// Real team management: who is admin, teacher (of which subject) or
/// director, by Google email. Takes effect the next time they open the app.
class LiveTeamTab extends ConsumerStatefulWidget {
  const LiveTeamTab({super.key});

  static const addLabel = 'إضافة إلى الفريق';

  @override
  ConsumerState<LiveTeamTab> createState() => _LiveTeamTabState();
}

class _LiveTeamTabState extends ConsumerState<LiveTeamTab> {
  final _name = TextEditingController();
  final _email = TextEditingController();
  StaffRole _role = StaffRole.teacher;
  String _subject = 'math';
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    super.dispose();
  }

  Future<void> _add() async {
    final email = _email.text.trim().toLowerCase();
    if (_name.text.trim().isEmpty || !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
      setState(() => _error = 'اكتب الاسم وبريد Google صحيحاً');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref.read(teamRepositoryProvider)!.add(
            name: _name.text.trim(),
            email: email,
            role: _role,
            subjectKey: _role == StaffRole.teacher ? _subject : null,
          );
      ref.read(auditProvider.notifier).add('إضافة إلى الفريق', '${_name.text.trim()} (${_role.label})');
      _name.clear();
      _email.clear();
      ref.invalidate(teamMembersProvider);
    } catch (e) {
      setState(() => _error = 'تعذّر الحفظ: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = NoorPalette.of(context);
    final me = ref.watch(sessionProvider).user?.email?.toLowerCase();
    final roles = const [StaffRole.teacher, StaffRole.admin, StaffRole.director];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ref.watch(teamMembersProvider).when(
              loading: () => const AsyncStateView(),
              error: (e, _) => AsyncStateView(error: e),
              data: (members) => Column(
                children: [
                  for (final m in members)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Panel(
                        padding: const EdgeInsets.fromLTRB(14, 10, 6, 10),
                        child: Row(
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
                            Tag(m.role == StaffRole.teacher ? 'أستاذ ${subjectKeys[m.subjectKey] ?? m.subjectKey}' : m.role.label),
                            if (m.contact != me)
                              IconButton(
                                tooltip: 'إزالة من الفريق',
                                onPressed: () async {
                                  await ref.read(teamRepositoryProvider)!.remove(m);
                                  ref.read(auditProvider.notifier).add('إزالة عضو من الفريق', m.name);
                                  ref.invalidate(teamMembersProvider);
                                },
                                icon: const Icon(Icons.person_remove_outlined, size: 20),
                              ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
        const SectionLabel(LiveTeamTab.addLabel),
        NoorSegmented(
          items: [for (final r in roles) SegmentItem(r.label)],
          index: roles.indexOf(_role),
          onChanged: (i) => setState(() => _role = roles[i]),
        ),
        if (_role == StaffRole.teacher) ...[
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final e in subjectKeys.entries)
                ChoiceChip(label: Text(e.value), selected: e.key == _subject, onSelected: (_) => setState(() => _subject = e.key)),
            ],
          ),
        ],
        const SizedBox(height: 10),
        NoorTextField(label: 'الاسم', controller: _name),
        const SizedBox(height: 10),
        NoorTextField(
          label: 'بريد Google الخاص به',
          controller: _email,
          hint: 'name@gmail.com',
          textDirection: TextDirection.ltr,
          textAlign: TextAlign.right,
          keyboardType: TextInputType.emailAddress,
          errorText: _error,
        ),
        const SizedBox(height: 10),
        FilledButton(onPressed: _busy ? null : _add, child: const Text(LiveTeamTab.addLabel)),
        const SizedBox(height: 8),
        Text(
          'يدخل المنصة بحساب Google الخاص به، ويظهر له دوره تلقائياً. يرى الأستاذ مادته فقط.',
          style: TextStyle(fontSize: 12.5, height: 1.6, color: palette.muted),
        ),
      ],
    );
  }
}
