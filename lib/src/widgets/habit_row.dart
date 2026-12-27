import 'package:material_ui/material_ui.dart';
import 'package:norm/src/models/habit_model.dart';
import 'package:norm/src/utils/extensions.dart';
import 'package:norm/src/widgets/day_marker.dart';
import 'package:norm/src/widgets/streak_label.dart';

/// Lays out a row of the week grid, so that its header and habits line up.
class WeekGridRow extends StatelessWidget {
  const WeekGridRow({
    super.key,
    required this.leading,
    required this.dayBuilder,
  });

  final Widget leading;
  final Widget Function(DateTime date, bool isToday) dayBuilder;

  @override
  Widget build(BuildContext context) {
    final today = DateTime.now();
    return Padding(
      padding: const EdgeInsets.only(left: 16, right: 8),
      child: Row(
        children: [
          Expanded(flex: 3, child: leading),
          const SizedBox(width: 8),
          Expanded(
            flex: 7,
            child: Row(
              children: [
                for (var day = -6; day <= 0; day++)
                  Expanded(child: dayBuilder(today.addDays(day), day == 0)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// A habit with its last 7 days, which can be ticked off if [onToggle] is set.
class HabitRow extends StatelessWidget {
  const HabitRow({super.key, required this.habit, this.onTap, this.onToggle});

  final HabitModel habit;
  final VoidCallback? onTap;
  final ValueChanged<DateTime>? onToggle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 64),
        child: WeekGridRow(
          leading: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                habit.name,
                maxLines: habit.currentStreak > 0 ? 1 : 2,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleMediumEmphasized,
              ),
              StreakLabel(habit: habit),
            ],
          ),
          dayBuilder: (date, isToday) =>
              DayMarker(habit: habit, date: date, onToggle: onToggle),
        ),
      ),
    );
  }
}
