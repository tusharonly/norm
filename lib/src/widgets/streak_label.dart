import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';
import 'package:norm/src/models/habit_model.dart';
import 'package:norm/src/theme.dart';

/// The current streak of a habit, or nothing without one.
class StreakLabel extends StatelessWidget {
  const StreakLabel({super.key, required this.habit});

  final HabitModel habit;

  @override
  Widget build(BuildContext context) {
    final streak = habit.currentStreak;
    if (streak == 0) return const SizedBox();

    final theme = Theme.of(context);
    return Semantics(
      label: 'Streak: $streak',
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 4,
        children: [
          Icon(
            Symbols.local_fire_department_rounded,
            size: 16,
            fill: 1,
            color: HabitStyle.color(context, habit.color),
          ),
          Text(
            '$streak',
            style: theme.textTheme.labelMediumEmphasized?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}
