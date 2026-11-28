import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/firebase/firestore_staff.dart';
import '../data/firebase/firestore_studio.dart';
import '../domain/studio.dart';
import '../domain/team.dart';
import 'session.dart';
import 'studio_state.dart';

/// Real builds: brain/{subjectKey} and audit/{id} in Firestore. Null in demo
/// builds and tests, which keep the in-memory samples below.
final brainRepositoryProvider = Provider<FirestoreBrainRepository?>((ref) => null);
final auditRepositoryProvider = Provider<FirestoreAuditRepository?>((ref) => null);

/// Demo-only stores for the teacher's tutor material, the staff list and the
/// operations log. With Firebase they become collections guarded by roles.
class BrainController extends Notifier<List<BrainFile>> {
  int _seq = 0;

  @override
  List<BrainFile> build() {
    // Real files need Storage (paid plan) and the server that reads them.
    if (ref.watch(brainRepositoryProvider) != null) return const [];
    final now = DateTime.now();
    return [
      BrainFile(id: 'b1', subjectKey: 'math', name: 'شرح النهايات.pdf', kind: BrainFileKind.pdf, addedAt: now.subtract(const Duration(days: 3)), status: BrainFileStatus.ready),
      BrainFile(id: 'b2', subjectKey: 'math', name: 'نماذج وزارية ٢٠٢٤–٢٠٢٦', kind: BrainFileKind.ministry, addedAt: now.subtract(const Duration(days: 2)), status: BrainFileStatus.ready),
      BrainFile(
        id: 'b3',
        subjectKey: 'math',
        name: 'صور دفتر الاشتقاق',
        kind: BrainFileKind.handwritten,
        addedAt: now.subtract(const Duration(days: 1)),
        status: BrainFileStatus.problem,
        problem: 'صورتان غير واضحتين، صوّرهما من جديد بإضاءة جيدة',
      ),
    ];
  }

  void add(String subjectKey, String name, BrainFileKind kind) {
    final f = BrainFile(id: 'b-${_seq++}-${DateTime.now().millisecondsSinceEpoch}', subjectKey: subjectKey, name: name, kind: kind, addedAt: DateTime.now());
    state = [f, ...state];
  }

  /// Demo: what the server does after reading and indexing the file.
  void finishProcessing() => state = [
        for (final f in state) f.status == BrainFileStatus.processing ? f.withStatus(BrainFileStatus.ready) : f,
      ];

  void remove(String id) => state = state.where((f) => f.id != id).toList();
}

final brainFilesProvider = NotifierProvider<BrainController, List<BrainFile>>(BrainController.new);

class StyleController extends Notifier<Map<String, TutorStyle>> {
  @override
  Map<String, TutorStyle> build() {
    final repo = ref.watch(brainRepositoryProvider);
    if (repo == null) return _demo;
    final role = ref.watch(roleProvider);
    final key = ref.watch(teacherKeyProvider);
    final keys = role == UserRole.admin ? subjectKeys.keys : (key == null ? const <String>[] : [key]);
    repo.styles(keys).then((m) {
      if (ref.mounted) state = m;
    }, onError: (Object _) {});
    return const {};
  }

  static const _demo = {
        'math': TutorStyle(
          instructions: 'أبدأ بالقاعدة ثم المثال. أنادي الطالب «يا بطل». لا أعطي الإجابة النهائية قبل أن يحاول.',
          examples: [('كيف أحسب نهاية من الشكل 0/0؟', 'يا بطل، أولاً نحلّل البسط والمقام، ثم نختصر، ثم نعوّض.')],
        ),
      };

  Future<void> save(String subjectKey, TutorStyle style) async {
    state = {...state, subjectKey: style};
    await ref.read(brainRepositoryProvider)?.save(subjectKey, style);
  }
}

final tutorStyleProvider = NotifierProvider<StyleController, Map<String, TutorStyle>>(StyleController.new);

class GeneratedController extends Notifier<List<GeneratedExercise>> {
  @override
  List<GeneratedExercise> build() => ref.watch(brainRepositoryProvider) != null ? const [] : _demo;

