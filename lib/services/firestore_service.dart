import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:pg_app/models/pg_model.dart';
import 'package:pg_app/models/user_model.dart';

import '../core/constants.dart';
import '../models/review_model.dart';

class FirestoreService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _users =>
      _db.collection(AppConstants.usersCollection);
  CollectionReference<Map<String, dynamic>> get _pgs =>
      _db.collection(AppConstants.pgsCollection);

  // ---------------------------------------------------------------- USERS

  Future<void> saveUser(UserModel user) async {
    await _users.doc(user.uid).set(user.toMap());
  }

  Future<UserModel?> getUser(String uid) async {
    final doc = await _users.doc(uid).get();
    if (!doc.exists || doc.data() == null) return null;
    return UserModel.fromMap(doc.data()!, doc.id);
  }

  Future<void> updateUser(String uid, Map<String, dynamic> data) async {
    await _users.doc(uid).update(data);
  }

  // ------------------------------------------------------------------ PGS

  /// Creates a new PG and returns the saved model (with its new id).
  Future<PgModel> addPg(PgModel pg) async {
    final ref = _pgs.doc();
    await ref.set({
      ...pg.toEditableMap(),
      'favCount': 0,
      'avgRating': 0,
      'ratingCount': 0,
      'createdAt': FieldValue.serverTimestamp(),
    });
    final saved = await ref.get();
    return PgModel.fromMap(saved.data()!, saved.id);
  }

  Future<void> updatePg(String pgId, Map<String, dynamic> data) async {
    await _pgs.doc(pgId).update(data);
  }

  Future<PgModel?> getPg(String pgId) async {
    final doc = await _pgs.doc(pgId).get();
    if (!doc.exists || doc.data() == null) return null;
    return PgModel.fromMap(doc.data()!, doc.id);
  }

  /// The single PG owned by this owner (null if none yet).
  Future<PgModel?> getPgByOwner(String ownerId) async {
    final snap = await _pgs.where('ownerId', isEqualTo: ownerId).limit(1).get();
    if (snap.docs.isEmpty) return null;
    final doc = snap.docs.first;
    return PgModel.fromMap(doc.data(), doc.id);
  }

  /// Live updates of the owner's PG (so the favourite count updates live).
  Stream<PgModel?> streamPgByOwner(String ownerId) {
    return _pgs.where('ownerId', isEqualTo: ownerId).limit(1).snapshots().map(
      (snap) {
        if (snap.docs.isEmpty) return null;
        final doc = snap.docs.first;
        return PgModel.fromMap(doc.data(), doc.id);
      },
    );
  }

  /// Live list of every PG, newest first.
  Stream<List<PgModel>> streamAllPgs() {
    return _pgs.orderBy('createdAt', descending: true).snapshots().map(
          (snap) =>
              snap.docs.map((d) => PgModel.fromMap(d.data(), d.id)).toList(),
        );
  }

  /// The most recently added PG (used by the home-screen widget).
  Future<PgModel?> getLatestPg() async {
    final snap =
        await _pgs.orderBy('createdAt', descending: true).limit(1).get();
    if (snap.docs.isEmpty) return null;
    final doc = snap.docs.first;
    return PgModel.fromMap(doc.data(), doc.id);
  }

  // ----------------------------------------------------------- FAVOURITES

  CollectionReference<Map<String, dynamic>> _favs(String uid) =>
      _users.doc(uid).collection(AppConstants.favouritesSub);

  /// Live set of PG ids this user has favourited.
  Stream<Set<String>> streamFavouriteIds(String uid) {
    return _favs(uid)
        .snapshots()
        .map((snap) => snap.docs.map((d) => d.id).toSet());
  }

  /// Adds a favourite and increases the PG's count by 1 (atomic).
  Future<void> addFavourite(String uid, String pgId) async {
    final batch = _db.batch();
    batch.set(_favs(uid).doc(pgId), {'createdAt': FieldValue.serverTimestamp()});
    batch.update(_pgs.doc(pgId), {'favCount': FieldValue.increment(1)});
    await batch.commit();
  }

  /// Removes a favourite and decreases the PG's count by 1 (atomic).
  Future<void> removeFavourite(String uid, String pgId) async {
    final batch = _db.batch();
    batch.delete(_favs(uid).doc(pgId));
    batch.update(_pgs.doc(pgId), {'favCount': FieldValue.increment(-1)});
    await batch.commit();
  }

  // -------------------------------------------------------------- REVIEWS

  CollectionReference<Map<String, dynamic>> _reviews(String pgId) =>
      _pgs.doc(pgId).collection(AppConstants.reviewsSub);

  Stream<List<ReviewModel>> streamReviews(String pgId) {
    return _reviews(pgId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snap) =>
            snap.docs.map((d) => ReviewModel.fromMap(d.data(), d.id)).toList());
  }

  Future<ReviewModel?> getMyReview(String pgId, String uid) async {
    final doc = await _reviews(pgId).doc(uid).get();
    if (!doc.exists || doc.data() == null) return null;
    return ReviewModel.fromMap(doc.data()!, doc.id);
  }

  /// Saves (or updates) the user's review and recalculates the PG's
  /// average rating inside one transaction.
  Future<void> submitReview(String pgId, ReviewModel review) async {
    final pgRef = _pgs.doc(pgId);
    final reviewRef = _reviews(pgId).doc(review.userId);

    await _db.runTransaction((tx) async {
      final pgSnap = await tx.get(pgRef);
      final oldReviewSnap = await tx.get(reviewRef);

      final data = pgSnap.data() ?? {};
      final oldCount = (data['ratingCount'] as num?)?.toInt() ?? 0;
      final oldAvg = (data['avgRating'] as num?)?.toDouble() ?? 0;
      var sum = oldAvg * oldCount;
      var newCount = oldCount;

      if (oldReviewSnap.exists) {
        final oldRating =
            (oldReviewSnap.data()?['rating'] as num?)?.toDouble() ?? 0;
        sum -= oldRating;
      } else {
        newCount += 1;
      }
      sum += review.rating;
      final newAvg = newCount == 0 ? 0.0 : sum / newCount;

      tx.set(reviewRef, review.toMap());
      tx.update(pgRef, {
        'avgRating': double.parse(newAvg.toStringAsFixed(2)),
        'ratingCount': newCount,
      });
    });
  }
}