import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../providers/places_provider.dart';
import '../providers/timer_provider.dart';
import '../services/firestore_service.dart';
import '../utils/constants.dart';
import '../utils/theme.dart';
import '../widgets/bookish_background.dart';
import 'admin_dashboard_screen.dart';
import 'ai_chat_screen.dart';

/// Dashboard showing daily study goal progress, quick focus CTA,
/// active shield status, and quick shortcuts.
class HomeScreen extends StatelessWidget {
  const HomeScreen({
    super.key,
    required this.onNavigateTab,
  });

  final ValueChanged<int> onNavigateTab;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final auth = context.watch<AuthProvider>();
    final timer = context.watch<TimerProvider>();
    final places = context.watch<PlacesProvider>();

    final user = auth.userProfile;
    final displayName = user?.displayName ??
        auth.firebaseUser?.displayName ??
        'Focus Scholar';
    final todayKey = FirestoreService.formatDateKey(DateTime.now());
    final todayMinutes = user?.minutesForDate(todayKey) ?? 0;
    final goalMinutes =
        user?.dailyGoalMinutes ?? AppConstants.defaultDailyGoalMinutes;
    final goalProgress =
        goalMinutes == 0 ? 0.0 : (todayMinutes / goalMinutes).clamp(0.0, 1.0);

    return BookishBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(AppConstants.appName),
            Text(
              AppConstants.appSubtitle,
              style: theme.textTheme.labelSmall?.copyWith(
                color: theme.colorScheme.secondary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Ask PulseAI Tutor',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const AiChatScreen()),
              );
            },
            icon: const Icon(Icons.auto_awesome_rounded),
          ),
          IconButton(
            tooltip: 'Admin Review Dashboard',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const AdminDashboardScreen(),
                ),
              );
            },
            icon: const Icon(Icons.admin_panel_settings_outlined),
          ),
          IconButton(
            tooltip: 'Toggle Light/Dark Mode',
            onPressed: auth.toggleThemeMode,
            icon: Icon(
              theme.brightness == Brightness.dark
                  ? Icons.light_mode_rounded
                  : Icons.dark_mode_rounded,
            ),
          ),
          IconButton(
            tooltip: 'Sign Out',
            onPressed: () => _confirmSignOut(context, auth),
            icon: const Icon(Icons.logout_rounded),
          ),
        ],
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final isWide = constraints.maxWidth >= 680;
          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Hello, $displayName',
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Turn scroll time into verified deep focus.',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.textTheme.bodySmall?.color,
                  ),
                ),
                const SizedBox(height: 16),
                _HeroGoalCard(
                  todayMinutes: todayMinutes,
                  goalMinutes: goalMinutes,
                  progress: goalProgress,
                  streak: user?.currentStreak ?? 0,
                  xp: user?.totalXp ?? 0,
                  onStartFocus: () => onNavigateTab(1),
                ),
                const SizedBox(height: 16),
                if (timer.status == FocusTimerStatus.running ||
                    timer.status == FocusTimerStatus.paused)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: Card(
                      color: theme.colorScheme.primary.withValues(alpha: 0.1),
                      child: ListTile(
                        leading: Icon(
                          timer.status == FocusTimerStatus.running
                              ? Icons.shield_rounded
                              : Icons.pause_circle_filled_rounded,
                          color: theme.colorScheme.primary,
                        ),
                        title: Text(
                          timer.status == FocusTimerStatus.running
                              ? 'Focus Shield Active • ${timer.formattedRemaining}'
                              : 'Session Paused • ${timer.formattedRemaining}',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: const Text('Tap to jump back to your timer'),
                        trailing: const Icon(Icons.arrow_forward_ios_rounded,
                            size: 16),
                        onTap: () => onNavigateTab(1),
                      ),
                    ),
                  ),
                if (isWide)
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: _QuickActionCard(
                          icon: Icons.explore_rounded,
                          color: theme.colorScheme.secondary,
                          title: 'Nearby Study Spots',
                          subtitle:
                              'Find quiet libraries, study centres, and cafés sorted by Haversine distance.',
                          buttonLabel: 'Explore Places',
                          onPressed: () => onNavigateTab(2),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _QuickActionCard(
                          icon: Icons.favorite_rounded,
                          color: const Color(0xFFF43F5E),
                          title:
                              'Saved Favourites (${places.favourites.length})',
                          subtitle:
                              'Your bookmarked study spots stay available offline anytime.',
                          buttonLabel: 'View Saved',
                          onPressed: () => onNavigateTab(3),
                        ),
                      ),
                    ],
                  )
                else ...[
                  _QuickActionCard(
                    icon: Icons.explore_rounded,
                    color: theme.colorScheme.secondary,
                    title: 'Nearby Study Spots',
                    subtitle:
                        'Find quiet libraries, study centres, and cafés sorted by Haversine distance.',
                    buttonLabel: 'Explore Places',
                    onPressed: () => onNavigateTab(2),
                  ),
                  const SizedBox(height: 12),
                  _QuickActionCard(
                    icon: Icons.favorite_rounded,
                    color: const Color(0xFFF43F5E),
                    title: 'Saved Favourites (${places.favourites.length})',
                    subtitle:
                        'Your bookmarked study spots stay available offline anytime.',
                    buttonLabel: 'View Saved',
                    onPressed: () => onNavigateTab(3),
                  ),
                ],
                const SizedBox(height: 12),
                _QuickActionCard(
                  icon: Icons.auto_awesome_rounded,
                  color: const Color(0xFF8B5CF6),
                  title: 'PulseAI Study Tutor (Free)',
                  subtitle:
                      'Stuck on a concept or need an exam revision plan? Ask PulseAI anytime.',
                  buttonLabel: 'Ask AI Tutor',
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const AiChatScreen()),
                    );
                  },
                ),
                const SizedBox(height: 12),
                _QuickActionCard(
                  icon: Icons.emoji_events_rounded,
                  color: theme.colorScheme.tertiary,
                  title: 'Progress, Badges & Leaderboard',
                  subtitle:
                      'Check your 7-day study chart, claim your +50 XP Daily Challenge, and see top students.',
                  buttonLabel: 'Open Progress',
                  onPressed: () => onNavigateTab(4),
                ),
              ],
            ),
          );
        },
      ),
    ),
    );
  }

  Future<void> _confirmSignOut(BuildContext context, AuthProvider auth) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Sign Out'),
        content: const Text('Are you sure you want to sign out of FocusPulse?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Sign Out'),
          ),
        ],
      ),
    );
    if (confirm == true) {
      await auth.signOut();
    }
  }
}

