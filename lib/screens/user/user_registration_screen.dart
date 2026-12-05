import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:pg_app/models/user_model.dart';
import 'package:provider/provider.dart';

import '../../core/app_theme.dart';
import '../../core/constants.dart';
import '../../core/validators.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_text_field.dart';
import '../../widgets/state_widgets.dart';
import 'user_dashboard.dart';

class UserRegistrationScreen extends StatefulWidget {
  const UserRegistrationScreen({super.key});

  @override
  State<UserRegistrationScreen> createState() => _UserRegistrationScreenState();
}

class _UserRegistrationScreenState extends State<UserRegistrationScreen> {
  final _formKey = GlobalKey<FormState>();

  final _name = TextEditingController();
  final _dobText = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirmPassword = TextEditingController();
  final _address = TextEditingController();
  final _phone = TextEditingController();
  final _college = TextEditingController();
  final _course = TextEditingController();
  final _experience = TextEditingController();
  final _company = TextEditingController();

  DateTime? _dob;
  String? _gender;
  String? _occupation;
  String? _yearOfStudy;
  bool _submitted = false;

  bool get _isStudying => _occupation == 'Studying';
  bool get _isEmployee => _occupation == 'Employee';

  @override
  void dispose() {
    for (final c in [
      _name,
      _dobText,
      _email,
      _password,
      _confirmPassword,
      _address,
      _phone,
      _college,
      _course,
      _experience,
      _company,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _pickDob() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _dob ?? DateTime(now.year - 20, 1, 1),
      firstDate: DateTime(1950),
      lastDate: DateTime(now.year - 10, now.month, now.day),
      helpText: 'Select your date of birth',
    );
    if (picked != null) {
      setState(() {
        _dob = picked;
        _dobText.text = DateFormat('dd MMM yyyy').format(picked);
      });
    }
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    setState(() => _submitted = true);

    final formOk = _formKey.currentState!.validate();
    final chipsOk = _gender != null &&
        _occupation != null &&
        (!_isStudying || _yearOfStudy != null);
    if (!formOk || !chipsOk) return;

    final auth = context.read<AuthProvider>();
    final ok = await auth.signUp(
      email: _email.text,
      password: _password.text,
      buildProfile: (uid) => UserModel(
        uid: uid,
        role: AppConstants.roleUser,
        name: _name.text.trim(),
        email: _email.text.trim(),
        phone: _phone.text.trim(),
        dob: _dob,
        address: _address.text.trim(),
        gender: _gender!,
        occupation: _occupation!,
        college: _isStudying ? _college.text.trim() : '',
        course: _isStudying ? _course.text.trim() : '',
        yearOfStudy: _isStudying ? _yearOfStudy! : '',
        experience: _isEmployee ? _experience.text.trim() : '',
        company: _isEmployee ? _company.text.trim() : '',
      ),
    );
    if (!mounted) return;

    if (!ok) {
      showAppSnackBar(context, auth.error ?? 'Sign up failed', isError: true);
      return;
    }
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const UserDashboard()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Create your account', style: textTheme.headlineMedium),
                const SizedBox(height: 6),
                Text('Sign up as a User to find your PG.',
                    style: textTheme.bodyLarge
                        ?.copyWith(color: AppColors.textGrey)),
                const SizedBox(height: 24),

                AppTextField(
                  controller: _name,
                  label: 'Full Name',
                  icon: Icons.person_outline,
                  validator: (v) => Validators.required(v, 'Full name'),
                ),
                const SizedBox(height: 16),
                AppTextField(
                  controller: _dobText,
                  label: 'Date of Birth',
                  icon: Icons.cake_outlined,
                  readOnly: true,
                  onTap: _pickDob,
                  validator: (v) =>
                      Validators.required(v, 'Date of birth'),
                  suffix: const Icon(Icons.calendar_month_outlined),
                ),
                const SizedBox(height: 16),
                AppTextField(
                  controller: _email,
                  label: 'Email',
                  icon: Icons.email_outlined,
                  keyboardType: TextInputType.emailAddress,
                  validator: Validators.email,
                ),
                const SizedBox(height: 16),
                AppTextField(
                  controller: _phone,
                  label: 'Phone Number',
                  icon: Icons.phone_outlined,
                  keyboardType: TextInputType.phone,
                  digitsOnly: true,
                  maxLength: 10,
                  validator: Validators.phone,
                ),
                const SizedBox(height: 16),
                AppTextField(
                  controller: _address,
                  label: 'Address',
                  icon: Icons.home_outlined,
                  maxLines: 2,
                  keyboardType: TextInputType.streetAddress,
                  validator: (v) => Validators.required(v, 'Address'),
                ),
                const SizedBox(height: 20),

                _ChoiceSection(
                  title: 'Gender',
                  options: AppConstants.genders,
                  selected: _gender,
                  showError: _submitted && _gender == null,
                  onSelected: (v) => setState(() => _gender = v),
                ),
                const SizedBox(height: 20),
                _ChoiceSection(
                  title: 'Occupation',
                  options: AppConstants.occupations,
                  selected: _occupation,
                  showError: _submitted && _occupation == null,
                  onSelected: (v) => setState(() => _occupation = v),
                ),

                // ----------------------------- conditional: Studying
                if (_isStudying) ...[
                  const SizedBox(height: 20),
                  AppTextField(
                    controller: _college,
                    label: 'College / School Name',
                    icon: Icons.school_outlined,
                    validator: (v) =>
                        Validators.required(v, 'College / school name'),
                  ),
                  const SizedBox(height: 16),
                  AppTextField(
                    controller: _course,
                    label: 'Course / Degree',
                    icon: Icons.menu_book_outlined,
                    validator: (v) =>
                        Validators.required(v, 'Course / degree'),
                  ),
                  const SizedBox(height: 16),
                  _ChoiceSection(
                    title: 'Year of Study',
                    options: AppConstants.studyYears,
                    selected: _yearOfStudy,
                    showError: _submitted && _yearOfStudy == null,
                    onSelected: (v) => setState(() => _yearOfStudy = v),
                  ),
                ],

                // ----------------------------- conditional: Employee
                if (_isEmployee) ...[
                  const SizedBox(height: 20),
                  AppTextField(
                    controller: _experience,
                    label: 'Years of Experience',
                    icon: Icons.work_history_outlined,
                    keyboardType: TextInputType.number,
                    digitsOnly: true,
                    maxLength: 2,
                    validator: (v) =>
                        Validators.required(v, 'Years of experience'),
                  ),
                  const SizedBox(height: 16),
                  AppTextField(
                    controller: _company,
                    label: 'Company Name',
                    icon: Icons.business_outlined,
                    validator: (v) =>
                        Validators.required(v, 'Company name'),
                  ),
                ],

                const SizedBox(height: 20),
                AppTextField(
                  controller: _password,
                  label: 'Password',
                  icon: Icons.lock_outline,
                  isPassword: true,
                  validator: Validators.password,
                ),
                const SizedBox(height: 16),
                AppTextField(
                  controller: _confirmPassword,
                  label: 'Confirm Password',
                  icon: Icons.lock_outline,
                  isPassword: true,
                  textInputAction: TextInputAction.done,
                  validator: (v) =>
                      Validators.confirmPassword(v, _password.text),
                ),
                const SizedBox(height: 28),
                AppButton(
                  label: 'Create Account',
                  isLoading: auth.isLoading,
                  onPressed: _submit,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A title with a row of selectable chips and an optional error message.
class _ChoiceSection extends StatelessWidget {
  final String title;
  final List<String> options;
  final String? selected;
  final bool showError;
  final ValueChanged<String> onSelected;

  const _ChoiceSection({
    required this.title,
    required this.options,
    required this.selected,
    required this.showError,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: options
              .map(
                (o) => ChoiceChip(
                  label: Text(o),
                  selected: selected == o,
                  onSelected: (_) => onSelected(o),
                  selectedColor: AppColors.primary.withValues(alpha: 0.18),
                  labelStyle: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: selected == o
                        ? AppColors.primaryDark
                        : AppColors.textDark,
                  ),
                ),
              )
              .toList(),
        ),
        if (showError)
          Padding(
            padding: const EdgeInsets.only(top: 6, left: 4),
            child: Text(
              'Please select $title',
              style: const TextStyle(color: AppColors.error, fontSize: 12),
            ),
          ),
      ],
    );
  }
}