import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:norm/src/models/habit_model.dart';
import 'package:norm/src/models/habit_shape.dart';
import 'package:norm/src/utils/extensions.dart';

HabitModel habit({
  String id = 'id',
  int order = 0,
  HabitInterval interval = HabitInterval.daily,
  int targetFrequency = 1,
  Iterable<DateTime> done = const [],
}) {
  var habit = HabitModel(
    id: id,
    name: id,
    color: Colors.red,
    order: order,
    interval: interval,
    targetFrequency: targetFrequency,
  );
  for (final date in done) {
    habit = habit.withCompletion(date, completed: true);
  }
  return habit;
}

void main() {
  final today = DateTime.now().addDays(0);

  test('sorted lists habits by order, not id', () {
    final sorted = HabitModel.sorted([
      habit(id: 'a', order: 2),
      habit(id: 'b', order: 0),
      habit(id: 'c', order: 1),
    ]);
    expect(sorted.keys, ['b', 'c', 'a']);
  });

  test('withCompletion marks and unmarks only the given date', () {
    final marked = habit(done: [today, today.addDays(-1)]);
    final unmarked = marked.withCompletion(today, completed: false);
    expect(marked.isCompletedForDate(today), isTrue);
    expect(unmarked.isCompletedForDate(today), isFalse);
    expect(unmarked.isCompletedForDate(today.addDays(-1)), isTrue);
  });

  test('completionsInPeriodOf counts from the start of the week or month', () {
    final done = [
      DateTime(2026, 2, 28),
      DateTime(2026, 3, 1),
      DateTime(2026, 3, 2),
      DateTime(2026, 3, 4),
    ];
    int count(HabitInterval interval, DateTime date) =>
        habit(interval: interval, done: done).completionsInPeriodOf(date);

    final sunday = DateTime(2026, 3, 8, 15);
    expect(count(HabitInterval.weekly, sunday), 2);
    expect(count(HabitInterval.weekly, sunday.addDays(1)), 0);
    expect(count(HabitInterval.monthly, sunday), 3);
    expect(count(HabitInterval.daily, sunday), 0);
    expect(count(HabitInterval.daily, DateTime(2026, 3, 4)), 1);
  });

  test('a habit survives a JSON round trip', () {
    final original = habit(done: [today]).copyWith(shape: HabitShape.heart);
    expect(HabitModel.fromMap(original.toMap()).shape, HabitShape.heart);
    expect(HabitModel.fromJson(original.toJson()).toMap(), original.toMap());
  });

  test(
    'a habit saved without a shape, or with an unknown one, still loads',
    () {
      final saved = habit().toMap();
      for (final map in [
        {...saved}..remove('shape'),
        {...saved, 'shape': 'unknown'},
      ]) {
        expect(HabitModel.fromMap(map).shape, HabitShape.cookie);
      }
    },
  );

  test('streakEndAfter is the first day without the streak', () {
    for (final interval in HabitInterval.values) {
      for (final target in [1, 2]) {
        final h = habit(
          interval: interval,
          targetFrequency: interval == HabitInterval.daily ? 1 : target,
          done: [for (var day = 1; day <= 31; day++) DateTime(2026, 1, day)],
        );
        for (var day = 1; day <= 31; day++) {
          final date = DateTime(2026, 1, day);
          final upToDate = habit(
            interval: interval,
            targetFrequency: h.targetFrequency,
            done: [for (var d = 1; d <= day; d++) DateTime(2026, 1, d)],
          );
          final streak = upToDate.streakOn(date);
          if (streak == 0) continue;
          final end = upToDate.streakEndAfter(date);
          final reason = '$interval $target $date';
          expect(upToDate.streakOn(end.addDays(-1)), streak, reason: reason);
          expect(upToDate.streakOn(end), 0, reason: reason);
        }
      }
    }
  });

  group('daily streak', () {
    test('spans a whole year, including daylight saving changes', () {
      final h = habit(done: [for (var i = 0; i < 400; i++) today.addDays(-i)]);
      expect(h.currentStreak, 400);
      expect(h.longestStreak, 400);
    });

    test('is kept until the end of today', () {
      final h = habit(done: [today.addDays(-1), today.addDays(-2)]);
      expect(h.currentStreak, 2);
    });

    test('is broken by a missed day', () {
      final h = habit(
        done: [today, for (var i = 2; i < 7; i++) today.addDays(-i)],
      );
      expect(h.currentStreak, 1);
      expect(h.longestStreak, 5);
    });
  });

  test('weekly streak counts weeks that reach the target', () {
    final monday = today.addDays(1 - today.weekday);
    final h = habit(
      interval: HabitInterval.weekly,
      targetFrequency: 2,
      done: [
        for (var week = 1; week <= 3; week++) ...[
          monday.addDays(-7 * week),
          monday.addDays(-7 * week + 6),
        ],
      ],
    );
    expect(h.currentStreak, 3);
    expect(h.longestStreak, 3);
  });

  test('monthly streak counts months that reach the target', () {
    final h = habit(
      interval: HabitInterval.monthly,
      targetFrequency: 2,
      done: [
        for (var month = 1; month <= 4; month++) ...[
          DateTime(today.year, today.month - month, 1),
          DateTime(today.year, today.month - month + 1, 0),
        ],
      ],
    );
    expect(h.currentStreak, 4);
    expect(h.longestStreak, 4);
  });
}
