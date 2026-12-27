import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:norm/src/models/habit_model.dart';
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

  test('a habit survives a JSON round trip', () {
    final original = habit(done: [today]);
    expect(HabitModel.fromJson(original.toJson()).toMap(), original.toMap());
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
