import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:pg_app/models/pg_model.dart';
import 'package:pg_app/models/user_model.dart';
import 'package:provider/provider.dart';

import '../../core/app_theme.dart';
import '../../core/constants.dart';
import '../../core/validators.dart';
import '../../providers/auth_provider.dart';
import '../../providers/pg_provider.dart';
import '../../services/location_service.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_text_field.dart';
import '../../widgets/state_widgets.dart';
import 'owner_dashboard.dart';

class OwnerRegistrationScreen extends StatefulWidget {
  const OwnerRegistrationScreen({super.key});

  @override
  State<OwnerRegistrationScreen> createState() =>
      _OwnerRegistrationScreenState();
}

class _OwnerRegistrationScreenState extends State<OwnerRegistrationScreen> {
  static const int _maxPhotos = 8;

  final _formKey = GlobalKey<FormState>();
  final _location = LocationService();

  final _ownerName = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirmPassword = TextEditingController();
  final _pgName = TextEditingController();
  final _pgContact = TextEditingController();
  final _address = TextEditingController();
  final _rentMin = TextEditingController();
  final _rentMax = TextEditingController();

  String? _genderType;
  String? _roomType;
  String? _food;
  final Set<int> _sharing = {};
  final Set<String> _features = {};
  final List<File> _photos = [];

  PlaceResult? _place;
  bool _locating = false;
  bool _busy = false;
  bool _submitted = false;

  @override
  void dispose() {
    for (final c in [
      _ownerName,
      _email,
      _password,
      _confirmPassword,
      _pgName,
      _pgContact,
      _address,
      _rentMin,
      _rentMax,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  // ------------------------------------------------------------ location

  Future<void> _useCurrentLocation() async {
    setState(() => _locating = true);
    try {
      final place = await _location.getCurrentPlace();
      setState(() => _place = place);
    } on LocationException catch (e) {
      if (mounted) showAppSnackBar(context, e.message, isError: true);
    }
    if (mounted) setState(() => _locating = false);
  }

  Future<bool> _findFromAddress({bool silent = false}) async {
    setState(() => _locating = true);
    try {
      final place = await _location.searchPlace(_address.text);
      setState(() => _place = place);
      if (mounted) setState(() => _locating = false);
      return true;
    } on LocationException catch (e) {
      if (mounted && !silent) {
        showAppSnackBar(context, e.message, isError: true);
      }
    }
    if (mounted) setState(() => _locating = false);
    return false;
  }

  // -------------------------------------------------------------- photos

  Future<void> _pickPhotos() async {
    try {
      final picked = await ImagePicker().pickMultiImage(imageQuality: 75);
      if (picked.isEmpty) return;
      setState(() {
        for (final x in picked) {
          if (_photos.length < _maxPhotos) _photos.add(File(x.path));
        }
      });
      if (picked.length + _photos.length > _maxPhotos && mounted) {
        showAppSnackBar(context, 'You can add up to $_maxPhotos photos.');
      }
    } catch (_) {
      if (mounted) {
        showAppSnackBar(context, 'Could not open your photos.', isError: true);
      }
    }
  }

  // -------------------------------------------------------------- submit

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    setState(() => _submitted = true);

    final formOk = _formKey.currentState!.validate();
    final chipsOk = _genderType != null &&
        _roomType != null &&
        _food != null &&
        _sharing.isNotEmpty;
    if (!formOk || !chipsOk) return;

    if (_photos.isEmpty) {
      showAppSnackBar(context, 'Please add at least one PG photo.',
          isError: true);
      return;
    }

    // Make sure we have map coordinates (try the typed address if needed).
    if (_place == null) {
      final found = await _findFromAddress(silent: true);
      if (!found) {
        if (mounted) {
          showAppSnackBar(
            context,
            'Could not find your PG on the map. Tap "Find on map" or "Use my current location".',
            isError: true,
          );
        }
        return;
      }
    }

    setState(() => _busy = true);
    final auth = context.read<AuthProvider>();
    final pgProvider = context.read<PgProvider>();

    // 1) Create the owner account.
    final ok = await auth.signUp(
      email: _email.text,
      password: _password.text,
      buildProfile: (uid) => UserModel(
        uid: uid,
        role: AppConstants.roleOwner,
        name: _ownerName.text.trim(),
        email: _email.text.trim(),
        phone: _pgContact.text.trim(),
        address: _address.text.trim(),
      ),
    );
    if (!mounted) return;
    if (!ok) {
      setState(() => _busy = false);
      showAppSnackBar(context, auth.error ?? 'Sign up failed', isError: true);
      return;
    }

    // 2) Save the PG (photos are uploaded first).
    final uid = auth.user!.uid;
    final sortedSharing = _sharing.toList()..sort();
    final draft = PgModel(
      id: '',
      ownerId: uid,
      name: _pgName.text.trim(),
      contact: _pgContact.text.trim(),
      email: _email.text.trim(),
      address: _address.text.trim(),
      city: _place!.name,
      lat: _place!.lat,
      lng: _place!.lng,
      rentMin: int.parse(_rentMin.text.trim()),
      rentMax: int.parse(_rentMax.text.trim()),
      genderType: _genderType!,
      sharing: sortedSharing,
      roomType: _roomType!,
      food: _food!,
      features: _features.toList(),
      photos: const [],
    );
    final pgSaved = await pgProvider.addPg(draft: draft, photos: _photos);
    if (!mounted) return;

    setState(() => _busy = false);
    if (!pgSaved) {
      showAppSnackBar(
        context,
        'Account created, but your PG was not saved: '
        '${pgProvider.saveError ?? 'unknown error'}. You can add it again from Home.',
        isError: true,
      );
    }

    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const OwnerDashboard()),
      (route) => false,
    );
  }

