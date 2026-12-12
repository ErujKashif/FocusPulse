import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../services/firestore_service.dart';

/// Responsive 7-day focus minutes bar chart built without overflow risks.
class WeeklyChart extends StatelessWidget {
  const WeeklyChart({
    super.key,
    required this.dailyMinutesMap,
    required this.dailyGoalMinutes,
  });

  final Map<String, int> dailyMinutesMap;
  final int dailyGoalMinutes;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final now = DateTime.now();
    final days = List.generate(7, (i) {
      final date = now.subtract(Duration(days: 6 - i));
      final key = FirestoreService.formatDateKey(date);
      return (
        label: DateFormat('E').format(date),
        minutes: dailyMinutesMap[key] ?? 0,
        isToday: i == 6,
      );
    });

    final maxMinutes = math.max(
      dailyGoalMinutes,
      days.fold<int>(60, (prev, d) => math.max(prev, d.minutes)),
    );

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '7-Day Study Activity',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  'Goal: $dailyGoalMinutes m/day',
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 148,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: days.map((day) {
                  final ratio =
                      maxMinutes == 0 ? 0.0 : (day.minutes / maxMinutes);
                  final hitGoal = day.minutes >= dailyGoalMinutes;
                  final barColor = hitGoal
                      ? theme.colorScheme.secondary
                      : day.isToday
                          ? theme.colorScheme.primary
                          : theme.colorScheme.primary.withValues(alpha: 0.45);

                  return Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Text(
                            '${day.minutes}m',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              color: theme.textTheme.bodySmall?.color,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Expanded(
                            child: Align(
                              alignment: Alignment.bottomCenter,
                              child: FractionallySizedBox(
                                heightFactor: ratio.clamp(0.06, 1.0),
                                widthFactor: 0.65,
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 350),
                                  decoration: BoxDecoration(
                                    color: barColor,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            day.label,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: day.isToday
                                  ? FontWeight.w800
                                  : FontWeight.w500,
                              color: day.isToday
                                  ? theme.colorScheme.primary
                                  : theme.textTheme.bodySmall?.color,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
