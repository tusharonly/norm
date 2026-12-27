import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:norm/src/models/habit_model.dart';
import 'package:norm/src/theme.dart';
import 'package:norm/src/utils/extensions.dart';
import 'package:norm/src/widgets/day_marker.dart';
import 'package:norm/src/widgets/streak_label.dart';

/// A habit with a heatmap of as many past weeks as fit.
class HabitHistoryTile extends StatelessWidget {
  const HabitHistoryTile({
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
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 8, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              spacing: 12,
              children: [
                Expanded(
                  child: Text(
                    habit.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleMediumEmphasized,
                  ),
                ),
                StreakLabel(habit: habit),
                SizedBox(
                  width: 48,
                  child: DayMarker(
                    habit: habit,
                    date: DateTime.now(),
                    onToggle: onToggle,
                    size: 34,
                    dotSize: 18,
                  ),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: _Heatmap(habit: habit),
            ),
          ],
        ),
      ),
    );
  }
}

class _Heatmap extends StatelessWidget {
  const _Heatmap({required this.habit});

  static const _cell = 12.0;
  static const _gap = 4.0;

  final HabitModel habit;

  @override
  Widget build(BuildContext context) {
    final today = DateTime.now();
    final color = HabitStyle.color(context, habit.color);

    return LayoutBuilder(
      builder: (context, constraints) {
        final weeks = (constraints.maxWidth + _gap) ~/ (_cell + _gap);
        // Weeks start on Sunday, as in the calendar of the details page.
        final start = today.addDays(-(today.weekday % 7) - 7 * (weeks - 1));
        return CustomPaint(
          size: Size(constraints.maxWidth, 7 * (_cell + _gap) - _gap),
          painter: _HeatmapPainter(
            color: color,
            done: [
              for (
                var date = start;
                !date.isAfter(today);
                date = date.addDays(1)
              )
                habit.isCompletedForDate(date),
            ],
            weeks: weeks,
          ),
        );
      },
    );
  }
}

/// Draws a column for each week, with the days from top to bottom.
class _HeatmapPainter extends CustomPainter {
  _HeatmapPainter({
    required this.color,
    required this.done,
    required this.weeks,
  });

  final Color color;
  final List<bool> done;
  final int weeks;

  @override
  void paint(Canvas canvas, Size size) {
    const cell = _Heatmap._cell;
    // Spreads what is left of the width over the gaps between the weeks.
    final weekWidth = weeks > 1 ? (size.width - cell) / (weeks - 1) : 0.0;
    final donePaint = Paint()..color = color;
    final missedPaint = Paint()..color = color.withValues(alpha: 0.18);

    for (final (index, isDone) in done.indexed) {
      final offset = Offset(
        index ~/ 7 * weekWidth,
        index % 7 * (cell + _Heatmap._gap),
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          offset & const Size.square(cell),
          const Radius.circular(4),
        ),
        isDone ? donePaint : missedPaint,
      );
    }
  }

  // The history is long and changes rarely, but comparing it is still cheaper
  // than painting it.
  @override
  bool shouldRepaint(_HeatmapPainter old) =>
      color != old.color || weeks != old.weeks || !listEquals(done, old.done);
}
