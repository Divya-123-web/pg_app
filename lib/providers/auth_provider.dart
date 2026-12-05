import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:pg_app/models/user_model.dart';

import '../services/auth_service.dart';
import '../services/firestore_service.dart';
import '../services/notification_service.dart';

class AuthProvider extends ChangeNotifier {
  final AuthService _auth = AuthService();
  final FirestoreService _db = FirestoreService();

  UserModel? _user;
  bool _loading = false;
  String? _error;
  String? _selectedRole; // chosen on the Role Selection screen

  UserModel? get user => _user;
  bool get isLoading => _loading;
  String? get error => _error;
  String? get selectedRole => _selectedRole;
  bool get isLoggedIn => _user != null;
  bool get isOwner => _user?.isOwner ?? false;

  void selectRole(String role) {
    _selectedRole = role;
    notifyListeners();
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }

  void _setLoading(bool value) {
    _loading = value;
    notifyListeners();
  }

  /// Called by the Splash screen. If a Firebase session already exists,
  /// loads the saved profile so the app opens on the right dashboard.
  Future<void> loadCurrentUser() async {
    final firebaseUser = _auth.currentUser;
    if (firebaseUser == null) return;
    try {
      final profile = await _db.getUser(firebaseUser.uid);
      if (profile == null) {
        await _auth.signOut();
        return;
      }
      _user = profile;
      _afterLogin();
      notifyListeners();
    } catch (_) {
      // Offline or database problem: keep the user signed out for now.
    }
  }

  /// Creates the account, then saves the profile in Firestore.
  /// [buildProfile] receives the new uid and returns the profile to save.
  Future<bool> signUp({
    required String email,
    required String password,
    required UserModel Function(String uid) buildProfile,
  }) async {
    _error = null;
    _setLoading(true);
    try {
      final firebaseUser =
          await _auth.signUp(email: email, password: password);
      try {
        final profile = buildProfile(firebaseUser.uid);
        await _db.saveUser(profile);
        _user = profile;
      } catch (_) {
        // Do not leave an account without a profile behind.
        await firebaseUser.delete();
        throw const AuthException(
            'Could not save your details. Please try again.');
      }
      _afterLogin();
      _setLoading(false);
      return true;
    } on AuthException catch (e) {
      _error = e.message;
    } catch (_) {
      _error = 'Something went wrong. Please try again.';
    }
    _setLoading(false);
    return false;
  }

  /// Signs in and checks that the account matches the selected role.
  Future<bool> signIn({
    required String email,
    required String password,
    required String role,
  }) async {
    _error = null;
    _setLoading(true);
    try {
      final firebaseUser =
          await _auth.signIn(email: email, password: password);
      final profile = await _db.getUser(firebaseUser.uid);

      if (profile == null) {
        await _auth.signOut();
        throw const AuthException('Account details not found.');
      }
      if (profile.role != role) {
        await _auth.signOut();
        throw AuthException(
          profile.isOwner
              ? 'This account is registered as a PG Owner. Please choose PG Owner.'
              : 'This account is registered as a User. Please choose User.',
        );
      }

      _user = profile;
      _afterLogin();
      _setLoading(false);
      return true;
    } on AuthException catch (e) {
      _error = e.message;
    } catch (_) {
      _error = 'Something went wrong. Please check your internet.';
    }
    _setLoading(false);
    return false;
  }

  /// Saves edited profile details (role and email cannot be changed here).
  Future<bool> updateProfile(UserModel updated) async {
    _error = null;
    _setLoading(true);
    try {
      await _db.updateUser(updated.uid, {
        'name': updated.name,
        'phone': updated.phone,
        'dob': updated.dob == null ? null : Timestamp.fromDate(updated.dob!),
        'address': updated.address,
        'gender': updated.gender,
        'occupation': updated.occupation,
        'college': updated.college,
        'course': updated.course,
        'yearOfStudy': updated.yearOfStudy,
        'experience': updated.experience,
        'company': updated.company,
      });
      _user = updated;
      _setLoading(false);
      return true;
    } catch (_) {
      _error = 'Could not update your profile. Please try again.';
      _setLoading(false);
      return false;
    }
  }

  Future<void> signOut() async {
    try {
      await NotificationService.instance.unsubscribeFromAllUsers();
    } catch (_) {}
    await _auth.signOut();
    _user = null;
    _error = null;
    _selectedRole = null;
    notifyListeners();
  }

  /// Everyone who logs in receives the "new PG" push notifications.
  void _afterLogin() {
    NotificationService.instance
        .subscribeToAllUsers()
        .catchError((_) {}); // never block login because of a push problem
  }
}