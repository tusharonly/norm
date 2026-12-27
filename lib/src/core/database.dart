import 'dart:io';

import 'package:hive_ce_flutter/hive_flutter.dart';
import 'package:norm/src/models/habit_model.dart';
import 'package:path_provider/path_provider.dart';

/// Habit storage shared by the app and the home screen widget.
///
/// The widget's background callback runs in its own isolate, and an open Hive
/// box caches its contents per isolate. Every operation therefore opens the
/// box, does its work and closes it again, so neither side can read or write
/// back stale habits. A lock file keeps the two from doing so at the same time.
class AppDatabase {
  static const _boxName = 'habits';

  /// Operations take milliseconds, so an older lock is from a killed process.
  static const _staleLockAge = Duration(seconds: 2);

  static Future<void> _pending = Future.value();
  static late File _lock;

  /// Stores habits in [directory], by default the app's documents directory.
  static Future<void> init([Directory? directory]) async {
    directory ??= await getApplicationDocumentsDirectory();
    Hive.init(directory.path);
    _lock = File('${directory.path}/$_boxName.isolate_lock');
  }

  static Future<void> _acquireLock() async {
    while (true) {
      try {
        // Fails if the file exists, also when another isolate just created it.
        _lock.createSync(exclusive: true);
        return;
      } on PathExistsException {
        final stat = _lock.statSync();
        if (stat.type != FileSystemEntityType.notFound &&
            DateTime.now().difference(stat.modified).abs() > _staleLockAge) {
          _releaseLock();
        } else {
          await Future.delayed(const Duration(milliseconds: 5));
        }
      }
    }
  }

  static void _releaseLock() {
    try {
      _lock.deleteSync();
    } on PathNotFoundException {
      // Already released.
    }
  }

  static Future<T> _withBox<T>(Future<T> Function(Box box) action) {
    final result = _pending.then((_) async {
      await _acquireLock();
      try {
        final box = await Hive.openBox(_boxName);
        try {
          return await action(box);
        } finally {
          await box.close();
        }
      } finally {
        _releaseLock();
      }
    });
    _pending = result.then((_) {}, onError: (_) {});
    return result;
  }

  static Future<void> saveHabit(HabitModel habit) =>
      _withBox((box) => box.put(habit.id, habit.toJson()));

  /// Applies [update] to the stored version of the habit and saves the result.
  ///
  /// Returns null if the habit no longer exists.
  static Future<HabitModel?> updateHabit(
    String id,
    HabitModel Function(HabitModel stored) update,
  ) => _withBox((box) async {
    final json = box.get(id);
    if (json == null) return null;
    final habit = update(HabitModel.fromJson(json));
    await box.put(id, habit.toJson());
    return habit;
  });

  /// All habits, in the order they should be listed.
  static Future<Map<String, HabitModel>> getHabits() => _withBox((box) async {
    final habits = [for (final json in box.values) HabitModel.fromJson(json)];
    return HabitModel.sorted(habits);
  });

  /// Lists the stored habits in the order of [ids] from now on.
  static Future<void> saveOrder(List<String> ids) => _withBox((box) async {
    await box.putAll({
      for (final (index, id) in ids.indexed)
        if (box.get(id) case final json?)
          id: HabitModel.fromJson(json).copyWith(order: index).toJson(),
    });
  });

  static Future<void> deleteHabit(String id) =>
      _withBox((box) => box.delete(id));
}
