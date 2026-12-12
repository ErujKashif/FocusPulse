import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../providers/timer_provider.dart';
import '../utils/constants.dart';
import '../widgets/bookish_background.dart';
import '../widgets/custom_lottie.dart';

enum WatchFaceStyle { classicRing, minimalDigital, analogDial }

/// Focus Timer screen featuring preset & custom durations, 3 watch faces,
/// sound toggle, Focus Shield anti-cheat status, and celebratory completion Lottie.
class TimerScreen extends StatefulWidget {
  const TimerScreen({super.key});

  @override
  State<TimerScreen> createState() => _TimerScreenState();
}

class _TimerScreenState extends State<TimerScreen> {
  WatchFaceStyle _watchFace = WatchFaceStyle.classicRing;
  int _quoteIndex = 0;

  static const List<String> _motivationalQuotes = [
    'Beat the scroll. One focused sprint at a time.',
    'Small daily focus beats last-minute cramming.',
    'Your future self is watching—stay locked in.',
    'Discipline is choosing what you want most over what you want now.',
    'Deep work turns ordinary hours into extraordinary results.',
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final timer = context.watch<TimerProvider>();
    final auth = context.watch<AuthProvider>();
    final dailyGoal = auth.userProfile?.dailyGoalMinutes ??
        AppConstants.defaultDailyGoalMinutes;

    return BookishBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
        title: const Text('Focus Timer'),
        actions: [
          IconButton(
            tooltip: timer.soundEnabled ? 'Mute Timer Sound' : 'Unmute Sound',
            onPressed: timer.toggleSound,
            icon: Icon(
              timer.soundEnabled
                  ? Icons.volume_up_rounded
                  : Icons.volume_off_rounded,
            ),
          ),
          TextButton.icon(
            onPressed: () => _showGoalDialog(context, auth, dailyGoal),
            icon: const Icon(Icons.flag_outlined, size: 18),
            label: Text('Goal: ${dailyGoal}m'),
          ),
        ],
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final ringSize = (constraints.maxWidth * 0.62).clamp(200.0, 280.0);
          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 520),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (timer.shieldWarningMessage != null)
                      _BannerCard(
                        icon: Icons.shield_outlined,
                        color: theme.colorScheme.tertiary,
                        message: timer.shieldWarningMessage!,
                        onDismiss: timer.dismissBanner,
                      ),
                    if (timer.errorMessage != null)
                      _BannerCard(
                        icon: Icons.warning_amber_rounded,
                        color: theme.colorScheme.error,
                        message: timer.errorMessage!,
                        onDismiss: timer.dismissBanner,
                        actionLabel: timer.isMultiDeviceBlocked
                            ? 'Claim This Device'
                            : (timer.elapsedSeconds >= timer.targetSeconds
                                ? 'Retry Verification'
                                : null),
                        onAction: timer.isMultiDeviceBlocked
                            ? timer.claimThisDevice
                            : (timer.elapsedSeconds >= timer.targetSeconds
                                ? timer.retryCompletion
                                : null),
                      ),
                    const SizedBox(height: 8),
                    Wrap(
                      alignment: WrapAlignment.center,
                      spacing: 10,
                      runSpacing: 8,
                      children: [
                        ...AppConstants.timerPresetsMinutes.map((mins) {
                          final selected = timer.selectedMinutes == mins;
                          final locked =
                              timer.status == FocusTimerStatus.running ||
                                  timer.status == FocusTimerStatus.paused;
                          return ChoiceChip(
                            label: Text('$mins min'),
                            selected: selected,
                            onSelected:
                                locked ? null : (_) => timer.selectPreset(mins),
                          );
                        }),
                        ActionChip(
                          avatar: const Icon(Icons.tune_rounded, size: 16),
                          label: Text(
                            AppConstants.timerPresetsMinutes
                                    .contains(timer.selectedMinutes)
                                ? 'Custom'
                                : '${timer.selectedMinutes}m (Custom)',
                          ),
                          onPressed:
                              (timer.status == FocusTimerStatus.running ||
                                      timer.status == FocusTimerStatus.paused)
                                  ? null
                                  : () => _showCustomDurationDialog(
                                        context,
                                        timer,
                                      ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      alignment: WrapAlignment.center,
                      spacing: 8,
                      children: [
                        ChoiceChip(
                          label: const Text('Classic Ring'),
                          selected: _watchFace == WatchFaceStyle.classicRing,
                          onSelected: (_) => setState(
                            () => _watchFace = WatchFaceStyle.classicRing,
                          ),
                        ),
                        ChoiceChip(
                          label: const Text('Minimal Digital'),
                          selected:
                              _watchFace == WatchFaceStyle.minimalDigital,
                          onSelected: (_) => setState(
                            () => _watchFace = WatchFaceStyle.minimalDigital,
                          ),
                        ),
                        ChoiceChip(
                          label: const Text('Analog Dial'),
                          selected: _watchFace == WatchFaceStyle.analogDial,
                          onSelected: (_) => setState(
                            () => _watchFace = WatchFaceStyle.analogDial,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 22),
                    Center(
                      child: _buildWatchFace(context, theme, timer, ringSize),
                    ),
                    const SizedBox(height: 28),
                    if (timer.isSubmitting)
                      Center(child: CustomLottie.loadingDots(size: 56))
                    else
                      Wrap(
                        alignment: WrapAlignment.center,
                        spacing: 12,
                        runSpacing: 10,
                        children: [
                          if (timer.status == FocusTimerStatus.idle ||
                              timer.status == FocusTimerStatus.completed)
                            FilledButton.icon(
                              onPressed: timer.start,
                              icon: const Icon(Icons.play_arrow_rounded),
                              label: Text(
                                timer.status == FocusTimerStatus.completed
                                    ? 'Start New Session'
                                    : 'Start Focus',
                              ),
                            ),
                          if (timer.status == FocusTimerStatus.running)
                            FilledButton.icon(
                              style: FilledButton.styleFrom(
                                backgroundColor: theme.colorScheme.tertiary,
                                foregroundColor: Colors.black87,
                              ),
                              onPressed: () => timer.pause(),
                              icon: const Icon(Icons.pause_rounded),
                              label: const Text('Pause'),
                            ),
                          if (timer.status == FocusTimerStatus.paused)
                            FilledButton.icon(
                              style: FilledButton.styleFrom(
                                backgroundColor: theme.colorScheme.secondary,
                              ),
                              onPressed: timer.resume,
                              icon: const Icon(Icons.play_arrow_rounded),
                              label: const Text('Resume'),
                            ),
                          if (timer.status == FocusTimerStatus.running ||
                              timer.status == FocusTimerStatus.paused)
                            OutlinedButton.icon(
                              onPressed: timer.reset,
                              icon: const Icon(Icons.refresh_rounded),
                              label: const Text('Reset'),
                            ),
                        ],
                      ),
                    const SizedBox(height: 24),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: theme.colorScheme.secondary
                                    .withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Icon(
                                Icons.auto_awesome_rounded,
                                color: theme.colorScheme.secondary,
                                size: 22,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Daily Focus Motivation',
                                    style:
                                        theme.textTheme.labelMedium?.copyWith(
                                      color: theme.colorScheme.secondary,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '"${_motivationalQuotes[_quoteIndex]}"',
                                    style: theme.textTheme.bodyMedium?.copyWith(
                                      fontStyle: FontStyle.italic,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              tooltip: 'Next Quote',
                              onPressed: () {
                                setState(() {
                                  _quoteIndex = (_quoteIndex + 1) %
                                      _motivationalQuotes.length;
                                });
                              },
                              icon: const Icon(Icons.refresh_rounded, size: 20),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    ),
    );
  }

  Widget _buildWatchFace(
    BuildContext context,
    ThemeData theme,
    TimerProvider timer,
    double ringSize,
  ) {
    if (timer.status == FocusTimerStatus.completed) {
      return SizedBox(
        width: ringSize,
        height: ringSize,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CustomLottie.celebrateCheck(size: 110),
            const SizedBox(height: 6),
            Text(
              '+${timer.lastEarnedXp ?? 0} XP Earned!',
              style: theme.textTheme.titleMedium?.copyWith(
                color: theme.colorScheme.secondary,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      );
    }

    if (_watchFace == WatchFaceStyle.minimalDigital) {
      return Container(
        width: ringSize + 40,
        padding: const EdgeInsets.symmetric(vertical: 34, horizontal: 24),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              theme.colorScheme.primary.withValues(alpha: 0.16),
              theme.colorScheme.secondary.withValues(alpha: 0.12),
            ],
          ),
          borderRadius: BorderRadius.circular(28),
          border: Border.all(
            color: theme.colorScheme.primary.withValues(alpha: 0.35),
          ),
        ),
        child: Column(
          children: [
            Text(
              timer.formattedRemaining,
              style: theme.textTheme.displayLarge?.copyWith(
                fontWeight: FontWeight.w900,
                letterSpacing: 2,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: timer.progress,
                minHeight: 8,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              _statusLabel(timer.status),
              style: theme.textTheme.labelMedium?.copyWith(
                color: theme.colorScheme.secondary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      );
    }

    if (_watchFace == WatchFaceStyle.analogDial) {
      return SizedBox(
        width: ringSize,
        height: ringSize,
        child: CustomPaint(
          painter: _AnalogDialPainter(
            progress: timer.progress,
            remainingSeconds: timer.remainingSeconds,
            primaryColor: theme.colorScheme.primary,
            accentColor: theme.colorScheme.secondary,
            textColor: theme.textTheme.bodyLarge?.color ?? Colors.white,
          ),
          child: Center(
            child: Padding(
              padding: EdgeInsets.only(top: ringSize * 0.38),
              child: Text(
                timer.formattedRemaining,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
          ),
        ),
      );
    }

    return SizedBox(
      width: ringSize,
      height: ringSize,
      child: Stack(
        alignment: Alignment.center,
        children: [
          SizedBox(
            width: ringSize,
            height: ringSize,
            child: CircularProgressIndicator(
              value: timer.progress,
              strokeWidth: 12,
              backgroundColor:
                  theme.colorScheme.primary.withValues(alpha: 0.12),
              valueColor: AlwaysStoppedAnimation<Color>(
                theme.colorScheme.primary,
              ),
            ),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                timer.formattedRemaining,
                style: theme.textTheme.displayMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              const SizedBox(height: 6),
              Text(
                _statusLabel(timer.status),
                style: theme.textTheme.labelMedium?.copyWith(
                  color: theme.colorScheme.secondary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _statusLabel(FocusTimerStatus status) {
    switch (status) {
      case FocusTimerStatus.idle:
        return 'READY TO FOCUS';
      case FocusTimerStatus.running:
        return 'FOCUS SHIELD ON';
      case FocusTimerStatus.paused:
        return 'PAUSED';
      case FocusTimerStatus.completed:
        return 'VERIFIED COMPLETE';
    }
  }

  Future<void> _showGoalDialog(
    BuildContext context,
    AuthProvider auth,
    int currentGoal,
  ) async {
    int selected = currentGoal;
    final options = [60, 90, 120, 150, 180, 240];
    final result = await showDialog<int>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setStateDialog) => AlertDialog(
          title: const Text('Daily Study Goal'),
          content: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: options.map((m) {
              return ChoiceChip(
                label: Text('$m min'),
                selected: selected == m,
                onSelected: (_) => setStateDialog(() => selected = m),
              );
            }).toList(),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, selected),
              child: const Text('Save Goal'),
            ),
          ],
        ),
      ),
    );

    if (result != null) {
      await auth.updateDailyGoal(result);
    }
  }

  Future<void> _showCustomDurationDialog(
    BuildContext context,
    TimerProvider timer,
  ) async {
    int customMinutes = timer.selectedMinutes.clamp(5, 180);
    final result = await showDialog<int>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setStateDialog) => AlertDialog(
          title: const Text('Custom Focus Duration'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '$customMinutes minutes',
                style: Theme.of(ctx).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
              ),
              Slider(
                value: customMinutes.toDouble(),
                min: 5,
                max: 180,
                divisions: 35,
                label: '$customMinutes min',
                onChanged: (val) =>
                    setStateDialog(() => customMinutes = val.round()),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, customMinutes),
              child: const Text('Apply'),
            ),
          ],
        ),
      ),
    );
    if (result != null) {
      timer.selectPreset(result);
    }
  }
}

class _BannerCard extends StatelessWidget {
  const _BannerCard({
    required this.icon,
    required this.color,
    required this.message,
    required this.onDismiss,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final Color color;
  final String message;
  final VoidCallback onDismiss;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: color.withValues(alpha: 0.35)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: color, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    message,
                    style: TextStyle(
                      color: color,
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                    ),
                  ),
                ),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  onPressed: onDismiss,
                  icon: Icon(Icons.close_rounded, size: 18, color: color),
                ),
              ],
            ),
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerRight,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: color,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                  ),
                  onPressed: onAction,
                  child: Text(actionLabel!),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ShieldBullet extends StatelessWidget {
  const _ShieldBullet({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: 3),
            child: Icon(Icons.check_rounded, size: 15, color: Color(0xFF10B981)),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
        ],
      ),
    );
  }
}

class _AnalogDialPainter extends CustomPainter {
  const _AnalogDialPainter({
    required this.progress,
    required this.remainingSeconds,
    required this.primaryColor,
    required this.accentColor,
    required this.textColor,
  });

  final double progress;
  final int remainingSeconds;
  final Color primaryColor;
  final Color accentColor;
  final Color textColor;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 8;

    final bgPaint = Paint()
      ..color = primaryColor.withValues(alpha: 0.14)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6;
    canvas.drawCircle(center, radius, bgPaint);

    final tickPaint = Paint()
      ..color = textColor.withValues(alpha: 0.35)
      ..strokeWidth = 2;
    for (int i = 0; i < 12; i++) {
      final angle = (i * 30) * math.pi / 180;
      final p1 = Offset(
        center.dx + (radius - 10) * math.cos(angle),
        center.dy + (radius - 10) * math.sin(angle),
      );
      final p2 = Offset(
        center.dx + radius * math.cos(angle),
        center.dy + radius * math.sin(angle),
      );
      canvas.drawLine(p1, p2, tickPaint);
    }

    final secAngle = ((remainingSeconds % 60) * 6 - 90) * math.pi / 180;
    final handPaint = Paint()
      ..color = accentColor
      ..strokeWidth = 3.5
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      center,
      Offset(
        center.dx + (radius - 22) * math.cos(secAngle),
        center.dy + (radius - 22) * math.sin(secAngle),
      ),
      handPaint,
    );
    canvas.drawCircle(center, 5, Paint()..color = primaryColor);
  }

  @override
  bool shouldRepaint(covariant _AnalogDialPainter oldDelegate) =>
      oldDelegate.remainingSeconds != remainingSeconds ||
      oldDelegate.progress != progress;
}
