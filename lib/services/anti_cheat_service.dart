import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';
import '../utils/constants.dart';

/// Persisted timer state snapshot used to survive app restarts safely
/// without granting unearned time.
class TimerSnapshot {
  const TimerSnapshot({
    required this.sessionId,
    required this.ownerUid,
    required this.targetSeconds,
    required this.elapsedSeconds,
    required this.wasRunning,
  });

  final String sessionId;
  final String ownerUid;
  final int targetSeconds;
  final int elapsedSeconds;
  final bool wasRunning;
}

/// Coordinates client-side anti-cheat protections:
/// - Unique device identifier for single-device session locking
/// - UUID generation per focus session
/// - Safe timer snapshot persistence across app restarts
class AntiCheatService {
  static const Uuid _uuid = Uuid();

  /// Generates a fresh, cryptographically random UUID for each focus session.
  String generateSessionId() => _uuid.v4();

  /// Returns a stable device ID persisted locally for multi-device checks.
  Future<String> getOrCreateDeviceId() async {
    final prefs = await SharedPreferences.getInstance();
    final existing = prefs.getString(AppConstants.prefDeviceId);
    if (existing != null && existing.isNotEmpty) {
      return existing;
    }
    final created = _uuid.v4();
    await prefs.setString(AppConstants.prefDeviceId, created);
    return created;
  }

  /// Persists current timer progress so an app restart does not lose progress
  /// or allow auto-completion exploits.
  Future<void> saveTimerSnapshot({
    required String sessionId,
    required String ownerUid,
    required int targetSeconds,
    required int elapsedSeconds,
    required bool isRunning,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(AppConstants.prefTimerSessionId, sessionId);
    await prefs.setString(AppConstants.prefTimerOwnerUid, ownerUid);
    await prefs.setInt(AppConstants.prefTimerTargetSeconds, targetSeconds);
    await prefs.setInt(AppConstants.prefTimerElapsedSeconds, elapsedSeconds);
    await prefs.setBool(AppConstants.prefTimerIsRunning, isRunning);
    await prefs.setInt(
      AppConstants.prefTimerLastTickEpoch,
      DateTime.now().millisecondsSinceEpoch,
    );
  }

  /// Loads any interrupted timer snapshot for [uid].
  Future<TimerSnapshot?> loadTimerSnapshot(String uid) async {
    final prefs = await SharedPreferences.getInstance();
    final sessionId = prefs.getString(AppConstants.prefTimerSessionId);
    final ownerUid = prefs.getString(AppConstants.prefTimerOwnerUid);
    if (sessionId == null || sessionId.isEmpty || ownerUid != uid) {
      return null;
    }
    final targetSeconds = prefs.getInt(AppConstants.prefTimerTargetSeconds);
    final elapsedSeconds = prefs.getInt(AppConstants.prefTimerElapsedSeconds);
    final wasRunning = prefs.getBool(AppConstants.prefTimerIsRunning) ?? false;

    if (targetSeconds == null || elapsedSeconds == null || targetSeconds <= 0) {
      return null;
    }

    return TimerSnapshot(
      sessionId: sessionId,
      ownerUid: ownerUid!,
      targetSeconds: targetSeconds,
      elapsedSeconds: elapsedSeconds.clamp(0, targetSeconds - 1),
      wasRunning: wasRunning,
    );
  }

  Future<void> clearTimerSnapshot() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(AppConstants.prefTimerSessionId);
    await prefs.remove(AppConstants.prefTimerOwnerUid);
    await prefs.remove(AppConstants.prefTimerTargetSeconds);
    await prefs.remove(AppConstants.prefTimerElapsedSeconds);
    await prefs.remove(AppConstants.prefTimerIsRunning);
    await prefs.remove(AppConstants.prefTimerLastTickEpoch);
  }
}
