import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nourlearn/app/billing_state.dart';
import 'package:nourlearn/app/exams_state.dart';
import 'package:nourlearn/app/learning.dart';
import 'package:nourlearn/app/router.dart';
import 'package:nourlearn/app/studio_state.dart';
import 'package:nourlearn/app/team_state.dart';
import 'package:nourlearn/app/theme.dart';
import 'package:nourlearn/data/billing/demo_billing.dart';
import 'package:nourlearn/data/content/demo_content.dart';
import 'package:nourlearn/data/exams/demo_exams.dart';
import 'package:nourlearn/domain/studio.dart';
import 'package:nourlearn/domain/team.dart';
import 'package:nourlearn/features/admin/director_screen.dart';
import 'package:nourlearn/features/studio/brain_screen.dart';

Widget _host(Widget child) => ProviderScope(
      overrides: [
        contentRepositoryProvider.overrideWithValue(DemoContentRepository(delay: Duration.zero)),
        examRepositoryProvider.overrideWithValue(DemoExamRepository(delay: Duration.zero)),
        billingRepositoryProvider.overrideWithValue(DemoBillingRepository(delay: Duration.zero)),
      ],
      child: MaterialApp(
        theme: buildNoorTheme(Brightness.dark),
        home: Directionality(textDirection: TextDirection.rtl, child: child),
      ),
    );

void main() {
  test('staff: defaults per role, toggling a permission, removal', () {
    final c = ProviderContainer();
    addTearDown(c.dispose);
    final staff = c.read(staffProvider.notifier);
    staff.add(name: 'سامر', contact: 'samer@gmail.com', role: StaffRole.employee);
    var samer = c.read(staffProvider).last;
    expect(samer.permissions, StaffRole.employee.defaults);
    staff.toggle(samer.id, Permission.codes);
    samer = c.read(staffProvider).last;
    expect(samer.permissions.contains(Permission.codes), isTrue);
    staff.toggle(samer.id, Permission.payments);
    expect(c.read(staffProvider).last.permissions.contains(Permission.payments), isFalse);
    staff.remove(samer.id);
    expect(c.read(staffProvider).any((m) => m.name == 'سامر'), isFalse);
  });

  test('audit log keeps the newest first', () {
    final c = ProviderContainer();
    addTearDown(c.dispose);
    c.read(auditProvider.notifier).add('تفعيل دفعة', 'راما');
    expect(c.read(auditProvider).first.action, 'تفعيل دفعة');
    expect(c.read(auditProvider).first.actor, 'الإدارة');
  });

  test('brain files are processed, generated exercises can be dropped', () {
    final c = ProviderContainer();
    addTearDown(c.dispose);
    c.read(brainFilesProvider.notifier).add('math', 'التكامل.pdf', BrainFileKind.pdf);
    expect(c.read(brainFilesProvider).first.status, BrainFileStatus.processing);
    c.read(brainFilesProvider.notifier).finishProcessing();
    expect(c.read(brainFilesProvider).first.status, BrainFileStatus.ready);
    expect(c.read(brainFilesProvider).any((f) => f.status == BrainFileStatus.problem), isTrue);
    c.read(generatedExercisesProvider.notifier).remove('g1');
    expect(c.read(generatedExercisesProvider).map((g) => g.id), ['g2']);
  });

  test('generated exercises have the right answer marked', () {
    final c = ProviderContainer();
    addTearDown(c.dispose);
    final g = c.read(generatedExercisesProvider);
    expect(g[0].options[g[0].correct], '6');
    expect(g[1].options[g[1].correct], '4');
  });

  test('the director sees reports only', () {
    expect(roleGuard(UserRole.director, '/director'), isNull);
    expect(roleGuard(UserRole.director, '/admin'), '/');
    expect(roleGuard(UserRole.director, '/studio'), '/');
    expect(roleGuard(UserRole.admin, '/director'), isNull);
    expect(roleGuard(UserRole.teacher, '/director'), '/');
  });

  testWidgets('the teacher approves a generated exercise and it goes to review', (tester) async {
    tester.view.physicalSize = const Size(1200, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    late WidgetRef captured;
    await tester.pumpWidget(_host(Consumer(builder: (context, ref, _) {
      captured = ref;
      return const BrainScreen();
    })));
    await tester.pumpAndSettle();
    expect(find.text('شرح النهايات.pdf'), findsOneWidget);
    await tester.tap(find.text('التمارين'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('موافقة وإرسال للإدارة').first);
    await tester.pumpAndSettle();
    expect(captured.read(generatedExercisesProvider).length, 1);
    final pending = (await tester.runAsync(() => captured.read(studioRepositoryProvider).submissions(status: ReviewStatus.pending)))!;
    expect(pending.any((s) => s.title.contains('x→3')), isTrue);
  });

  testWidgets('director reports render', (tester) async {
    await tester.pumpWidget(_host(const DirectorScreen()));
    await tester.pumpAndSettle();
    expect(find.text('للاطلاع فقط: الدخل والاشتراكات.'), findsOneWidget);
    expect(find.text('اشتراك فعّال'), findsOneWidget);
  });

  testWidgets('the teacher writes an explanation for the tutor (guide v1.11)', (tester) async {
    tester.view.physicalSize = const Size(1200, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(_host(const BrainScreen()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('الشروحات'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('احفظ الشرح'));
    await tester.pumpAndSettle();
    expect(find.text('اكتب عنواناً للشرح'), findsOneWidget);
    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), 'التكامل بالتجزئة');
    await tester.enterText(fields.at(2), 'منختار u وdv بحيث يصير التكامل أسهل.');
    await tester.tap(find.text('احفظ الشرح'));
    await tester.pumpAndSettle();
    expect(find.text('التكامل بالتجزئة'), findsOneWidget);
    expect(find.text('الشروحات (1)'), findsOneWidget);
  });
}
