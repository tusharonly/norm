import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:norm/src/core/database.dart';
import 'package:norm/src/models/habit_model.dart';
import 'package:norm/src/models/habit_shape.dart';
import 'package:norm/src/models/reminder_model.dart';
import 'package:norm/src/services/import_export_service.dart';
import 'package:norm/src/services/notification_service.dart';
import 'package:norm/src/services/widget_service.dart';
import 'package:uuid/uuid.dart';

class HabitsProvider extends ChangeNotifier {
  HabitsProvider(this.habits);

  Map<String, HabitModel> habits;
  final _notificationService = NotificationService();
  final _importExportService = ImportExportService();
  int _changes = 0;

  Future<void> reloadHabits() async {
    // Changes made while loading are not in the result yet, so load again.
    int changesBefore;
    Map<String, HabitModel> loaded;
    do {
      changesBefore = _changes;
      loaded = await AppDatabase.getHabits();
    } while (changesBefore != _changes);

    habits = loaded;
    notifyListeners();
  }

  int get _nextOrder =>
      habits.values.fold(-1, (last, habit) => max(last, habit.order)) + 1;

  void _setHabit(HabitModel habit) {
    _changes++;
    habits[habit.id] = habit;
    notifyListeners();
  }

  Future<void> createHabit({
    required String name,
    required String description,
    required Color color,
    HabitShape shape = HabitShape.cookie,
    HabitInterval interval = HabitInterval.daily,
    int targetFrequency = 1,
    List<ReminderModel> reminders = const [],
  }) async {
    final habit = HabitModel(
      id: Uuid().v4(),
      name: name,
      description: description,
      color: color,
      shape: shape,
      order: _nextOrder,
      interval: interval,
      targetFrequency: targetFrequency,
      reminders: reminders,
    );
    _setHabit(habit);
    await AppDatabase.saveHabit(habit);

    await WidgetService.updateWidget(habits);

    if (reminders.isNotEmpty) {
      await _notificationService.scheduleHabitReminders(habit);
    }
  }

  /// Saves everything about [habit] except its completions, which only
  /// [toggleHabitDone] and the home screen widget change.
  Future<void> editHabit(HabitModel habit) async {
    _setHabit(
      habit.copyWith(
        completions: habits[habit.id]?.completions ?? habit.completions,
      ),
    );
    await AppDatabase.updateHabit(
      habit.id,
      (stored) => habit.copyWith(completions: stored.completions),
    );

    await WidgetService.updateWidget(habits);

    await _notificationService.scheduleHabitReminders(habit);
  }

  Future<void> toggleHabitDone({
    required String id,
    required DateTime date,
  }) async {
    final habit = habits[id];
    if (habit == null) return;

    final completed = !habit.isCompletedForDate(date);
    _setHabit(habit.withCompletion(date, completed: completed));
    await AppDatabase.updateHabit(
      id,
      (stored) => stored.withCompletion(date, completed: completed),
    );

    await WidgetService.updateWidget(habits);
  }

  /// Moves a habit to [newIndex] in the list, counted without the habit itself.
  Future<void> moveHabit(String id, int newIndex) async {
    final habit = habits[id];
    if (habit == null) return;

    final moved = habits.values.toList()
      ..remove(habit)
      ..insert(newIndex, habit);
    _changes++;
    habits = {
      for (final (index, habit) in moved.indexed)
        habit.id: habit.copyWith(order: index),
    };
    notifyListeners();
    await AppDatabase.saveOrder([for (final habit in moved) habit.id]);

    await WidgetService.updateWidget(habits);
  }

  Future<void> deleteHabit(String id) async {
    _changes++;
    habits.remove(id);
    notifyListeners();
    await AppDatabase.deleteHabit(id);

    await WidgetService.updateWidget(habits);

    await _notificationService.cancelHabitReminders(id);
  }

  Future<String?> exportHabits() async {
    try {
      final habitsList = habits.values.toList();
      final filePath = await _importExportService.exportHabits(habitsList);
      return filePath;
    } catch (e) {
      debugPrint('Error in exportHabits: $e');
      return null;
    }
  }

  Future<String?> importHabits() async {
    try {
      debugPrint('Starting habit import...');
      final importedHabits = await _importExportService.importHabits();
      debugPrint('Imported ${importedHabits.length} habits');

      // Known habits keep their place in the list and new ones go to the end.
      for (final imported in HabitModel.sorted(importedHabits).values) {
        final habit = imported.copyWith(
          order: habits[imported.id]?.order ?? _nextOrder,
        );
        _setHabit(habit);
        await AppDatabase.saveHabit(habit);
      }

      await WidgetService.updateWidget(habits);

      if (importedHabits.any((habit) => habit.reminders.isNotEmpty)) {
        await _notificationService.requestPermissions();
      }
      for (final habit in importedHabits) {
        await _notificationService.scheduleHabitReminders(habit);
      }

      return null;
    } catch (e) {
      debugPrint('Error in importHabits: $e');
      return e.toString().replaceFirst('Exception: ', '');
    }
  }
}
