import 'dart:io';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../core/app_theme.dart';
import '../../core/constants.dart';
import '../../models/pg_model.dart';
import '../../providers/pg_provider.dart';
import '../../services/location_service.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_text_field.dart';
import '../../widgets/state_widgets.dart';

class EditPgScreen extends StatefulWidget {
  /// null = add a new PG, not null = edit this PG.
  final PgModel? pg;
  const EditPgScreen({super.key, this.pg});

  @override
  State<EditPgScreen> createState() => _EditPgScreenState();
}

class _EditPgScreenState extends State<EditPgScreen> {
  final _formKey = GlobalKey<FormState>();
  final _picker = ImagePicker();
  final _location = LocationService();

  late final TextEditingController _name;
  late final TextEditingController _contact;
  late final TextEditingController _address;
  late final TextEditingController _rentMin;
  late final TextEditingController _rentMax;

  late String _genderType;
  late String _roomType;
  late String _food;
  late Set<int> _sharing;
  late Set<String> _features;

  double? _lat;
  double? _lng;
  String _city = '';

  final List<File> _newPhotos = [];
  late List<String> _existingPhotos;

  bool _locating = false;
  bool _saving = false;

  bool get _isEdit => widget.pg != null;

  @override
  void initState() {
    super.initState();
    final p = widget.pg;
    _name = TextEditingController(text: p?.name ?? '');
    _contact = TextEditingController(text: p?.contact ?? '');
    _address = TextEditingController(text: p?.address ?? '');
    _rentMin = TextEditingController(text: p == null ? '' : '${p.rentMin}');
    _rentMax = TextEditingController(text: p == null ? '' : '${p.rentMax}');

    _genderType =
        (p != null && AppConstants.pgGenderTypes.contains(p.genderType))
            ? p.genderType
            : AppConstants.pgGenderTypes.first;
    _roomType = (p != null && AppConstants.roomTypes.contains(p.roomType))
        ? p.roomType
        : AppConstants.roomTypes.first;
    _food = (p != null && AppConstants.foodOptions.contains(p.food))
        ? p.food
        : AppConstants.foodOptions.first;
    _sharing = {...?p?.sharing};
    _features = {...?p?.features};
    _lat = p?.lat;
    _lng = p?.lng;
    _city = p?.city ?? '';
    _existingPhotos = [...?p?.photos];
  }

  @override
  void dispose() {
    for (final c in [_name, _contact, _address, _rentMin, _rentMax]) {
      c.dispose();
    }
    super.dispose();
  }

  // ------------------------------------------------------ simple checks
  String? _required(String? v, String field) =>
      (v == null || v.trim().isEmpty) ? '$field is required' : null;

  String? _phoneCheck(String? v) {
    final t = (v ?? '').trim();
    if (t.isEmpty) return 'Contact number is required';
    if (!RegExp(r'^\d{10}$').hasMatch(t)) return 'Enter a 10-digit number';
    return null;
  }

  String? _rentMinCheck(String? v) {
    final n = int.tryParse((v ?? '').trim());
    if (n == null || n <= 0) return 'Enter a valid amount';
    return null;
  }

  String? _rentMaxCheck(String? v) {
    final max = int.tryParse((v ?? '').trim());
    final min = int.tryParse(_rentMin.text.trim());
    if (max == null || max <= 0) return 'Enter a valid amount';
    if (min != null && max < min) return 'Must be at least the minimum';
    return null;
  }

  // -------------------------------------------------------------- photos
  Future<void> _pickPhotos() async {
    try {
      final picked = await _picker.pickMultiImage(imageQuality: 80);
      if (picked.isEmpty) return;
      setState(() => _newPhotos.addAll(picked.map((x) => File(x.path))));
    } catch (e) {
      if (!mounted) return;
      showAppSnackBar(context, 'Could not pick photos.', isError: true);
    }
  }