  // --------------------------------------------------------------- build

  @override
  Widget build(BuildContext context) {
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
                Text('Register your PG', style: textTheme.headlineMedium),
                const SizedBox(height: 6),
                Text('Create your owner account and list your PG.',
                    style: textTheme.bodyLarge
                        ?.copyWith(color: AppColors.textGrey)),

                // ------------------------------------------------ account
                const _SectionTitle('Owner account'),
                AppTextField(
                  controller: _ownerName,
                  label: 'Owner Name',
                  icon: Icons.person_outline,
                  validator: (v) => Validators.required(v, 'Owner name'),
                ),
                const SizedBox(height: 16),
                AppTextField(
                  controller: _email,
                  label: 'Owner Email',
                  icon: Icons.email_outlined,
                  keyboardType: TextInputType.emailAddress,
                  validator: Validators.email,
                ),
                const SizedBox(height: 16),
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
                  validator: (v) =>
                      Validators.confirmPassword(v, _password.text),
                ),

                // ---------------------------------------------- PG details
                const _SectionTitle('PG details'),
                AppTextField(
                  controller: _pgName,
                  label: 'PG Name',
                  icon: Icons.apartment_outlined,
                  validator: (v) => Validators.required(v, 'PG name'),
                ),
                const SizedBox(height: 16),
                AppTextField(
                  controller: _pgContact,
                  label: 'PG Contact Number',
                  icon: Icons.phone_outlined,
                  keyboardType: TextInputType.phone,
                  digitsOnly: true,
                  maxLength: 10,
                  validator: Validators.phone,
                ),

