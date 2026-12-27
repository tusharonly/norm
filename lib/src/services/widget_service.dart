import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:home_widget/home_widget.dart';
import 'package:norm/src/models/habit_model.dart';
import 'package:norm/src/theme.dart';
import 'package:norm/src/utils/extensions.dart';

class WidgetService {
  static const String _androidWidgetName = 'HabitWidgetProvider';

  static Future<void> updateWidget(Map<String, HabitModel> habits) async {
    try {
      final today = DateTime.now();

      await HomeWidget.saveWidgetData<String>(
        'habits_data',
        widgetData(habits.values, today),
      );
      await HomeWidget.updateWidget(androidName: _androidWidgetName);

      // The widget works out the current week when it draws, so it has to be
      // redrawn when the day changes.
      await HomeWidget.scheduleWidgetUpdates(
        [for (var day = 1; day <= 30; day++) today.addDays(day)],
        androidName: _androidWidgetName,
      );
    } catch (e, stackTrace) {
      debugPrint('Error updating widget: $e\n$stackTrace');
    }
  }

  /// JSON read by WidgetHabit.kt, with the dates completed in the last 7 days.
  @visibleForTesting
  static String widgetData(Iterable<HabitModel> habits, DateTime today) {
    return json.encode({
      'habits': [
        for (final habit in habits)
          {
            'id': habit.id,
            'name': habit.name,
            'color': habit.color.toARGB32(),
            'colorOnLight': HabitStyle.onLightTheme(habit.color).toARGB32(),
            'shape': habit.shape.name,
            'streak': habit.streakOn(today),
            'streakEnd': habit.streakEndAfter(today).onlydate,
            'completedDates': [
              for (var day = -6; day <= 0; day++)
                if (habit.isCompletedForDate(today.addDays(day)))
                  today.addDays(day).onlydate,
            ],
          },
      ],
    });
  }
}
