import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/user_model.dart';
import '../providers/auth_provider.dart';
import '../services/firestore_service.dart';
import '../utils/constants.dart';
import '../widgets/badge_grid.dart';
import '../widgets/bookish_background.dart';
import '../widgets/weekly_chart.dart';

/// Progress & Innovation Screen featuring:
/// - Daily study minutes, completed sessions, goal progress bar & streak counter
/// - Daily Challenge card (+50 bonus XP)
/// - 7-day study bar chart
/// - Unlockable badges grid
/// - Real-time Top Students Leaderboard from Firestore
class ProgressScreen extends StatefulWidget {
  const ProgressScreen({super.key});

  @override
  State<ProgressScreen> createState() => _ProgressScreenState();
}

class _ProgressScreenState extends State<ProgressScreen> {
  final _firestoreService = FirestoreService();
  bool _claimingChallenge = false;

  Future<void> _claimChallenge(String uid) async {
    setState(() => _claimingChallenge = true);
    try {
      await _firestoreService.claimDailyChallengeBonus(uid);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Daily Challenge claimed! +${AppConstants.dailyChallengeBonusXp} Bonus XP!',
            ),
          ),
        );
      }
    } on AntiCheatException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.message)),
        );
      }
    } finally {
      if (mounted) setState(() => _claimingChallenge = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final auth = context.watch<AuthProvider>();
    final user = auth.userProfile;
    final uid = auth.firebaseUser?.uid ?? '';

    final todayKey = FirestoreService.formatDateKey(DateTime.now());
    final todayMinutes = user?.minutesForDate(todayKey) ?? 0;
    final goalMinutes =
        user?.dailyGoalMinutes ?? AppConstants.defaultDailyGoalMinutes;
    final goalRatio =
        goalMinutes == 0 ? 0.0 : (todayMinutes / goalMinutes).clamp(0.0, 1.0);
    final challengeClaimed = user?.dailyChallengeClaimedDate == todayKey;
    final challengeReady =
        todayMinutes >= AppConstants.dailyChallengeTargetMinutes &&
            !challengeClaimed;

    return BookishBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
        title: const Text('Progress & Leaderboard'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            LayoutBuilder(
              builder: (context, constraints) {
                final columns = constraints.maxWidth > 540 ? 4 : 2;
                final items = [
                  _StatTile(
                    label: 'Today',
                    value: '$todayMinutes m',
                    icon: Icons.today_rounded,
                    color: theme.colorScheme.primary,
                  ),
                  _StatTile(
                    label: 'Sessions',
                    value: '${user?.totalSessions ?? 0}',
                    icon: Icons.check_circle_outline_rounded,
                    color: theme.colorScheme.secondary,
                  ),
                  _StatTile(
                    label: 'Streak',
                    value: '${user?.currentStreak ?? 0} d',
                    icon: Icons.local_fire_department_rounded,
                    color: theme.colorScheme.tertiary,
                  ),
                  _StatTile(
                    label: 'Total XP',
                    value: '${user?.totalXp ?? 0}',
                    icon: Icons.bolt_rounded,
                    color: const Color(0xFF8B5CF6),
                  ),
                ];

                return GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: items.length,
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: columns,
                    crossAxisSpacing: 10,
                    mainAxisSpacing: 10,
                    childAspectRatio: 1.75,
                  ),
                  itemBuilder: (_, i) => items[i],
                );
              },
            ),
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Daily Study Goal',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          '$todayMinutes / $goalMinutes mins',
                          style: theme.textTheme.labelLarge?.copyWith(
                            color: theme.colorScheme.secondary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: LinearProgressIndicator(
                        value: goalRatio,
                        minHeight: 10,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            _DailyChallengeCard(
              todayMinutes: todayMinutes,
              claimed: challengeClaimed,
              ready: challengeReady,
              isSubmitting: _claimingChallenge,
              onClaim: uid.isEmpty ? null : () => _claimChallenge(uid),
            ),
            const SizedBox(height: 16),
            WeeklyChart(
              dailyMinutesMap: user?.dailyMinutesMap ?? const {},
              dailyGoalMinutes: goalMinutes,
            ),
            const SizedBox(height: 20),
            Text(
              'Achievement Badges',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 10),
            BadgeGrid(unlockedIds: user?.unlockedBadges ?? const []),
            const SizedBox(height: 20),
            Text(
              'Top Students Leaderboard',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 10),
            StreamBuilder<List<UserModel>>(
              stream: _firestoreService.streamLeaderboard(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting &&
                    !snapshot.hasData) {
                  return const Card(
                    child: Padding(
                      padding: EdgeInsets.all(20),
                      child: Center(child: CircularProgressIndicator()),
                    ),
                  );
                }
                final leaders = snapshot.data ?? [];
                if (leaders.isEmpty) {
                  return const Card(
                    child: Padding(
                      padding: EdgeInsets.all(16),
                      child: Text('Complete a focus session to appear here!'),
                    ),
                  );
                }
                return Card(
                  child: ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: leaders.length,
                    separatorBuilder: (_, _) => const Divider(height: 1),
                    itemBuilder: (context, index) {
                      final student = leaders[index];
                      final isMe = student.uid == uid;
                      return ListTile(
                        leading: CircleAvatar(
                          backgroundColor: index < 3
                              ? theme.colorScheme.tertiary.withValues(alpha: 0.2)
                              : theme.colorScheme.primary
                                  .withValues(alpha: 0.12),
                          child: Text(
                            '#${index + 1}',
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 13,
                              color: index < 3
                                  ? theme.colorScheme.tertiary
                                  : theme.colorScheme.primary,
                            ),
                          ),
                        ),
                        title: Text(
                          isMe
                              ? '${student.displayName} (You)'
                              : student.displayName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontWeight:
                                isMe ? FontWeight.w800 : FontWeight.w600,
                          ),
                        ),
                        subtitle: Text(
                          '${student.totalMinutes} mins • ${student.currentStreak}d streak',
                        ),
                        trailing: Text(
                          '${student.totalXp} XP',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            color: theme.colorScheme.secondary,
                          ),
                        ),
                      );
                    },
                  ),
                );
              },
            ),
          ],
        ),
      ),
    ),
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: color, size: 20),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DailyChallengeCard extends StatelessWidget {
  const _DailyChallengeCard({
    required this.todayMinutes,
    required this.claimed,
    required this.ready,
    required this.isSubmitting,
    required this.onClaim,
  });

  final int todayMinutes;
  final bool claimed;
  final bool ready;
  final bool isSubmitting;
  final VoidCallback? onClaim;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final progress =
        (todayMinutes / AppConstants.dailyChallengeTargetMinutes).clamp(0.0, 1.0);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.tertiary.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: theme.colorScheme.tertiary.withValues(alpha: 0.35),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.auto_awesome_rounded, color: theme.colorScheme.tertiary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Daily Challenge (+${AppConstants.dailyChallengeBonusXp} Bonus XP)',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Complete ${AppConstants.dailyChallengeTargetMinutes} verified focus minutes today ($todayMinutes/${AppConstants.dailyChallengeTargetMinutes}m).',
            style: theme.textTheme.bodySmall,
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 8,
              color: theme.colorScheme.tertiary,
            ),
          ),
          const SizedBox(height: 12),
          Align(
            alignment: Alignment.centerRight,
            child: claimed
                ? Chip(
                    avatar: const Icon(Icons.check_circle_rounded, size: 16),
                    label: const Text('Claimed Today'),
                  )
                : FilledButton(
                    onPressed: (!ready || isSubmitting) ? null : onClaim,
                    child: Text(
                      isSubmitting
                          ? 'Claiming...'
                          : (ready ? 'Claim +50 XP' : 'Keep Focusing'),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}
