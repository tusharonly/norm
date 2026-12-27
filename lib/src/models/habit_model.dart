import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import 'package:norm/src/models/habit_shape.dart';
import 'package:norm/src/models/reminder_model.dart';
import 'package:norm/src/utils/extensions.dart';

enum HabitInterval { daily, weekly, monthly }

class HabitModel {
  final String id;
  final String name;
  final String description;
  final Color color;
  final HabitShape shape;
  final int order;
  final int numberOfCompletionsPerDay;
  final Map<String, CompletionModel> completions;
  final HabitInterval interval;
  final int targetFrequency;
  final List<ReminderModel> reminders;

  HabitModel({
    required this.id,
    required this.name,
    this.description = '',
    required this.color,
    this.shape = HabitShape.cookie,
    required this.order,
    this.numberOfCompletionsPerDay = 1,
    this.completions = const {},
    this.interval = HabitInterval.daily,
    this.targetFrequency = 1,
    this.reminders = const [],
  });

  /// Keys [habits] by id in display order.
  static Map<String, HabitModel> sorted(Iterable<HabitModel> habits) {
    final list = habits.toList()
      ..sort((a, b) {
        final byOrder = a.order.compareTo(b.order);
        return byOrder != 0 ? byOrder : a.id.compareTo(b.id);
      });
    return {for (final habit in list) habit.id: habit};
  }

  HabitModel withCompletion(DateTime date, {required bool completed}) {
    final updated = {...completions};
    if (completed) {
      updated[date.onlydate] = CompletionModel(
        date: date.onlydate,
        numberOfCompletions: numberOfCompletionsPerDay,
      );
    } else {
      updated.remove(date.onlydate);
    }
    return copyWith(completions: updated);
  }

  bool isCompletedForDate(DateTime date) {
    if (completions[date.onlydate] == null) return false;
    return completions[date.onlydate]!.numberOfCompletions >=
        numberOfCompletionsPerDay;
  }

  /// How often the habit was done in the day, week or month that [date] is in,
  /// up to that date.
  int completionsInPeriodOf(DateTime date) {
    final day = date.addDays(0);
    final start = switch (interval) {
      HabitInterval.daily => day,
      HabitInterval.weekly => day.addDays(1 - day.weekday),
      HabitInterval.monthly => day.addDays(1 - day.day),
    };
    return _countCompletionsInPeriod(start, day);
  }

  int get currentStreak => streakOn(DateTime.now());

  /// The day the streak of [date] ends if the habit isn't done again.
  DateTime streakEndAfter(DateTime date) {
    final day = date.addDays(0);
    final start = switch (interval) {
      HabitInterval.daily => day,
      HabitInterval.weekly => day.addDays(1 - day.weekday),
      HabitInterval.monthly => day.addDays(1 - day.day),
    };
    DateTime after(int periods) => switch (interval) {
      HabitInterval.daily => start.addDays(periods),
      HabitInterval.weekly => start.addDays(7 * periods),
      HabitInterval.monthly => DateTime(start.year, start.month + periods),
    };
    final target = interval == HabitInterval.daily ? 1 : targetFrequency;
    final isMet =
        _countCompletionsInPeriod(start, after(1).addDays(-1)) >= target;
    return after(isMet ? 2 : 1);
  }

  int streakOn(DateTime date) {
    if (completions.isEmpty) return 0;

    int streak = 0;
    final now = date.addDays(0);

    if (interval == HabitInterval.daily) {
      bool todayCompleted = isCompletedForDate(now);
      DateTime checkDate = now;

      if (!todayCompleted) {
        checkDate = now.addDays(-1);
        if (!isCompletedForDate(checkDate)) {
          return 0;
        }
      }

      while (true) {
        if (isCompletedForDate(checkDate)) {
          streak++;
          checkDate = checkDate.addDays(-1);
        } else {
          break;
        }
      }
    } else if (interval == HabitInterval.weekly) {
      DateTime currentWeekStart = now.addDays(1 - now.weekday);
      int currentWeekCount = _countCompletionsInPeriod(
        currentWeekStart,
        currentWeekStart.addDays(6),
      );

      DateTime checkWeekStart = currentWeekStart;

      if (currentWeekCount >= targetFrequency) {
        streak++;
      }

      checkWeekStart = checkWeekStart.addDays(-7);

      while (true) {
        int count = _countCompletionsInPeriod(
          checkWeekStart,
          checkWeekStart.addDays(6),
        );
        if (count >= targetFrequency) {
          streak++;
          checkWeekStart = checkWeekStart.addDays(-7);
        } else {
          break;
        }
      }
    } else if (interval == HabitInterval.monthly) {
      DateTime currentMonthStart = DateTime(now.year, now.month, 1);
      DateTime nextMonthStart = DateTime(now.year, now.month + 1, 1);
      int currentMonthCount = _countCompletionsInPeriod(
        currentMonthStart,
        nextMonthStart.addDays(-1),
      );

      DateTime checkMonthStart = currentMonthStart;

      if (currentMonthCount >= targetFrequency) {
        streak++;
      }

      checkMonthStart = DateTime(
        checkMonthStart.year,
        checkMonthStart.month - 1,
        1,
      );

      while (true) {
        DateTime checkMonthEnd = DateTime(
          checkMonthStart.year,
          checkMonthStart.month + 1,
          1,
        ).addDays(-1);
        int count = _countCompletionsInPeriod(checkMonthStart, checkMonthEnd);

        if (count >= targetFrequency) {
          streak++;
          checkMonthStart = DateTime(
            checkMonthStart.year,
            checkMonthStart.month - 1,
            1,
          );
        } else {
          break;
        }
      }
    }

    return streak;
  }