                // ------------------------------------------------ location
                const _SectionTitle('Location'),
                AppTextField(
                  controller: _address,
                  label: 'PG Address',
                  icon: Icons.location_on_outlined,
                  maxLines: 2,
                  keyboardType: TextInputType.streetAddress,
                  onChanged: (_) {
                    if (_place != null) setState(() => _place = null);
                  },
                  validator: (v) => Validators.required(v, 'Address'),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _locating ? null : _findFromAddress,
                        icon: const Icon(Icons.search),
                        label: const Text('Find on map'),
                        style: OutlinedButton.styleFrom(
                            minimumSize: const Size(0, 48)),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _locating ? null : _useCurrentLocation,
                        icon: const Icon(Icons.my_location),
                        label: const Text('Use my location'),
                        style: OutlinedButton.styleFrom(
                            minimumSize: const Size(0, 48)),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                if (_locating)
                  const LinearProgressIndicator(color: AppColors.primary)
                else if (_place != null)
                  Row(
                    children: [
                      const Icon(Icons.check_circle,
                          color: AppColors.primary, size: 18),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          'Map location set: ${_place!.name}',
                          style: textTheme.bodyMedium?.copyWith(
                              color: AppColors.primaryDark,
                              fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                  )
                else
                  Text('Map location not set yet.',
                      style: textTheme.bodySmall),

                // ---------------------------------------------------- rent
                const _SectionTitle('Rent range (per month, Rs.)'),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: AppTextField(
                        controller: _rentMin,
                        label: 'Minimum',
                        icon: Icons.currency_rupee,
                        keyboardType: TextInputType.number,
                        digitsOnly: true,
                        maxLength: 6,
                        validator: (v) =>
                            Validators.amount(v, 'Minimum rent'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: AppTextField(
                        controller: _rentMax,
                        label: 'Maximum',
                        icon: Icons.currency_rupee,
                        keyboardType: TextInputType.number,
                        digitsOnly: true,
                        maxLength: 6,
                        validator: (v) =>
                            Validators.rentMax(v, _rentMin.text),
                      ),
                    ),
                  ],
                ),

                // ---------------------------------------------- preferences
                const _SectionTitle('Type and facilities'),
                _SingleChoice(
                  title: 'Gender Type',
                  options: AppConstants.pgGenderTypes,
                  selected: _genderType,
                  showError: _submitted && _genderType == null,
                  onSelected: (v) => setState(() => _genderType = v),
                ),
                const SizedBox(height: 18),
                _MultiChoice<int>(
                  title: 'Sharing Type (select all that apply)',
                  options: AppConstants.sharingOptions,
                  labelOf: (n) => '$n Sharing',
                  selected: _sharing,
                  showError: _submitted && _sharing.isEmpty,
                  onToggle: (n) => setState(() {
                    _sharing.contains(n) ? _sharing.remove(n) : _sharing.add(n);
                  }),
                ),
                const SizedBox(height: 18),
                _SingleChoice(
                  title: 'Room Type',
                  options: AppConstants.roomTypes,
                  selected: _roomType,
                  showError: _submitted && _roomType == null,
                  onSelected: (v) => setState(() => _roomType = v),
                ),
                const SizedBox(height: 18),
                _SingleChoice(
                  title: 'Food',
                  options: AppConstants.foodOptions,
                  selected: _food,
                  showError: _submitted && _food == null,
                  onSelected: (v) => setState(() => _food = v),
                ),
                const SizedBox(height: 18),
                _MultiChoice<String>(
                  title: 'Features',
                  options: AppConstants.features,
                  labelOf: (s) => s,
                  selected: _features,
                  showError: false,
                  onToggle: (s) => setState(() {
                    _features.contains(s)
                        ? _features.remove(s)
                        : _features.add(s);
                  }),
                ),

                // --------------------------------------------------- photos
                const _SectionTitle('PG photos'),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    for (var i = 0; i < _photos.length; i++)
                      _PhotoTile(
                        file: _photos[i],
                        onRemove: () => setState(() => _photos.removeAt(i)),
                      ),
                    if (_photos.length < _maxPhotos)
                      InkWell(
                        onTap: _pickPhotos,
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          height: 92,
                          width: 92,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: AppColors.primary),
                          ),
                          child: const Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.add_photo_alternate_outlined,
                                  color: AppColors.primary),
                              SizedBox(height: 4),
                              Text('Add',
                                  style: TextStyle(
                                      color: AppColors.primary,
                                      fontWeight: FontWeight.w600)),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 6),
                Text('Add up to $_maxPhotos photos. The first is the cover.',
                    style: textTheme.bodySmall),

                const SizedBox(height: 32),
                AppButton(
                  label: 'Create Account and List PG',
                  isLoading: _busy,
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

// ================================================================ helpers

class _SectionTitle extends StatelessWidget {
  final String text;
  const _SectionTitle(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 28, bottom: 14),
      child: Text(text, style: Theme.of(context).textTheme.titleLarge),
    );
  }
}

class _SingleChoice extends StatelessWidget {
  final String title;
  final List<String> options;
  final String? selected;
  final bool showError;
  final ValueChanged<String> onSelected;

  const _SingleChoice({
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
              .map((o) => ChoiceChip(
                    label: Text(o),
                    selected: selected == o,
                    onSelected: (_) => onSelected(o),
                    selectedColor: AppColors.primary.withValues(alpha: 0.18),
                  ))
              .toList(),
        ),
        if (showError)
          const Padding(
            padding: EdgeInsets.only(top: 6, left: 4),
            child: Text('Please select one',
                style: TextStyle(color: AppColors.error, fontSize: 12)),
          ),
      ],
    );
  }
}

class _MultiChoice<T> extends StatelessWidget {
  final String title;
  final List<T> options;
  final String Function(T) labelOf;
  final Set<T> selected;
  final bool showError;
  final ValueChanged<T> onToggle;

  const _MultiChoice({
    required this.title,
    required this.options,
    required this.labelOf,
    required this.selected,
    required this.showError,
    required this.onToggle,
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
              .map((o) => FilterChip(
                    label: Text(labelOf(o)),
                    selected: selected.contains(o),
                    onSelected: (_) => onToggle(o),
                    selectedColor: AppColors.primary.withValues(alpha: 0.18),
                    checkmarkColor: AppColors.primaryDark,
                  ))
              .toList(),
        ),
        if (showError)
          const Padding(
            padding: EdgeInsets.only(top: 6, left: 4),
            child: Text('Please select at least one',
                style: TextStyle(color: AppColors.error, fontSize: 12)),
          ),
      ],
    );
  }
}

class _PhotoTile extends StatelessWidget {
  final File file;
  final VoidCallback onRemove;
  const _PhotoTile({required this.file, required this.onRemove});

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Image.file(file, height: 92, width: 92, fit: BoxFit.cover),
        ),
        Positioned(
          top: 4,
          right: 4,
          child: InkWell(
            onTap: onRemove,
            child: Container(
              padding: const EdgeInsets.all(3),
              decoration: const BoxDecoration(
                  color: Colors.black54, shape: BoxShape.circle),
              child: const Icon(Icons.close, size: 14, color: Colors.white),
            ),
          ),
        ),
      ],
    );
  }
}