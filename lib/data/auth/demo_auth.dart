import '../../domain/app_user.dart';
import '../../domain/student_profile.dart';
import 'auth_repository.dart';

/// Stand-in until the Firebase projects exist: Google sign-in returns a demo
/// account, no SMS is sent and the code is always [code]. Profiles live in
/// memory for the session.
class DemoAuthRepository implements AuthRepository {
  DemoAuthRepository({this.delay = const Duration(milliseconds: 700)});

  static const code = '123456';

  /// Simulated network time, so loading states can be seen.
  final Duration delay;

  @override
  bool get isDemo => true;

  @override
  Future<AppUser?> signInWithGoogle() async {
    await Future<void>.delayed(delay);
    return const AppUser(id: 'demo-google', email: 'student@gmail.com', displayName: 'طالب تجريبي');
  }

  @override
  Future<String> sendCode(String phoneE164) async {
    await Future<void>.delayed(delay);
    return 'demo:$phoneE164';
  }

  @override
  Future<AppUser> verifyCode({required String verificationId, required String code}) async {
    await Future<void>.delayed(delay);
    if (code != DemoAuthRepository.code) {
      throw const AuthException('الرمز غير صحيح، تأكّد منه وحاول مرة أخرى');
    }
    final phone = verificationId.replaceFirst('demo:', '');
    return AppUser(id: 'demo-$phone', phone: phone);
  }

  @override
  Future<void> signOut() async {}
}

class InMemoryProfileRepository implements ProfileRepository {
  final _profiles = <String, StudentProfile>{};

  @override
  Future<StudentProfile?> load(String userId) async => _profiles[userId];

  @override
  Future<void> save(String userId, StudentProfile profile) async {
    _profiles[userId] = profile;
  }
}

/// Demo students for the admin dashboard; the first three match the demo
/// payments, subscriptions and tickets.
class DemoStudentsDirectory implements StudentsDirectory {
  DemoStudentsDirectory({DateTime? now}) : _now = now ?? DateTime.now();

  final DateTime _now;

  static const _people = [
    ('student-rama', 'راما محمد الأحمد', 'دمشق', 'الطب البشري'),
    ('student-omar', 'عمر خالد الحلبي', 'حلب', 'الهندسة المعلوماتية'),
    ('student-lana', 'لانا سامر الخطيب', 'حمص', 'الصيدلة'),
    ('student-yousef', 'يوسف أحمد العلي', 'ريف دمشق', 'طب الأسنان'),
    ('student-sara', 'سارة ماهر النجار', 'دمشق', 'الطب البشري'),
    ('student-hadi', 'هادي فراس الشامي', 'اللاذقية', 'الهندسة المدنية'),
    ('student-maya', 'مايا رامي حداد', 'طرطوس', 'لم أقرر بعد'),
    ('student-karim', 'كريم وائل السيد', 'حماة', 'الهندسة المعمارية'),
    ('student-noura', 'نورا باسل القاسم', 'دمشق', 'الصيدلة'),
    ('student-adam', 'آدم جهاد المصري', 'درعا', 'العلوم'),
    ('student-tala', 'تالا عماد الحسن', 'ريف دمشق', 'الطب البشري'),
    ('student-ali', 'علي حسن إبراهيم', 'حمص', 'الهندسة الميكانيكية والكهربائية'),
  ];

  @override
  Future<List<StudentRow>> all() async => [
        for (var i = 0; i < _people.length; i++)
          StudentRow(
            id: _people[i].$1,
            profile: StudentProfile(
              fullName: _people[i].$2,
              phone: '+96394400${(1000 + i * 37).toString().padLeft(4, '0')}',
              governorate: _people[i].$3,
              parentPhone: '+96393300${(2000 + i * 41).toString().padLeft(4, '0')}',
              targetSpecialization: _people[i].$4,
            ),
            joinedAt: _now.subtract(Duration(days: i * 3, hours: i)),
          ),
      ];
}
