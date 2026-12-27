import 'package:material_ui/material_ui.dart';
import 'package:norm/src/models/habit_model.dart';
import 'package:norm/src/widgets/day_marker.dart';
import 'package:norm/src/widgets/streak_label.dart';

/// A habit that can be ticked off for today.
class HabitDayRow extends StatelessWidget {
  const HabitDayRow({
    super.key,
    required this.habit,
    required this.onTap,
    required this.onToggle,
  });

  final HabitModel habit;
  final VoidCallback onTap;
  final ValueChanged<DateTime> onToggle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final now = DateTime.now();
    final done = habit.completionsInPeriodOf(now);
    final target = habit.targetFrequency;
    final count = done > target ? '$done' : '$done of $target';
    final progress = switch (habit.interval) {
      HabitInterval.daily => null,
      HabitInterval.weekly => '$count this week',
      HabitInterval.monthly => '$count this month',
    };
    final hasStreak = habit.currentStreak > 0;

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 8, 8),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 2,
                children: [
                  Text(
                    habit.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleLargeEmphasized,
                  ),
                  if (hasStreak || progress != null)
                    Wrap(
                      spacing: 12,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        if (hasStreak) StreakLabel(habit: habit),
                        if (progress != null)
                          Text(
                            progress,
                            style: theme.textTheme.labelMediumEmphasized
                                ?.copyWith(
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                          ),
                      ],
                    ),
                ],
              ),
            ),
            SizedBox(
              width: 72,
              child: DayMarker(
                habit: habit,
                date: now,
                onToggle: onToggle,
                size: 48,
                dotSize: 28,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
