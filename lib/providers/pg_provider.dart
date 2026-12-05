import 'dart:async';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:pg_app/models/pg_model.dart';

import '../core/constants.dart';
import '../services/firestore_service.dart';
import '../services/location_service.dart';
import '../services/push_sender.dart';
import '../services/storage_service.dart';
import '../services/widget_service.dart';

/// Filters used on the All PG screen.
class PgFilters {
  final String? genderType; // Boys / Girls / Unisex
  final String? roomType; // AC / Non-AC
  final String? food; // With Food / Without Food
  final int? sharing; // 1, 2, 3, 4
  final RangeValues rent;

  static const RangeValues defaultRent =
      RangeValues(AppConstants.rentFilterMin, AppConstants.rentFilterMax);

  const PgFilters({
    this.genderType,
    this.roomType,
    this.food,
    this.sharing,
    this.rent = defaultRent,
  });

  bool get isRentActive =>
      rent.start != defaultRent.start || rent.end != defaultRent.end;

  bool get isActive =>
      genderType != null ||
      roomType != null ||
      food != null ||
      sharing != null ||
      isRentActive;

  bool matches(PgModel pg) {
    if (genderType != null && pg.genderType != genderType) return false;
    if (roomType != null && pg.roomType != roomType) return false;
    if (food != null && pg.food != food) return false;
    if (sharing != null && !pg.sharing.contains(sharing)) return false;
    if (isRentActive) {
      // Keep the PG if its rent range overlaps the chosen range.
      if (pg.rentMax < rent.start || pg.rentMin > rent.end) return false;
    }
    return true;
  }
}

class PgProvider extends ChangeNotifier {
  static const double nearbyRadiusKm = 10;

  final FirestoreService _db = FirestoreService();
  final StorageService _storage = StorageService();
  final LocationService _location = LocationService();
  final WidgetService _widget = WidgetService();

  // ------------------------------------------------------------ all PGs
  List<PgModel> _allPgs = [];
  bool _pgsLoading = true;
  String? _pgsError;
  StreamSubscription<List<PgModel>>? _pgsSub;

  List<PgModel> get allPgs => _allPgs;
  bool get pgsLoading => _pgsLoading;
  String? get pgsError => _pgsError;

  /// Starts the live PG list (safe to call more than once).
  void startListening() {
    if (_pgsSub != null) return;
    _pgsLoading = true;
    _pgsError = null;
    _pgsSub = _db.streamAllPgs().listen(
      (pgs) {
        _allPgs = pgs;
        _pgsLoading = false;
        _pgsError = null;
        notifyListeners();
        _widget.refresh(latestPg: pgs.isEmpty ? null : pgs.first);
      },
      onError: (_) {
        _pgsLoading = false;
        _pgsError = 'Could not load PG hostels. Check your internet.';
        notifyListeners();
      },
    );
  }

  Future<void> refreshListening() async {
    await _pgsSub?.cancel();
    _pgsSub = null;
    startListening();
  }

  // ------------------------------------------------------------ location
  PlaceResult? _place;
  bool _locationLoading = false;
  String? _locationError;
  bool _locationNeedsSettings = false;

  PlaceResult? get place => _place;
  bool get locationLoading => _locationLoading;
  String? get locationError => _locationError;
  bool get locationNeedsSettings => _locationNeedsSettings;

  /// Detects the phone's current location.
  Future<void> detectLocation() async {
    _locationLoading = true;
    _locationError = null;
    _locationNeedsSettings = false;
    notifyListeners();
    try {
      _place = await _location.getCurrentPlace();
    } on LocationException catch (e) {
      _locationError = e.message;
      _locationNeedsSettings = e.openSettings;
    } catch (_) {
      _locationError = 'Could not get your location.';
    }
    _locationLoading = false;
    notifyListeners();
  }

  /// "Change Location": search another area and view PGs there.
  Future<bool> changeLocation(String query) async {
    _locationLoading = true;
    _locationError = null;
    _locationNeedsSettings = false;
    notifyListeners();
    try {
      _place = await _location.searchPlace(query);
      _locationLoading = false;
      notifyListeners();
      return true;
    } on LocationException catch (e) {
      _locationError = e.message;
    } catch (_) {
      _locationError = 'Place not found.';
    }
    _locationLoading = false;
    notifyListeners();
    return false;
  }

  Future<void> openLocationSettings() => _location.openSettings();

  /// PGs within [nearbyRadiusKm] of the chosen place, nearest first.
  List<PgModel> get nearbyPgs {
    final p = _place;
    if (p == null) return [];
    final list = _allPgs.where((pg) {
      if (pg.lat == 0 && pg.lng == 0) return false;
      return distanceTo(pg) <= nearbyRadiusKm;
    }).toList();
    list.sort((a, b) => distanceTo(a).compareTo(distanceTo(b)));
    return list;
  }

  /// Distance in km from the chosen place (0 if no place yet).
  double distanceTo(PgModel pg) {
    final p = _place;
    if (p == null) return 0;
    return _location.distanceKm(p.lat, p.lng, pg.lat, pg.lng);
  }