  int get longestStreak {
    if (completions.isEmpty) return 0;

    final dateFormat = DateFormat('dd-MM-yyyy');
    final sortedDates =
        completions.keys.map((e) => dateFormat.parse(e)).toList()
          ..sort((a, b) => a.compareTo(b));

    int maxStreak = 0;
    int currentStreak = 0;

    if (interval == HabitInterval.daily) {
      DateTime? lastDate;
      for (var date in sortedDates) {
        if (lastDate != null && date == lastDate.addDays(1)) {
          currentStreak++;
        } else {
          currentStreak = 1;
        }
        lastDate = date;
        if (currentStreak > maxStreak) maxStreak = currentStreak;
      }
    } else if (interval == HabitInterval.weekly) {
      if (sortedDates.isEmpty) return 0;

      DateTime firstDate = sortedDates.first;
      DateTime lastDate = sortedDates.last;

      DateTime start = firstDate.addDays(1 - firstDate.weekday);
      DateTime end = lastDate.addDays(7 - lastDate.weekday);

      int currentRun = 0;

      while (start.isBefore(end) || start.isAtSameMomentAs(end)) {
        DateTime weekEnd = start.addDays(6);
        int count = _countCompletionsInPeriod(start, weekEnd);

        if (count >= targetFrequency) {
          currentRun++;
        } else {
          currentRun = 0;
        }

        if (currentRun > maxStreak) maxStreak = currentRun;
        start = start.addDays(7);
      }
    } else if (interval == HabitInterval.monthly) {
      if (sortedDates.isEmpty) return 0;

      DateTime firstDate = sortedDates.first;
      DateTime lastDate = sortedDates.last;

      DateTime start = DateTime(firstDate.year, firstDate.month, 1);
      DateTime end = DateTime(
        lastDate.year,
        lastDate.month + 1,
        1,
      ).addDays(-1);

      int currentRun = 0;

      while (start.isBefore(end) || start.isAtSameMomentAs(end)) {
        DateTime monthEnd = DateTime(
          start.year,
          start.month + 1,
          1,
        ).addDays(-1);
        int count = _countCompletionsInPeriod(start, monthEnd);

        if (count >= targetFrequency) {
          currentRun++;
        } else {
          currentRun = 0;
        }

        if (currentRun > maxStreak) maxStreak = currentRun;
        start = DateTime(start.year, start.month + 1, 1);
      }
    }

    return maxStreak;
  }

  int _countCompletionsInPeriod(DateTime start, DateTime end) {
    int count = 0;
    for (var date = start; !date.isAfter(end); date = date.addDays(1)) {
      if (isCompletedForDate(date)) {
        count++;
      }
    }
    return count;
  }

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'id': id,
      'name': name,
      'description': description,
      'color': color.toARGB32(),
      'shape': shape.name,
      'order': order,
      'numberOfCompletionsPerDay': numberOfCompletionsPerDay,
      'completions': completions.map(
        (key, value) => MapEntry(key, value.toMap()),
      ),
      'interval': interval.index,
      'targetFrequency': targetFrequency,
      'reminders': reminders.map((r) => r.toMap()).toList(),
    };
  }

  factory HabitModel.fromMap(Map<String, dynamic> map) {
    return HabitModel(
      id: map['id'] as String,
      name: map['name'] as String,
      description: map['description'] ?? '',
      color: Color(map['color'] as int),
      // Not saved before 0.5.0.
      shape: HabitShape.values.asNameMap()[map['shape']] ?? HabitShape.cookie,
      order: map['order'] as int,
      numberOfCompletionsPerDay: map['numberOfCompletionsPerDay'] as int,
      completions: Map<String, CompletionModel>.from(
        map['completions']?.map(
          (key, value) => MapEntry(key, CompletionModel.fromMap(value)),
        ),
      ),
      interval: HabitInterval.values[map['interval'] ?? 0],
      targetFrequency: map['targetFrequency'] ?? 1,
      reminders: map['reminders'] != null
          ? List<ReminderModel>.from(
              (map['reminders'] as List).map(
                (r) => ReminderModel.fromMap(r as Map<String, dynamic>),
              ),
            )
          : [],
    );
  }

  String toJson() => json.encode(toMap());

  factory HabitModel.fromJson(String source) =>
      HabitModel.fromMap(json.decode(source) as Map<String, dynamic>);

  HabitModel copyWith({
    String? name,
    String? description,
    Color? color,
    HabitShape? shape,
    int? order,
    List<String>? history,
    int? numberOfCompletionsPerDay,
    Map<String, CompletionModel>? completions,
    HabitInterval? interval,
    int? targetFrequency,
    List<ReminderModel>? reminders,
  }) {
    return HabitModel(
      id: id,
      name: name ?? this.name,
      description: description ?? this.description,
      color: color ?? this.color,
      shape: shape ?? this.shape,
      order: order ?? this.order,
      numberOfCompletionsPerDay:
          numberOfCompletionsPerDay ?? this.numberOfCompletionsPerDay,
      completions: completions ?? this.completions,
      interval: interval ?? this.interval,
      targetFrequency: targetFrequency ?? this.targetFrequency,
      reminders: reminders ?? this.reminders,
    );
  }
}

class CompletionModel {
  final String date;
  final int numberOfCompletions;

  CompletionModel({
    required this.date,
    required this.numberOfCompletions,
  });

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'date': date,
      'numberOfCompletions': numberOfCompletions,
    };
  }

  factory CompletionModel.fromMap(Map<String, dynamic> map) {
    return CompletionModel(
      date: map['date'] as String,
      numberOfCompletions: map['numberOfCompletions'] as int,
    );
  }

  String toJson() => json.encode(toMap());

  factory CompletionModel.fromJson(String source) =>
      CompletionModel.fromMap(json.decode(source) as Map<String, dynamic>);
}
