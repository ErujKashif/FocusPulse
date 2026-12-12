import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/anti_cheat_service.dart';
import '../services/firestore_service.dart';
import '../utils/constants.dart';

enum FocusTimerStatus {
  idle,
  running,
  paused,
  completed,
}

/// Focus Timer state machine enforcing all 5 anti-cheat protections:
/// 1. Unique UUID per session + Firestore transaction preventing repeated XP
/// 2. Monotonic Dart Stopwatch + server timestamp verification
/// 3. WidgetsBindingObserver pausing timer if backgrounded > 10 seconds
/// 4. SharedPreferences snapshot recovery across app restarts without auto-complete
/// 5. Multi-device lock via `users/{uid}.activeDeviceId`
class TimerProvider extends ChangeNotifier with WidgetsBindingObserver {
  TimerProvider({
    AntiCheatService? antiCheatService,
    FirestoreService? firestoreService,
  })  : _antiCheatService = antiCheatService ?? AntiCheatService(),
        _firestoreService = firestoreService ?? FirestoreService() {
    WidgetsBinding.instance.addObserver(this);
  }

  final AntiCheatService _antiCheatService;
  final FirestoreService _firestoreService;

  final Stopwatch _stopwatch = Stopwatch();
  Timer? _ticker;

  String? _ownerUid;
  String? _deviceId;
  String? _remoteActiveDeviceId;
  String _sessionId = '';

  int _selectedMinutes = AppConstants.timerPresetsMinutes.first;
  int _persistedElapsedSeconds = 0;
  FocusTimerStatus _status = FocusTimerStatus.idle;

  DateTime? _backgroundEnteredAt;
  String? _shieldWarningMessage;
  String? _errorMessage;
  int? _lastEarnedXp;
  bool _isSubmitting = false;
  bool _soundEnabled = true;

  bool get soundEnabled => _soundEnabled;
  void toggleSound() {
    _soundEnabled = !_soundEnabled;
    notifyListeners();
  }

  int get selectedMinutes => _selectedMinutes;
  int get targetSeconds => _selectedMinutes * 60;
  int get elapsedSeconds {
    final total = _persistedElapsedSeconds + _stopwatch.elapsed.inSeconds;
    return total.clamp(0, targetSeconds);
  }

  int get remainingSeconds => (targetSeconds - elapsedSeconds).clamp(0, targetSeconds);
  double get progress =>
      targetSeconds == 0 ? 0.0 : (elapsedSeconds / targetSeconds).clamp(0.0, 1.0);
  FocusTimerStatus get status => _status;
  String? get shieldWarningMessage => _shieldWarningMessage;
  String? get errorMessage => _errorMessage;
  int? get lastEarnedXp => _lastEarnedXp;
  bool get isSubmitting => _isSubmitting;
  String get sessionId => _sessionId;

  bool get isMultiDeviceBlocked =>
      _remoteActiveDeviceId != null &&
      _remoteActiveDeviceId!.isNotEmpty &&
      _deviceId != null &&
      _deviceId!.isNotEmpty &&
      _remoteActiveDeviceId != _deviceId;

  String get formattedRemaining {
    final rem = remainingSeconds;
    final mins = (rem ~/ 60).toString().padLeft(2, '0');
    final secs = (rem % 60).toString().padLeft(2, '0');
    return '$mins:$secs';
  }

  /// Binds the timer to the currently authenticated user & restores any
  /// interrupted snapshot safely.
  Future<void> syncAuthContext({
    required String? uid,
    required String deviceId,
    required String? remoteActiveDeviceId,
  }) async {
    _deviceId = deviceId;
    _remoteActiveDeviceId = remoteActiveDeviceId;

    if (uid == null) {
      _resetInternal(clearSaved: false);
      _ownerUid = null;
      notifyListeners();
      return;
    }

    if (_ownerUid != uid) {
      _ownerUid = uid;
      final snapshot = await _antiCheatService.loadTimerSnapshot(uid);
      if (snapshot != null) {
        _sessionId = snapshot.sessionId;
        _selectedMinutes = (snapshot.targetSeconds / 60).round();
        _persistedElapsedSeconds = snapshot.elapsedSeconds;
        _stopwatch.reset();
        _status = FocusTimerStatus.paused;
        if (snapshot.wasRunning) {
          _shieldWarningMessage =
              'Session safely restored and paused after app restart.';
        }
      } else {
        _resetInternal(clearSaved: false);
      }
      notifyListeners();
    } else if (isMultiDeviceBlocked && _status == FocusTimerStatus.running) {
      await pause(
        reason:
            'Focus Shield: Another device became active. Timer paused to prevent multi-device exploits.',
      );
    } else {
      notifyListeners();
    }
  }

