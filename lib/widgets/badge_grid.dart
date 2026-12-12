import 'package:flutter/material.dart';
import '../utils/constants.dart';

/// Responsive grid showing locked and unlocked achievement badges.
class BadgeGrid extends StatelessWidget {
  const BadgeGrid({
    super.key,
    required this.unlockedIds,
  });

  final List<String> unlockedIds;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final unlockedSet = unlockedIds.toSet();

    return LayoutBuilder(
      builder: (context, constraints) {
        final crossAxisCount = constraints.maxWidth > 540 ? 3 : 2;
        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: AppBadges.all.length,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: crossAxisCount,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: 1.25,
          ),
          itemBuilder: (context, index) {
            final badge = AppBadges.all[index];
            final unlocked = unlockedSet.contains(badge.id);

            return AnimatedScale(
              scale: unlocked ? 1.0 : 0.97,
              duration: const Duration(milliseconds: 260),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 260),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: unlocked
                      ? badge.color.withValues(alpha: 0.14)
                      : theme.cardTheme.color,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: unlocked
                        ? badge.color.withValues(alpha: 0.55)
                        : theme.dividerColor.withValues(alpha: 0.2),
                    width: unlocked ? 1.5 : 1,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: unlocked
                                ? badge.color.withValues(alpha: 0.22)
                                : theme.disabledColor.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(
                            badge.icon,
                            size: 20,
                            color: unlocked ? badge.color : theme.disabledColor,
                          ),
                        ),
                        if (unlocked)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: badge.color,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: const Text(
                              'EARNED',
                              style: TextStyle(
                                fontSize: 9,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                                letterSpacing: 0.4,
                              ),
                            ),
                          )
                        else
                          Icon(
                            Icons.lock_outline_rounded,
                            size: 16,
                            color: theme.disabledColor,
                          ),
                      ],
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          badge.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.labelLarge?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: unlocked ? null : theme.disabledColor,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          badge.description,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall?.copyWith(
                            fontSize: 11,
                            color: unlocked
                                ? theme.textTheme.bodySmall?.color
                                : theme.disabledColor,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}
