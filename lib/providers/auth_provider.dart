import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/user_model.dart';
import '../services/anti_cheat_service.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';
import '../utils/constants.dart';

/// Holds authentication state, live Firestore user profile, theme mode,
/// and device identity for multi-device anti-cheat.
class AuthProvider extends ChangeNotifier {
  AuthProvider({
    AuthService? authService,
    FirestoreService? firestoreService,
    AntiCheatService? antiCheatService,
  })  : _authService = authService ?? AuthService(),
        _firestoreService = firestoreService ?? FirestoreService(),
        _antiCheatService = antiCheatService ?? AntiCheatService();

  final AuthService _authService;
  final FirestoreService _firestoreService;
  final AntiCheatService _antiCheatService;

  User? _firebaseUser;
  UserModel? _userProfile;
  String? _deviceId;
  bool _isLoading = false;
  bool _isInitialized = false;
  String? _errorMessage;
  ThemeMode _themeMode = ThemeMode.system;

  StreamSubscription<User?>? _authSub;
  StreamSubscription<UserModel?>? _profileSub;

  User? get firebaseUser => _firebaseUser;
  UserModel? get userProfile => _userProfile;
  String get deviceId => _deviceId ?? '';
  bool get isLoading => _isLoading;
  bool get isInitialized => _isInitialized;
  bool get isAuthenticated => _firebaseUser != null;
  String? get errorMessage => _errorMessage;
  ThemeMode get themeMode => _themeMode;

  Future<void> initialize() async {
    _deviceId = await _antiCheatService.getOrCreateDeviceId();
    final prefs = await SharedPreferences.getInstance();
    final savedTheme = prefs.getString(AppConstants.prefThemeMode);
    if (savedTheme == 'dark') {
      _themeMode = ThemeMode.dark;
    } else if (savedTheme == 'light') {
      _themeMode = ThemeMode.light;
    }

    _firebaseUser = _authService.currentUser;
    if (_firebaseUser != null) {
      await _bindUserProfile(_firebaseUser!);
    }

    _authSub = _authService.authStateChanges.listen((user) async {
      _firebaseUser = user;
      if (user != null) {
        await _bindUserProfile(user);
      } else {
        await _profileSub?.cancel();
        _userProfile = null;
      }
      _isInitialized = true;
      notifyListeners();
    });

    _isInitialized = true;
    notifyListeners();
  }

  Future<void> _bindUserProfile(User user) async {
    await _profileSub?.cancel();
    if (_deviceId != null && _deviceId!.isNotEmpty) {
      try {
        await _firestoreService.ensureUserDocument(
          uid: user.uid,
          displayName: user.displayName ?? user.email?.split('@').first ?? 'Scholar',
          email: user.email ?? '',
          deviceId: _deviceId!,
        );
      } catch (_) {
        // Offline persistence will still deliver cached user data below.
      }
    }
    _profileSub = _firestoreService.streamUser(user.uid).listen((profile) {
      _userProfile = profile;
      notifyListeners();
    });
  }

  Future<bool> signUp({
    required String displayName,
    required String email,
    required String password,
  }) async {
    _setLoading(true);
    _errorMessage = null;
    try {
      final devId = _deviceId ?? await _antiCheatService.getOrCreateDeviceId();
      await _authService.signUp(
        displayName: displayName,
        email: email,
        password: password,
        deviceId: devId,
      );
      return true;
    } on AuthFailure catch (e) {
      _errorMessage = e.message;
      return false;
    } catch (e) {
      _errorMessage = 'Sign up failed: $e';
      return false;
    } finally {
      _setLoading(false);
    }
  }

  Future<bool> signIn({
    required String email,
    required String password,
  }) async {
    _setLoading(true);
    _errorMessage = null;
    try {
      final devId = _deviceId ?? await _antiCheatService.getOrCreateDeviceId();
      await _authService.signIn(
        email: email,
        password: password,
        deviceId: devId,
      );
      return true;
    } on AuthFailure catch (e) {
      _errorMessage = e.message;
      return false;
    } catch (e) {
      _errorMessage = 'Login failed: $e';
      return false;
    } finally {
      _setLoading(false);
    }
  }

  Future<void> signOut() async {
    await _profileSub?.cancel();
    _userProfile = null;
    await _authService.signOut();
    notifyListeners();
  }

  Future<void> updateDailyGoal(int minutes) async {
    final uid = _firebaseUser?.uid;
    if (uid == null) return;
    await _firestoreService.updateDailyGoal(uid: uid, minutes: minutes);
  }

  Future<void> toggleThemeMode() async {
    _themeMode =
        _themeMode == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      AppConstants.prefThemeMode,
      _themeMode == ThemeMode.dark ? 'dark' : 'light',
    );
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }

  @override
  void dispose() {
    _authSub?.cancel();
    _profileSub?.cancel();
    super.dispose();
  }
}