class _HeroGoalCard extends StatelessWidget {
  const _HeroGoalCard({
    required this.todayMinutes,
    required this.goalMinutes,
    required this.progress,
    required this.streak,
    required this.xp,
    required this.onStartFocus,
  });

  final int todayMinutes;
  final int goalMinutes;
  final double progress;
  final int streak;
  final int xp;
  final VoidCallback onStartFocus;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bookish = theme.extension<BookishColors>();
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            bookish?.heroGradientStart ?? theme.colorScheme.primary,
            bookish?.heroGradientEnd ?? theme.colorScheme.primary,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Today\'s Focus Goal',
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '$xp XP',
                  style: const TextStyle(
                    color: Color(0xFFFBBF24),
                    fontWeight: FontWeight.w800,
                    fontSize: 12.5,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            '$todayMinutes / $goalMinutes mins',
            style: theme.textTheme.headlineMedium?.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 10,
              backgroundColor: Colors.white.withValues(alpha: 0.2),
              valueColor: const AlwaysStoppedAnimation<Color>(
                Color(0xFF10B981),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 12,
            runSpacing: 10,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.local_fire_department_rounded,
                    color: Color(0xFFF59E0B),
                    size: 20,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    '$streak day streak',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: theme.colorScheme.primary,
                ),
                onPressed: onStartFocus,
                icon: const Icon(Icons.play_arrow_rounded),
                label: const Text('Start Focus'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _QuickActionCard extends StatelessWidget {
  const _QuickActionCard({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.buttonLabel,
    required this.onPressed,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final String buttonLabel;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, color: color),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    title,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              subtitle,
              style: theme.textTheme.bodySmall?.copyWith(height: 1.4),
            ),
            const SizedBox(height: 12),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: onPressed,
                child: Text(buttonLabel),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