  // ------------------------------------------------------------ location
  Future<void> _useCurrentLocation() async {
    setState(() => _locating = true);
    try {
      final place = await _location.getCurrentPlace();
      if (!mounted) return;
      setState(() {
        _lat = place.lat;
        _lng = place.lng;
      });
      showAppSnackBar(context, 'Location set from your current position');
    } on LocationException catch (e) {
      if (!mounted) return;
      showAppSnackBar(context, e.message, isError: true);
    } catch (_) {
      if (!mounted) return;
      showAppSnackBar(context, 'Could not get your location.', isError: true);
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  Future<void> _locateFromAddress() async {
    final text = _address.text.trim();
    if (text.isEmpty) {
      showAppSnackBar(context, 'Type the address first', isError: true);
      return;
    }
    setState(() => _locating = true);
    try {
      final place = await _location.searchPlace(text);
      if (!mounted) return;
      setState(() {
        _lat = place.lat;
        _lng = place.lng;
      });
      showAppSnackBar(context, 'Location found for this address');
    } on LocationException catch (e) {
      if (!mounted) return;
      showAppSnackBar(context, e.message, isError: true);
    } catch (_) {
      if (!mounted) return;
      showAppSnackBar(context, 'Could not find that address.', isError: true);
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  // ---------------------------------------------------------------- save
  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    if (_sharing.isEmpty) {
      showAppSnackBar(context, 'Select at least one sharing type',
          isError: true);
      return;
    }
    if (_lat == null || _lng == null) {
      showAppSnackBar(context, 'Please set the PG location first',
          isError: true);
      return;
    }
    if (_existingPhotos.isEmpty && _newPhotos.isEmpty) {
      showAppSnackBar(context, 'Add at least one photo', isError: true);
      return;
    }

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      showAppSnackBar(context, 'Please sign in again', isError: true);
      return;
    }

    setState(() => _saving = true);
    final pgs = context.read<PgProvider>();
    final sharingList = _sharing.toList()..sort();
    final rentMin = int.parse(_rentMin.text.trim());
    final rentMax = int.parse(_rentMax.text.trim());

    bool ok;
    if (_isEdit) {
      final updated = widget.pg!.copyWith(
        name: _name.text.trim(),
        contact: _contact.text.trim(),
        address: _address.text.trim(),
        city: _city,
        lat: _lat,
        lng: _lng,
        rentMin: rentMin,
        rentMax: rentMax,
        genderType: _genderType,
        sharing: sharingList,
        roomType: _roomType,
        food: _food,
        features: _features.toList(),
        photos: _existingPhotos,
      );
      ok = await pgs.editPg(updated: updated, newPhotos: _newPhotos);
    } else {
      final draft = PgModel(
        id: '',
        ownerId: user.uid,
        name: _name.text.trim(),
        contact: _contact.text.trim(),
        email: user.email ?? '',
        address: _address.text.trim(),
        city: _city,
        lat: _lat!,
        lng: _lng!,
        rentMin: rentMin,
        rentMax: rentMax,
        genderType: _genderType,
        sharing: sharingList,
        roomType: _roomType,
        food: _food,
        features: _features.toList(),
        photos: const [],
      );
      ok = await pgs.addPg(draft: draft, photos: _newPhotos);
    }

    if (!mounted) return;
    setState(() => _saving = false);

    if (ok) {
      showAppSnackBar(context, _isEdit ? 'PG updated' : 'PG added');
      Navigator.of(context).pop();
    } else {
      showAppSnackBar(
        context,
        pgs.saveError ?? 'Could not save the PG. Please try again.',
        isError: true,
      );
    }
  }

  // ------------------------------------------------------------- widgets
  Widget _dropdown(String label, String value, List<String> items,
      ValueChanged<String> onChanged) {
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

  Widget _heading(String text) => Padding(
        padding: const EdgeInsets.only(top: 20, bottom: 8),
        child: Text(text, style: Theme.of(context).textTheme.titleMedium),
      );

  Widget _thumb(Widget image, VoidCallback onRemove) {
    return Container(
      width: 96,
      margin: const EdgeInsets.only(right: 10),
      child: Stack(
        fit: StackFit.expand,
        children: [
          ClipRRect(borderRadius: BorderRadius.circular(12), child: image),
          Positioned(
            top: 2,
            right: 2,
            child: InkWell(
              onTap: onRemove,
              child: const CircleAvatar(
                radius: 12,
                backgroundColor: Colors.black54,
                child: Icon(Icons.close, size: 14, color: Colors.white),
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_isEdit ? 'Edit PG' : 'Add PG')),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              AppTextField(
                controller: _name,
                label: 'PG Name',
                icon: Icons.apartment_outlined,
                validator: (v) => _required(v, 'PG name'),
              ),
              const SizedBox(height: 14),
              AppTextField(
                controller: _contact,
                label: 'Contact Number',
                icon: Icons.phone_outlined,
                keyboardType: TextInputType.phone,
                maxLength: 10,
                digitsOnly: true,
                validator: _phoneCheck,
              ),
              const SizedBox(height: 14),
              AppTextField(
                controller: _address,
                label: 'Full Address',
                icon: Icons.home_outlined,
                maxLines: 2,
                validator: (v) => _required(v, 'Address'),
              ),

              // ------------------------------------------------ location
              _heading('PG Location'),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            _lat == null
                                ? Icons.location_off_outlined
                                : Icons.location_on,
                            color: _lat == null
                                ? AppColors.textGrey
                                : AppColors.primary,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              _lat == null
                                  ? 'Location not set yet'
                                  : 'Set: ${_lat!.toStringAsFixed(5)}, '
                                      '${_lng!.toStringAsFixed(5)}',
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: _locating ? null : _locateFromAddress,
                              icon: const Icon(Icons.search),
                              label: const Text('From address'),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: _locating ? null : _useCurrentLocation,
                              icon: _locating
                                  ? const SizedBox(
                                      width: 16,
                                      height: 16,
                                      child: CircularProgressIndicator(
                                          strokeWidth: 2),
                                    )
                                  : const Icon(Icons.my_location),
                              label: const Text('I am here'),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),

              // ---------------------------------------------------- rent
              _heading('Rent Range (per month)'),
              Row(
                children: [
                  Expanded(
                    child: AppTextField(
                      controller: _rentMin,
                      label: 'Min (Rs.)',
                      icon: Icons.currency_rupee,
                      keyboardType: TextInputType.number,
                      digitsOnly: true,
                      validator: _rentMinCheck,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: AppTextField(
                      controller: _rentMax,
                      label: 'Max (Rs.)',
                      icon: Icons.currency_rupee,
                      keyboardType: TextInputType.number,
                      digitsOnly: true,
                      validator: _rentMaxCheck,
                    ),
                  ),
                ],
              ),

              // -------------------------------------------------- types
              _heading('PG Type'),
              _dropdown('Gender Type', _genderType, AppConstants.pgGenderTypes,
                  (v) => setState(() => _genderType = v)),
              const SizedBox(height: 14),
              _dropdown('AC / Non-AC', _roomType, AppConstants.roomTypes,
                  (v) => setState(() => _roomType = v)),
              const SizedBox(height: 14),
              _dropdown('Food', _food, AppConstants.foodOptions,
                  (v) => setState(() => _food = v)),

              _heading('Sharing Type (select all that apply)'),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: AppConstants.sharingOptions
                    .map(
                      (n) => FilterChip(
                        label: Text('$n Sharing'),
                        selected: _sharing.contains(n),
                        selectedColor:
                            AppColors.primary.withValues(alpha: 0.18),
                        onSelected: (on) => setState(() {
                          on ? _sharing.add(n) : _sharing.remove(n);
                        }),
                      ),
                    )
                    .toList(),
              ),

              _heading('Features'),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: AppConstants.features
                    .map(
                      (f) => FilterChip(
                        label: Text(f),
                        selected: _features.contains(f),
                        selectedColor:
                            AppColors.primary.withValues(alpha: 0.18),
                        onSelected: (on) => setState(() {
                          on ? _features.add(f) : _features.remove(f);
                        }),
                      ),
                    )
                    .toList(),
              ),

              // ------------------------------------------------- photos
              _heading('Photos'),
              SizedBox(
                height: 96,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: [
                    InkWell(
                      onTap: _pickPhotos,
                      child: Container(
                        width: 96,
                        margin: const EdgeInsets.only(right: 10),
                        decoration: BoxDecoration(
                          border: Border.all(color: AppColors.primary),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(Icons.add_a_photo_outlined,
                            color: AppColors.primary, size: 30),
                      ),
                    ),
                    for (int i = 0; i < _existingPhotos.length; i++)
                      _thumb(
                        Image.network(_existingPhotos[i], fit: BoxFit.cover),
                        () => setState(() => _existingPhotos.removeAt(i)),
                      ),
                    for (int i = 0; i < _newPhotos.length; i++)
                      _thumb(
                        Image.file(_newPhotos[i], fit: BoxFit.cover),
                        () => setState(() => _newPhotos.removeAt(i)),
                      ),
                  ],
                ),
              ),

              const SizedBox(height: 28),
              AppButton(
                label: _isEdit ? 'Save Changes' : 'Add PG',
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