import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import 'package:norm/src/haptics.dart';
import 'package:norm/src/models/habit_model.dart';
import 'package:norm/src/motion.dart';
import 'package:norm/src/providers/habits_provider.dart';
import 'package:norm/src/theme.dart';
import 'package:norm/src/utils/extensions.dart';
import 'package:provider/provider.dart';

class ActivityCalender extends StatefulWidget {
  final HabitModel habit;

  const ActivityCalender({
    super.key,
    required this.habit,
  });

  @override
  State<ActivityCalender> createState() => _ActivityCalenderState();
}

class _ActivityCalenderState extends State<ActivityCalender> {
  late DateTime _currentMonth;
  late DateTime _today;

  @override
  void initState() {
    super.initState();
    _today = DateTime.now();
    _currentMonth = DateTime(_today.year, _today.month, 1);
  }

  void _navigateMonth(int direction) {
    Haptics.select();
    setState(() {
      _currentMonth = DateTime(
        _currentMonth.year,
        _currentMonth.month + direction,
        1,
      );
    });
  }

  void _jumpToToday() {
    Haptics.select();
    setState(() {
      _currentMonth = DateTime(_today.year, _today.month, 1);
    });
  }

  List<DateTime> _getCalendarDays() {
    final firstDayOfMonth = DateTime(
      _currentMonth.year,
      _currentMonth.month,
      1,
    );

    final firstWeekDay = firstDayOfMonth.weekday % 7;

    final calendarStart = firstDayOfMonth.addDays(-firstWeekDay);

    return List.generate(
      42,
      (index) => calendarStart.addDays(index),
    );
  }

  bool _isDateInCurrentMonth(DateTime date) {
    return date.month == _currentMonth.month && date.year == _currentMonth.year;
  }

  bool _isToday(DateTime date) {
    return date.year == _today.year &&
        date.month == _today.month &&
        date.day == _today.day;
  }

  void _toggleHabitCompletion(DateTime date) {
    widget.habit.isCompletedForDate(date) ? Haptics.select() : Haptics.click();
    context.read<HabitsProvider>().toggleHabitDone(
      id: widget.habit.id,
      date: date,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final calendarDays = _getCalendarDays();
    final isThisMonth = _isDateInCurrentMonth(_today);

    return Container(
      padding: const EdgeInsets.fromLTRB(12, 16, 12, 16),
      decoration: BoxDecoration(
        color: colors.surfaceContainer,
        borderRadius: BorderRadius.circular(36),
      ),
      child: Column(
        children: [
          Row(
            children: [
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  _currentMonth.year == _today.year
                      ? DateFormat('MMMM').format(_currentMonth)
                      : DateFormat('MMMM yyyy').format(_currentMonth),
                  style: theme.textTheme.titleLargeEmphasized,
                ),
              ),
              if (!isThisMonth)
                TextButton(
                  onPressed: _jumpToToday,
                  child: const Text('Today'),
                ),
              IconButton.filledTonal(
                tooltip: 'Previous month',
                onPressed: () => _navigateMonth(-1),
                icon: const Icon(Symbols.chevron_left_rounded),
              ),
              IconButton.filledTonal(
                tooltip: 'Next month',
                onPressed: isThisMonth ? null : () => _navigateMonth(1),
                icon: const Icon(Symbols.chevron_right_rounded),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ExcludeSemantics(
            child: Row(
              children: [
                for (final day in calendarDays.take(7))
                  Expanded(
                    child: Text(
                      DateFormat.E().format(day),
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      textScaler: TextScaler.noScaling,
                      style: theme.textTheme.labelMediumEmphasized?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          for (var week = 0; week < 6; week++)
            Row(
              children: [
                for (final date in calendarDays.skip(week * 7).take(7))
                  Expanded(child: _buildDay(context, date)),
              ],
            ),
        ],
      ),
    );
  }

  Widget _buildDay(BuildContext context, DateTime date) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final color = HabitStyle.color(context, widget.habit.color);
    final isCurrentMonth = _isDateInCurrentMonth(date);
    final isDone = isCurrentMonth && widget.habit.isCompletedForDate(date);
    final canToggle = isCurrentMonth && !date.isAfter(_today);
    final size = isDone ? 42.0 : 36.0;

    return Semantics(
      label: DateFormat.MMMMEEEEd().format(date),
      checked: canToggle ? isDone : null,
      excludeSemantics: true,
      onTap: canToggle ? () => _toggleHabitCompletion(date) : null,
      child: InkResponse(
        radius: 24,
        onTap: canToggle ? () => _toggleHabitCompletion(date) : null,
        child: SizedBox(
          height: 46,
          child: Center(
            child: AnimatedContainer(
              // Changing the month replaces the days instead of toggling them.
              key: ValueKey(date),
              duration: Motion.duration(context),
              curve: Motion.spring,
              width: size,
              height: size,
              alignment: Alignment.center,
              decoration: ShapeDecoration(
                color: isDone
                    ? color
                    : _isToday(date) && isCurrentMonth
                    ? colors.surfaceContainerHighest
                    : color.withValues(alpha: 0),
                shape: MaterialShapeBorder(
                  shape: isDone
                      ? widget.habit.shape.polygon
                      : MaterialShapes.circle,
                ),
              ),
              child: Text(
                '${date.day}',
                textScaler: TextScaler.noScaling,
                style: theme.textTheme.bodyMediumEmphasized?.copyWith(
                  color: isDone
                      ? HabitStyle.onColor(color)
                      : colors.onSurface.withValues(
                          alpha: canToggle
                              ? 1
                              : isCurrentMonth
                              ? 0.4
                              : 0.2,
                        ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