  // ------------------------------------------------- search and filters
  String _searchQuery = '';
  PgFilters _filters = const PgFilters();

  String get searchQuery => _searchQuery;
  PgFilters get filters => _filters;

  void setSearchQuery(String value) {
    _searchQuery = value;
    notifyListeners();
  }

  void setFilters(PgFilters value) {
    _filters = value;
    notifyListeners();
  }

  void clearFilters() {
    _filters = const PgFilters();
    _searchQuery = '';
    notifyListeners();
  }

  /// All PGs after search + filters (All PG tab).
  List<PgModel> get filteredPgs => _allPgs
      .where((pg) => pg.matchesQuery(_searchQuery) && _filters.matches(pg))
      .toList();

  PgModel? findById(String id) {
    for (final pg in _allPgs) {
      if (pg.id == id) return pg;
    }
    return null;
  }

  // ----------------------------------------------------------- owner side
  PgModel? _ownerPg;
  bool _ownerLoading = true;
  bool _saving = false;
  String? _saveError;
  StreamSubscription<PgModel?>? _ownerSub;

  PgModel? get ownerPg => _ownerPg;
  bool get ownerLoading => _ownerLoading;
  bool get isSaving => _saving;
  String? get saveError => _saveError;

  /// Live updates of the owner's own PG (including the favourite count).
  void listenOwnerPg(String ownerId) {
    _ownerSub?.cancel();
    _ownerLoading = true;
    notifyListeners();
    _ownerSub = _db.streamPgByOwner(ownerId).listen(
      (pg) {
        _ownerPg = pg;
        _ownerLoading = false;
        notifyListeners();
      },
      onError: (_) {
        _ownerLoading = false;
        notifyListeners();
      },
    );
  }

  /// Uploads photos, then saves the new PG. Returns true on success.
  Future<bool> addPg({
    required PgModel draft,
    required List<File> photos,
  }) async {
    _saveError = null;
    _saving = true;
    notifyListeners();
    try {
      final urls = await _storage.uploadPgPhotos(
        ownerId: draft.ownerId,
        files: photos,
      );
      final toSave = PgModel.fromMap(
        {...draft.toEditableMap(), 'photos': urls},
        '',
      );
      await _db.addPg(toSave);
      _saving = false;
      notifyListeners();

      // PG is saved. Send the push in the background; a failure here
      // must never turn a successful save into an error.
      unawaited(_sendNewPgPush(draft));
      return true;
    } on StorageException catch (e) {
      _saveError = e.message;
    } catch (_) {
      _saveError = 'Could not save your PG. Please try again.';
    }
    _saving = false;
    notifyListeners();
    return false;
  }

  /// Finds the saved PG's id, then sends the "new PG" push to all users.
  Future<void> _sendNewPgPush(PgModel draft) async {
    try {
      final snap = await FirebaseFirestore.instance
          .collection('pgs')
          .where('ownerId', isEqualTo: draft.ownerId)
          .limit(1)
          .get();
      if (snap.docs.isEmpty) {
        debugPrint('Push skipped: saved PG not found.');
        return;
      }
      final ok = await PushSender.instance.sendNewPg(
        pgId: snap.docs.first.id,
        pgName: draft.name,
        rentText: 'Rs. ${draft.rentMin} - ${draft.rentMax}',
      );
      debugPrint(ok ? 'New PG push sent.' : 'New PG push failed.');
    } catch (e) {
      debugPrint('New PG push error: $e');
    }
  }

  /// Saves edits. [updated.photos] must already exclude removed photos;
  /// [newPhotos] are uploaded and added to the end.
  Future<bool> editPg({
    required PgModel updated,
    List<File> newPhotos = const [],
  }) async {
    _saveError = null;
    _saving = true;
    notifyListeners();
    try {
      final urls = [...updated.photos];
      if (newPhotos.isNotEmpty) {
        urls.addAll(await _storage.uploadPgPhotos(
          ownerId: updated.ownerId,
          files: newPhotos,
        ));
      }
      await _db.updatePg(updated.id, {
        ...updated.toEditableMap(),
        'photos': urls,
      });
      _saving = false;
      notifyListeners();
      return true;
    } on StorageException catch (e) {
      _saveError = e.message;
    } catch (_) {
      _saveError = 'Could not update your PG. Please try again.';
    }
    _saving = false;
    notifyListeners();
    return false;
  }

  /// Call on logout so the next person starts clean.
  Future<void> reset() async {
    await _pgsSub?.cancel();
    await _ownerSub?.cancel();
    _pgsSub = null;
    _ownerSub = null;
    _allPgs = [];
    _ownerPg = null;
    _place = null;
    _searchQuery = '';
    _filters = const PgFilters();
    _pgsLoading = true;
    _ownerLoading = true;
    notifyListeners();
  }

  @override
  void dispose() {
    _pgsSub?.cancel();
    _ownerSub?.cancel();
    super.dispose();
  }
}