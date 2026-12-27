import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';
import 'package:norm/src/models/habit_model.dart';

class StreaksCard extends StatelessWidget {
  const StreaksCard({super.key, required this.habit});

  final HabitModel habit;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 8,
        children: [
          Expanded(
            flex: 3,
            child: _tile(
              context,
              icon: Symbols.local_fire_department_rounded,
              label: 'Current streak',
              streak: habit.currentStreak,
              color: colors.primaryContainer,
              onColor: colors.onPrimaryContainer,
              radius: 36,
            ),
          ),
          Expanded(
            flex: 2,
            child: _tile(
              context,
              icon: Symbols.trophy_rounded,
              label: 'Best',
              streak: habit.longestStreak,
              color: colors.surfaceContainer,
              onColor: colors.onSurface,
              radius: 20,
            ),
          ),
        ],
      ),
    );
  }

  Widget _tile(
    BuildContext context, {
    required IconData icon,
    required String label,
    required int streak,
    required Color color,
    required Color onColor,
    required double radius,
  }) {
    final text = Theme.of(context).textTheme;
    final unit = switch (habit.interval) {
      HabitInterval.daily => 'day',
      HabitInterval.weekly => 'week',
      HabitInterval.monthly => 'month',
    };

    return MergeSemantics(
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(radius),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              spacing: 8,
              children: [
                Icon(icon, size: 20, fill: 1, color: onColor),
                Expanded(
                  child: Text(
                    label,
                    style: text.labelLargeEmphasized?.copyWith(color: onColor),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                '$streak',
                style: text.displayMediumEmphasized?.copyWith(
                  color: onColor,
                ),
              ),
            ),
            Text(
              streak == 1 ? unit : '${unit}s',
              style: text.bodyLarge?.copyWith(color: onColor),
            ),
          ],
        ),
      ),
    );
  }
}
