import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/session.dart';
import '../../app/studio_state.dart';
import '../../app/theme.dart';
import '../../core/digits.dart';
import '../../core/syrian_phone.dart';
import '../../domain/student_profile.dart';
import '../../domain/studio.dart';
import '../../widgets/form_page.dart';
import '../../widgets/noor_fields.dart';
import '../../widgets/noor_icon.dart';

/// Step 3, once per student: full name, governorate, parent's number and the
/// specialization they are aiming for.
class ProfileSetupScreen extends ConsumerStatefulWidget {
  const ProfileSetupScreen({super.key});

  static const submitLabel = 'يلا نبلّش';

  @override
  ConsumerState<ProfileSetupScreen> createState() => _ProfileSetupScreenState();
}

class _ProfileSetupScreenState extends ConsumerState<ProfileSetupScreen> {
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _parentPhone = TextEditingController();
  String? _governorate;
  String? _specialization;

  String? _nameError;
  String? _phoneError;
  String? _governorateError;
  String? _parentError;
  String? _specializationError;
  String? _saveError;
  bool _loading = false;

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _parentPhone.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final verifiedPhone = ref.read(sessionProvider).user?.phone;
    final phoneError = verifiedPhone == null ? SyrianPhone.validate(_phone.text) : null;
    final ownPhone = verifiedPhone ?? (phoneError == null ? SyrianPhone.toE164(_phone.text) : null);
    final staff = ref.read(roleProvider) != UserRole.student;
    var parentError = staff ? null : SyrianPhone.validate(_parentPhone.text);
    if (parentError == null && !staff && ownPhone != null && SyrianPhone.toE164(_parentPhone.text) == ownPhone) {
      parentError = 'هاد رقمك إنت. اكتب رقم أبوك أو أمك';
    }
    setState(() {
      _nameError = StudentProfile.validateFullName(_name.text);
      _phoneError = phoneError;
      _governorateError = !staff && _governorate == null ? 'اختار محافظتك' : null;
      _parentError = parentError;
      _specializationError = !staff && _specialization == null ? 'اختار التخصص اللي حابب تدخله' : null;
      _saveError = null;
    });
    if (_nameError != null ||
        _phoneError != null ||
        _governorateError != null ||
        _parentError != null ||
        _specializationError != null) {
      return;
    }
    setState(() => _loading = true);
    try {
      await ref.read(sessionProvider.notifier).saveProfile(
            StudentProfile(
              fullName: _name.text.trim().replaceAll(RegExp(r'\s+'), ' '),
              phone: ownPhone!,
              governorate: _governorate ?? '',
              parentPhone: staff ? '' : SyrianPhone.toE164(_parentPhone.text),
              targetSpecialization: _specialization ?? '',
            ),
          );
    } catch (e) {
      if (mounted) setState(() => _saveError = 'ما انحفظت المعلومات. تأكّد من النت وجرّب كمان مرة');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = NoorPalette.of(context);
    final needsPhone = ref.watch(sessionProvider).user?.needsPhone ?? false;
    // Teachers and the administration only give their name and number.
    final staff = ref.watch(roleProvider) != UserRole.student;

    return FormPage(
      showBack: false,
      children: [
        const SizedBox(height: 24),
        Text(staff ? 'أهلاً بفريق المنصة' : 'خلّينا نتعرّف عليك', style: theme.textTheme.headlineMedium?.copyWith(fontSize: 28)),
        const SizedBox(height: 8),
        Text(
          staff ? 'اسمك ورقمك بس، مرة وحدة.' : 'معلومات بسيطة، مرة وحدة بس، لنرتّبلك الدراسة على قدّك.',
          style: TextStyle(fontSize: 16, height: 1.7, color: palette.muted),
        ),
        const SizedBox(height: 26),
        NoorTextField(
          label: 'الاسم الثلاثي',
          controller: _name,
          hint: 'اسمك واسم أبوك والكنية',
          icon: NoorIcons.user,
          textInputAction: TextInputAction.next,
          autofillHints: const [AutofillHints.name],
          errorText: _nameError,
          valid: StudentProfile.validateFullName(_name.text) == null,
          onChanged: (_) => setState(() => _nameError = null),
        ),
        if (needsPhone) ...[
          const SizedBox(height: 18),
          NoorTextField(
            label: 'رقم موبايلك',
            controller: _phone,
            hint: '09XX XXX XXX',
            icon: NoorIcons.phone,
            trailing: const CountryCodeChip(),
            keyboardType: TextInputType.phone,
            textDirection: TextDirection.ltr,
            textAlign: TextAlign.right,
            inputFormatters: const [DigitsOnlyFormatter(maxLength: 10)],
            autofillHints: const [AutofillHints.telephoneNumberNational],
            errorText: _phoneError,
            helperText: 'نفس الرقم اللي رح تدفع منه بشام كاش',
            valid: SyrianPhone.nationalDigits(_phone.text) != null,
            onChanged: (_) => setState(() => _phoneError = null),
          ),
        ],
        if (!staff) ...[
          const SizedBox(height: 18),
          NoorSelectField(
            label: 'المحافظة',
            hint: 'اختار محافظتك',
            icon: NoorIcons.mapPin,
            options: StudentProfile.governorates,
            value: _governorate,
            errorText: _governorateError,
            onSelected: (v) => setState(() {
              _governorate = v;
              _governorateError = null;
            }),
          ),
          const SizedBox(height: 18),
          NoorTextField(
            label: 'رقم ولي الأمر',
            controller: _parentPhone,
            hint: '09XX XXX XXX',
            icon: NoorIcons.parent,
            trailing: const CountryCodeChip(),
            keyboardType: TextInputType.phone,
            textDirection: TextDirection.ltr,
            textAlign: TextAlign.right,
            inputFormatters: const [DigitsOnlyFormatter(maxLength: 10)],
            errorText: _parentError,
            helperText: 'رقم أبوك أو أمك',
            valid: SyrianPhone.nationalDigits(_parentPhone.text) != null,
            onChanged: (_) => setState(() => _parentError = null),
          ),
          const SizedBox(height: 18),
          NoorSelectField(
            label: 'التخصص الهدف',
            hint: 'شو حابب تدرس بالجامعة؟',
            icon: NoorIcons.target,
            options: StudentProfile.specializations,
            value: _specialization,
            errorText: _specializationError,
            onSelected: (v) => setState(() {
              _specialization = v;
              _specializationError = null;
            }),
          ),
        ],
        if (_saveError != null) ...[
          const SizedBox(height: 14),
          Text(_saveError!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
        ],
      ],
      actions: [
        LoadingButton(label: ProfileSetupScreen.submitLabel, loading: _loading, onPressed: _submit),
      ],
    );
  }
}