  static const _demo = [
        GeneratedExercise(
          id: 'g1',
          subjectId: 'intensive-math',
          unitId: 'intensive-math-s0-u0',
          unitTitle: 'النهايات والاستمرار',
          text: 'النهاية lim (x→3) (x² − 9)/(x − 3) تساوي:',
          options: ['6', '0', '3', '9'],
          correct: 0,
          explanation: '(x − 3)(x + 3)/(x − 3) = x + 3، وعندما x → 3 تكون النتيجة 6.',
        ),
        GeneratedExercise(
          id: 'g2',
          subjectId: 'intensive-math',
          unitId: 'intensive-math-s0-u1',
          unitTitle: 'الاشتقاق وتطبيقاته',
          text: 'إذا f(x) = 3x² − 2x فإنّ f′(1) تساوي:',
          options: ['4', '1', '6', '−2'],
          correct: 0,
          explanation: 'f′(x) = 6x − 2، ونعوّض x = 1 فتكون النتيجة 4.',
        ),
      ];

  void remove(String id) => state = state.where((g) => g.id != id).toList();
}

final generatedExercisesProvider =
    NotifierProvider<GeneratedController, List<GeneratedExercise>>(GeneratedController.new);

class StaffController extends Notifier<List<StaffMember>> {
  int _seq = 0;

  @override
  List<StaffMember> build() => [
        StaffMember(id: 's1', name: 'نور', contact: 'nour@gmail.com', role: StaffRole.admin, permissions: StaffRole.admin.defaults),
        StaffMember(id: 's2', name: 'موظف التفعيل', contact: '+963 944 000 111', role: StaffRole.employee, permissions: StaffRole.employee.defaults),
        const StaffMember(id: 's3', name: 'أستاذ الفيزياء', contact: 'physics@gmail.com', role: StaffRole.teacher, permissions: {}, subjectKey: 'physics'),
        StaffMember(id: 's4', name: 'مدير المعهد', contact: '+963 933 000 222', role: StaffRole.director, permissions: StaffRole.director.defaults),
      ];

  void add({required String name, required String contact, required StaffRole role, String? subjectKey}) => state = [
        ...state,
        StaffMember(id: 'n${_seq++}', name: name, contact: contact, role: role, permissions: role.defaults, subjectKey: subjectKey),
      ];

  void toggle(String id, Permission p) => state = [
        for (final m in state)
          m.id == id ? m.withPermissions(m.permissions.contains(p) ? ({...m.permissions}..remove(p)) : {...m.permissions, p}) : m,
      ];

  void remove(String id) => state = state.where((m) => m.id != id).toList();
}

final staffProvider = NotifierProvider<StaffController, List<StaffMember>>(StaffController.new);

class AuditController extends Notifier<List<AuditEntry>> {
  @override
  List<AuditEntry> build() {
    final repo = ref.watch(auditRepositoryProvider);
    if (repo == null) {
      return [
        AuditEntry(at: DateTime.now().subtract(const Duration(days: 1)), actor: 'نور', action: 'نشر إعلان', detail: 'أهلاً بمنصة نون'),
      ];
    }
    // Only the administration may read the log.
    if (ref.watch(roleProvider) == UserRole.admin) {
      repo.recent().then((list) {
        if (ref.mounted) state = list;
      }, onError: (Object _) {});
    }
    return const [];
  }

  void add(String action, String detail) {
    final s = ref.read(sessionProvider);
    final actor = s.profile?.fullName ?? s.user?.displayName ?? 'الإدارة';
    final entry = AuditEntry(at: DateTime.now(), actor: actor, action: action, detail: detail);
    state = [entry, ...state];
    final uid = s.user?.id;
    if (uid != null) ref.read(auditRepositoryProvider)?.add(entry, uid).catchError((Object _) {});
  }
}

final auditProvider = NotifierProvider<AuditController, List<AuditEntry>>(AuditController.new);

/// The real team list (config/roles); null in demo builds and tests.
final teamRepositoryProvider = Provider<FirestoreTeamRepository?>((ref) => null);

final teamMembersProvider = FutureProvider<List<StaffMember>>((ref) async {
  final repo = ref.watch(teamRepositoryProvider);
  return repo == null ? const [] : repo.members();
});

/// Subject keys a teacher can own, with their names.
const subjectKeys = {
  'math': 'الرياضيات',
  'physics': 'الفيزياء',
  'chemistry': 'الكيمياء',
  'biology': 'علم الأحياء',
  'arabic': 'اللغة العربية',
  'english': 'اللغة الإنكليزية',
};
