import 'package:flutter/material.dart';

/// Application-wide constants and configuration values.
class AppConstants {
  static const String appName = 'FocusPulse';
  static const String appSubtitle = 'Beat the Scroll';

  /// Optional Google Places API key injected via:
  /// `flutter run --dart-define=PLACES_API_KEY=YOUR_KEY`
  static const String placesApiKey = String.fromEnvironment(
    'PLACES_API_KEY',
    defaultValue: '',
  );

  /// Focus timer presets in minutes.
  static const List<int> timerPresetsMinutes = [25, 45, 60];

  /// Default daily focus goal in minutes.
  static const int defaultDailyGoalMinutes = 120;

  /// Anti-cheat: maximum allowed background grace period before auto-pause.
  static const int backgroundGraceSeconds = 10;

  /// Minimum seconds required to earn XP / complete a focus session early or validly.
  static const int xpPerMinute = 10;
  static const int dailyChallengeBonusXp = 50;
  static const int dailyChallengeTargetMinutes = 45;

  /// Nearby search radius in meters.
  static const int searchRadiusMeters = 5000;

  /// Lottie asset paths.
  static const String lottieFocusPulse = 'assets/lottie/focus_pulse.json';
  static const String lottieEmptyState = 'assets/lottie/empty_state.json';
  static const String lottieLoadingDots = 'assets/lottie/loading_dots.json';
  static const String lottieCelebrateCheck =
      'assets/lottie/celebrate_check.json';

  /// SharedPreferences keys for timer persistence & device identity.
  static const String prefTimerSessionId = 'fp_timer_session_id';
  static const String prefTimerTargetSeconds = 'fp_timer_target_seconds';
  static const String prefTimerElapsedSeconds = 'fp_timer_elapsed_seconds';
  static const String prefTimerIsRunning = 'fp_timer_is_running';
  static const String prefTimerLastTickEpoch = 'fp_timer_last_tick_epoch';
  static const String prefTimerOwnerUid = 'fp_timer_owner_uid';
  static const String prefDeviceId = 'fp_device_id';
  static const String prefThemeMode = 'fp_theme_mode';
}

/// Study spot categories used for filtering.
enum PlaceCategory {
  all('All', Icons.explore_outlined),
  library('Libraries', Icons.local_library_outlined),
  studyCentre('Study Centres', Icons.school_outlined),
  cafe('Cafés', Icons.local_cafe_outlined);

  const PlaceCategory(this.label, this.icon);
  final String label;
  final IconData icon;
}

/// Unlockable achievement badge definitions.
class BadgeDefinition {
  const BadgeDefinition({
    required this.id,
    required this.title,
    required this.description,
    required this.icon,
    required this.color,
  });

  final String id;
  final String title;
  final String description;
  final IconData icon;
  final Color color;
}

class AppBadges {
  static const List<BadgeDefinition> all = [
    BadgeDefinition(
      id: 'first_focus',
      title: 'First Spark',
      description: 'Complete your first focus session',
      icon: Icons.bolt_rounded,
      color: Color(0xFFF59E0B),
    ),
    BadgeDefinition(
      id: 'streak_3',
      title: '3-Day Streak',
      description: 'Study 3 days in a row',
      icon: Icons.local_fire_department_rounded,
      color: Color(0xFFEF4444),
    ),
    BadgeDefinition(
      id: 'hour_hero',
      title: 'Deep Worker',
      description: 'Accumulate 60+ total focus minutes',
      icon: Icons.psychology_rounded,
      color: Color(0xFF4F46E5),
    ),
    BadgeDefinition(
      id: 'scholar_300',
      title: 'Scholar 300',
      description: 'Reach 300+ total focus minutes',
      icon: Icons.workspace_premium_rounded,
      color: Color(0xFF10B981),
    ),
    BadgeDefinition(
      id: 'xp_500',
      title: 'XP Climber',
      description: 'Earn 500+ total XP',
      icon: Icons.trending_up_rounded,
      color: Color(0xFF06B6D4),
    ),
    BadgeDefinition(
      id: 'daily_goal',
      title: 'Goal Crusher',
      description: 'Hit your daily study goal',
      icon: Icons.verified_rounded,
      color: Color(0xFF8B5CF6),
    ),
  ];
}
