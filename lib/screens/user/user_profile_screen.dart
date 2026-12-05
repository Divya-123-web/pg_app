import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/app_theme.dart';
import '../../core/constants.dart';
import '../../core/validators.dart';
import '../../models/user_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/favourite_provider.dart';
import '../../providers/pg_provider.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_text_field.dart';
import '../../widgets/state_widgets.dart';
import '../common/splash_screen.dart';

// ============================================================ PROFILE TAB
class UserProfileScreen extends StatelessWidget {
  const UserProfileScreen({super.key});

  Future<void> _logout(BuildContext context) async {
    final sure = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Logout'),
        content: const Text('Do you want to logout?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Logout'),
          ),
        ],
      ),
    );
    if (sure != true || !context.mounted) return;

    final auth = context.read<AuthProvider>();
    final pgs = context.read<PgProvider>();
    final fav = context.read<FavouriteProvider>();
    final navigator = Navigator.of(context);

    pgs.reset();
    fav.reset();
    await auth.signOut();

    navigator.pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const SplashScreen()),
      (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user;

    if (user == null) {
      return const LoadingView(message: 'Loading profile...');
    }

    final rows = <MapEntry<String, String>>[
      MapEntry('Email', user.email),
      MapEntry('Phone', user.phone),
      MapEntry(
        'Date of Birth',
        user.dob == null ? '-' : DateFormat('dd MMM yyyy').format(user.dob!),
      ),
      MapEntry('Gender', user.gender),
      MapEntry('Address', user.address),
      MapEntry('Occupation', user.occupation),
      if (user.isStudying) ...[
        MapEntry('College', user.college ?? '-'),
        MapEntry('Course', user.course ?? '-'),
        MapEntry('Year', user.yearOfStudy ?? '-'),
      ] else ...[
        MapEntry('Experience', user.experience ?? '-'),
        MapEntry('Company', user.company ?? '-'),
      ],
    ];

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
      children: [
        Center(
          child: Column(
            children: [
              CircleAvatar(
                radius: 42,
                backgroundColor: AppColors.primary,
                child: Text(
                  user.name.isEmpty ? '?' : user.name[0].toUpperCase(),
                  style: const TextStyle(
                    fontSize: 34,
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(user.name,
                  style: Theme.of(context).textTheme.headlineSmall),
              const SizedBox(height: 4),
              Text(user.email, style: Theme.of(context).textTheme.bodySmall),
            ],
          ),
        ),
        const SizedBox(height: 20),
        Card(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Column(
              children: [
                for (final r in rows)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(
                          width: 105,
                          child: Text(
                            r.key,
                            style: const TextStyle(color: AppColors.textGrey),
                          ),
                        ),
                        Expanded(
                          child: Text(
                            r.value.isEmpty ? '-' : r.value,
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              color: AppColors.textDark,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 20),
        AppButton(
          label: 'Edit Profile',
          icon: Icons.edit_outlined,
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => EditUserProfileScreen(user: user)),
          ),
        ),
        const SizedBox(height: 12),
        AppButton(
          label: 'Logout',
          icon: Icons.logout_rounded,
          outlined: true,
          onPressed: () => _logout(context),
        ),
      ],
    );
  }
}

// ======================================================== EDIT PROFILE
class EditUserProfileScreen extends StatefulWidget {
  final UserModel user;
  const EditUserProfileScreen({super.key, required this.user});

  @override
  State<EditUserProfileScreen> createState() => _EditUserProfileScreenState();
}

class _EditUserProfileScreenState extends State<EditUserProfileScreen> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _name;
  late final TextEditingController _phone;
  late final TextEditingController _address;
  late final TextEditingController _college;
  late final TextEditingController _course;
  late final TextEditingController _experience;
  late final TextEditingController _company;

  late String _gender;
  late String _occupation;
  late String _year;
  DateTime? _dob;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final u = widget.user;
    _name = TextEditingController(text: u.name);
    _phone = TextEditingController(text: u.phone);
    _address = TextEditingController(text: u.address);
    _college = TextEditingController(text: u.college ?? '');
    _course = TextEditingController(text: u.course ?? '');
    _experience = TextEditingController(text: u.experience ?? '');
    _company = TextEditingController(text: u.company ?? '');
    _gender = AppConstants.genders.contains(u.gender)
        ? u.gender
        : AppConstants.genders.first;
    _occupation = AppConstants.occupations.contains(u.occupation)
        ? u.occupation
        : AppConstants.occupations.first;
    _year = AppConstants.studyYears.contains(u.yearOfStudy)
        ? u.yearOfStudy!
        : AppConstants.studyYears.first;
    _dob = u.dob;
  }

  @override
  void dispose() {
    for (final c in [
      _name, _phone, _address, _college, _course, _experience, _company,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  bool get _isStudying => _occupation == AppConstants.occupations.first;

  Future<void> _pickDob() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _dob ?? DateTime(now.year - 20),
      firstDate: DateTime(1950),
      lastDate: now,
    );
    if (picked != null) setState(() => _dob = picked);
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_dob == null) {
      showAppSnackBar(context, 'Please select your date of birth',
          isError: true);
      return;
    }

    setState(() => _saving = true);
    final auth = context.read<AuthProvider>();

    final updated = widget.user.copyWith(
      name: _name.text.trim(),
      phone: _phone.text.trim(),
      address: _address.text.trim(),
      gender: _gender,
      occupation: _occupation,
      dob: _dob,
      college: _isStudying ? _college.text.trim() : '',
      course: _isStudying ? _course.text.trim() : '',
      yearOfStudy: _isStudying ? _year : '',
      experience: _isStudying ? '' : _experience.text.trim(),
      company: _isStudying ? '' : _company.text.trim(),
    );

    final ok = await auth.updateProfile(updated);
    if (!mounted) return;
    setState(() => _saving = false);

    if (ok) {
      showAppSnackBar(context, 'Profile updated');
      Navigator.of(context).pop();
    } else {
      showAppSnackBar(context, auth.error ?? 'Could not update profile',
          isError: true);
    }
  }

  Widget _dropdown(
    String label,
    String value,
    List<String> items,
    ValueChanged<String> onChanged,
  ) {
    return DropdownButtonFormField<String>(
      value: value,
      decoration: InputDecoration(labelText: label),
      items: items
          .map((e) => DropdownMenuItem(value: e, child: Text(e)))
          .toList(),
      onChanged: (v) {
        if (v != null) onChanged(v);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Edit Profile')),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              AppTextField(
                controller: _name,
                label: 'Full Name',
                icon: Icons.person_outline,
                validator: (v) => Validators.required(v, 'Name'),
              ),
              const SizedBox(height: 14),
              TextFormField(
                initialValue: widget.user.email,
                readOnly: true,
                enabled: false,
                decoration: const InputDecoration(
                  labelText: 'Email (cannot be changed)',
                  prefixIcon: Icon(Icons.email_outlined),
                ),
              ),
              const SizedBox(height: 14),
              AppTextField(
                controller: TextEditingController(
                  text: _dob == null
                      ? ''
                      : DateFormat('dd MMM yyyy').format(_dob!),
                ),
                label: 'Date of Birth',
                icon: Icons.cake_outlined,
                readOnly: true,
                onTap: _pickDob,
              ),
              const SizedBox(height: 14),
              AppTextField(
                controller: _phone,
                label: 'Phone Number',
                icon: Icons.phone_outlined,
                keyboardType: TextInputType.phone,
                maxLength: 10,
                digitsOnly: true,
                validator: Validators.phone,
              ),
              const SizedBox(height: 14),
              AppTextField(
                controller: _address,
                label: 'Address',
                icon: Icons.home_outlined,
                maxLines: 2,
                validator: (v) => Validators.required(v, 'Address'),
              ),
              const SizedBox(height: 14),
              _dropdown('Gender', _gender, AppConstants.genders,
                  (v) => setState(() => _gender = v)),
              const SizedBox(height: 14),
              _dropdown('Occupation', _occupation, AppConstants.occupations,
                  (v) => setState(() => _occupation = v)),
              const SizedBox(height: 14),
              if (_isStudying) ...[
                AppTextField(
                  controller: _college,
                  label: 'College Name',
                  icon: Icons.school_outlined,
                  validator: (v) => Validators.required(v, 'College'),
                ),
                const SizedBox(height: 14),
                AppTextField(
                  controller: _course,
                  label: 'Course',
                  icon: Icons.menu_book_outlined,
                  validator: (v) => Validators.required(v, 'Course'),
                ),
                const SizedBox(height: 14),
                _dropdown('Year of Study', _year, AppConstants.studyYears,
                    (v) => setState(() => _year = v)),
              ] else ...[
                AppTextField(
                  controller: _experience,
                  label: 'Experience (e.g. 2 years)',
                  icon: Icons.work_history_outlined,
                  validator: (v) => Validators.required(v, 'Experience'),
                ),
                const SizedBox(height: 14),
                AppTextField(
                  controller: _company,
                  label: 'Company Name',
                  icon: Icons.business_outlined,
                  validator: (v) => Validators.required(v, 'Company'),
                ),
              ],
              const SizedBox(height: 24),
              AppButton(
                label: 'Save Changes',
                isLoading: _saving,
                onPressed: _save,
              ),
            ],
          ),
        ),
      ),
    );
  }
}