  void selectPreset(int minutes) {
    if (_status == FocusTimerStatus.running ||
        _status == FocusTimerStatus.paused) {
      return;
    }
    _selectedMinutes = minutes;
    _persistedElapsedSeconds = 0;
    _stopwatch.reset();
    _status = FocusTimerStatus.idle;
    _shieldWarningMessage = null;
    _errorMessage = null;
    _lastEarnedXp = null;
    notifyListeners();
  }

  Future<void> start() async {
    _ownerUid ??= FirebaseAuth.instance.currentUser?.uid;
    if (_ownerUid == null) {
      _errorMessage = 'Please sign in to start a verified focus session.';
      notifyListeners();
      return;
    }

    if (isMultiDeviceBlocked) {
      _errorMessage =
          'Another device holds the active session lock. Tap "Claim This Device" below to continue here.';
      notifyListeners();
      return;
    }

    _shieldWarningMessage = null;
    _errorMessage = null;
    _lastEarnedXp = null;

    if (_status == FocusTimerStatus.idle ||
        _status == FocusTimerStatus.completed) {
      _sessionId = _antiCheatService.generateSessionId();
      _persistedElapsedSeconds = 0;
    }

    _remoteActiveDeviceId = _deviceId;
    _status = FocusTimerStatus.running;
    _stopwatch
      ..reset()
      ..start();
    _startTicker();
    notifyListeners();

    if (_soundEnabled) {
      unawaited(SystemSound.play(SystemSoundType.click));
    }
    if (_ownerUid != null && _deviceId != null && _deviceId!.isNotEmpty) {
      unawaited(
        _firestoreService
            .claimActiveDevice(uid: _ownerUid!, deviceId: _deviceId!)
            .catchError((_) {}),
      );
    }
    unawaited(_persistSnapshot());
  }

  Future<void> pause({String? reason}) async {
    if (_status != FocusTimerStatus.running) return;
    _persistedElapsedSeconds = elapsedSeconds;
    _stopwatch
      ..stop()
      ..reset();
    _ticker?.cancel();
    _status = FocusTimerStatus.paused;
    if (reason != null) {
      _shieldWarningMessage = reason;
    }
    await _persistSnapshot();
    notifyListeners();
  }

  Future<void> resume() async {
    if (_status != FocusTimerStatus.paused) return;
    if (isMultiDeviceBlocked) {
      _errorMessage =
          'Another device is currently active. Claim this device before resuming.';
      notifyListeners();
      return;
    }
    _shieldWarningMessage = null;
    _errorMessage = null;
    _status = FocusTimerStatus.running;
    _stopwatch
      ..reset()
      ..start();
    _startTicker();
    await _persistSnapshot();
    notifyListeners();
  }

  Future<void> reset() async {
    _resetInternal(clearSaved: true);
    notifyListeners();
  }

  Future<void> claimThisDevice() async {
    if (_ownerUid == null || _deviceId == null) return;
    try {
      await _firestoreService.claimActiveDevice(
        uid: _ownerUid!,
        deviceId: _deviceId!,
      );
      _remoteActiveDeviceId = _deviceId;
      _errorMessage = null;
      _shieldWarningMessage = 'This device is now your active focus device.';
      notifyListeners();
    } catch (e) {
      _errorMessage = 'Could not claim device while offline: $e';
      notifyListeners();
    }
  }

  void dismissBanner() {
    _shieldWarningMessage = null;
    _errorMessage = null;
    notifyListeners();
  }

