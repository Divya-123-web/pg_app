import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/review_model.dart';
import '../services/firestore_service.dart';

class FavouriteProvider extends ChangeNotifier {
  static const int maxCompare = 4;

  final FirestoreService _db = FirestoreService();

  String? _uid;
  Set<String> _favouriteIds = {};
  final Set<String> _compareIds = {};
  final Set<String> _busyIds = {};
  String? _error;
  StreamSubscription<Set<String>>? _sub;

  Set<String> get favouriteIds => _favouriteIds;
  Set<String> get compareIds => _compareIds;
  String? get error => _error;

  bool isFavourite(String pgId) => _favouriteIds.contains(pgId);
  bool isBusy(String pgId) => _busyIds.contains(pgId);

  /// Start listening to this user's favourites (call after login).
  void start(String uid) {
    if (_uid == uid && _sub != null) return;
    _sub?.cancel();
    _uid = uid;
    _sub = _db.streamFavouriteIds(uid).listen(
      (ids) {
        _favouriteIds = ids;
        notifyListeners();
      },
      onError: (_) {
        _error = 'Could not load favourites.';
        notifyListeners();
      },
    );
  }

  /// Heart button: adds or removes a favourite. Returns true on success.
  Future<bool> toggleFavourite(String pgId) async {
    final uid = _uid;
    if (uid == null || _busyIds.contains(pgId)) return false;

    _error = null;
    _busyIds.add(pgId);
    notifyListeners();
    try {
      if (isFavourite(pgId)) {
        await _db.removeFavourite(uid, pgId);
      } else {
        await _db.addFavourite(uid, pgId);
      }
      _busyIds.remove(pgId);
      notifyListeners();
      return true;
    } catch (_) {
      _error = 'Could not update favourites. Please try again.';
      _busyIds.remove(pgId);
      notifyListeners();
      return false;
    }
  }

  // ------------------------------------------------------------- compare

  bool isInCompare(String pgId) => _compareIds.contains(pgId);
  bool get canCompare => _compareIds.length >= 2;

  /// Adds/removes a PG from the compare list.
  /// Returns false when the limit ([maxCompare]) is reached.
  bool toggleCompare(String pgId) {
    if (_compareIds.contains(pgId)) {
      _compareIds.remove(pgId);
      notifyListeners();
      return true;
    }
    if (_compareIds.length >= maxCompare) return false;
    _compareIds.add(pgId);
    notifyListeners();
    return true;
  }

  void clearCompare() {
    _compareIds.clear();
    notifyListeners();
  }

  // ------------------------------------------------------------- reviews

  Stream<List<ReviewModel>> reviewsStream(String pgId) =>
      _db.streamReviews(pgId);

  Future<ReviewModel?> myReview(String pgId, String uid) =>
      _db.getMyReview(pgId, uid);

  /// Saves (or updates) this user's review. Returns true on success.
  Future<bool> submitReview({
    required String pgId,
    required String userId,
    required String userName,
    required double rating,
    required String comment,
  }) async {
    _error = null;
    try {
      await _db.submitReview(
        pgId,
        ReviewModel(
          userId: userId,
          userName: userName,
          rating: rating,
          comment: comment.trim(),
        ),
      );
      return true;
    } catch (_) {
      _error = 'Could not submit your review. Please try again.';
      notifyListeners();
      return false;
    }
  }

  /// Call on logout.
  Future<void> reset() async {
    await _sub?.cancel();
    _sub = null;
    _uid = null;
    _favouriteIds = {};
    _compareIds.clear();
    _busyIds.clear();
    _error = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}