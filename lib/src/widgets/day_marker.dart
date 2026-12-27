import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:norm/src/haptics.dart';
import 'package:norm/src/models/habit_model.dart';
import 'package:norm/src/motion.dart';
import 'package:norm/src/theme.dart';

/// Shows whether a habit was done on [date]: a dot that springs into the
/// habit's shape. Can be ticked off if [onToggle] is set.
class DayMarker extends StatelessWidget {
  const DayMarker({
    super.key,
    required this.habit,
    required this.date,
    required this.onToggle,
    this.size = 26,
    this.dotSize = 10,
  });

  final HabitModel habit;
  final DateTime date;
  final ValueChanged<DateTime>? onToggle;

  /// Of the shape of a completed day.
  final double size;

  /// Of the dot of any other day.
  final double dotSize;

  @override
  Widget build(BuildContext context) {
    final color = HabitStyle.color(context, habit.color);
    final isDone = habit.isCompletedForDate(date);
    final currentSize = isDone ? size : dotSize;

    return Semantics(
      label: '${habit.name}, ${DateFormat.MMMMEEEEd().format(date)}',
      checked: isDone,
      child: InkResponse(
        radius: 24,
        onTap: onToggle == null
            ? null
            : () {
                isDone ? Haptics.select() : Haptics.click();
                onToggle!(date);
              },
        child: SizedBox(
          height: 64,
          child: Center(
            child: AnimatedContainer(
              duration: Motion.duration(context),
              curve: Motion.spring,
              width: currentSize,
              height: currentSize,
              decoration: ShapeDecoration(
                color: color.withValues(alpha: isDone ? 1 : 0.35),
                shape: MaterialShapeBorder(
                  shape: isDone ? habit.shape.polygon : MaterialShapes.circle,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