  void _startTicker() {
    _ticker?.cancel();
    int tickCount = 0;
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) async {
      if (_status != FocusTimerStatus.running) return;
      tickCount++;
      if (elapsedSeconds >= targetSeconds) {
        await _completeSession();
      } else {
        if (tickCount % 5 == 0) {
          unawaited(_persistSnapshot());
        }
        notifyListeners();
      }
    });
  }

  Future<void> _completeSession() async {
    _ticker?.cancel();
    final actual = elapsedSeconds;
    _stopwatch
      ..stop()
      ..reset();
    _persistedElapsedSeconds = targetSeconds;
    _isSubmitting = true;
    notifyListeners();

    try {
      final xp = await _firestoreService.completeFocusSession(
        uid: _ownerUid!,
        sessionId: _sessionId,
        targetMinutes: _selectedMinutes,
        actualSeconds: actual,
        deviceId: _deviceId ?? '',
      );
      _lastEarnedXp = xp;
      _status = FocusTimerStatus.completed;
      if (_soundEnabled) {
        unawaited(SystemSound.play(SystemSoundType.alert));
      }
      await _antiCheatService.clearTimerSnapshot();
    } on AntiCheatException catch (e) {
      _errorMessage = e.message;
      _status = FocusTimerStatus.paused;
    } catch (e) {
      _errorMessage =
          'Could not verify session with server. Check connection and retry: $e';
      _status = FocusTimerStatus.paused;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  /// Retries completion if the user reached the target while temporarily offline.
  Future<void> retryCompletion() async {
    if (elapsedSeconds >= targetSeconds && _ownerUid != null && !_isSubmitting) {
      await _completeSession();
    }
  }

  Future<void> _persistSnapshot() async {
    if (_ownerUid == null || _sessionId.isEmpty) return;
    if (_status == FocusTimerStatus.idle ||
        _status == FocusTimerStatus.completed) {
      return;
    }
    await _antiCheatService.saveTimerSnapshot(
      sessionId: _sessionId,
      ownerUid: _ownerUid!,
      targetSeconds: targetSeconds,
      elapsedSeconds: elapsedSeconds,
      isRunning: _status == FocusTimerStatus.running,
    );
  }

  void _resetInternal({required bool clearSaved}) {
    _ticker?.cancel();
    _stopwatch
      ..stop()
      ..reset();
    _persistedElapsedSeconds = 0;
    _sessionId = '';
    _status = FocusTimerStatus.idle;
    _shieldWarningMessage = null;
    _errorMessage = null;
    _lastEarnedXp = null;
    _backgroundEnteredAt = null;
    if (clearSaved) {
      unawaited(_antiCheatService.clearTimerSnapshot());
    }
  }

  /// Anti-cheat #3: Detect app-switching / backgrounding longer than 10 seconds.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (_status != FocusTimerStatus.running) return;

    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive ||
        state == AppLifecycleState.hidden) {
      _backgroundEnteredAt ??= DateTime.now();
      unawaited(_persistSnapshot());
    } else if (state == AppLifecycleState.resumed) {
      final leftAt = _backgroundEnteredAt;
      _backgroundEnteredAt = null;
      if (leftAt != null) {
        final awaySeconds = DateTime.now().difference(leftAt).inSeconds;
        if (awaySeconds > AppConstants.backgroundGraceSeconds) {
          // Roll back unearned background seconds from Stopwatch before pausing.
          final validElapsedBeforeBg =
              (_persistedElapsedSeconds + _stopwatch.elapsed.inSeconds - awaySeconds)
                  .clamp(0, targetSeconds - 1);
          _persistedElapsedSeconds = validElapsedBeforeBg;
          _stopwatch
            ..stop()
            ..reset();
          _ticker?.cancel();
          _status = FocusTimerStatus.paused;
          _shieldWarningMessage = 'Focus Shield: Timer paused while away';
          unawaited(_persistSnapshot());
          notifyListeners();
        }
      }
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _ticker?.cancel();
    _stopwatch.stop();
    super.dispose();
  }
}
