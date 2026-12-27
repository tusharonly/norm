import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:norm/src/core/database.dart';
import 'package:norm/src/models/habit_model.dart';
import 'package:norm/src/models/habit_shape.dart';
import 'package:norm/src/providers/habits_provider.dart';
import 'package:norm/src/services/widget_service.dart';
import 'package:norm/src/theme.dart';
import 'package:norm/src/utils/extensions.dart';
import 'package:norm/src/widgets/color_picker_row.dart';

HabitModel habit(String id, {int order = 0}) =>
    HabitModel(id: id, name: id, color: Colors.red, order: order);

/// Completes a habit the way the widget's background isolate does.
Future<void> completeInOtherIsolate(String path, String id, DateTime date) =>
    Isolate.run(() async {
      await AppDatabase.init(Directory(path));
      await AppDatabase.updateHabit(
        id,
        (habit) => habit.withCompletion(date, completed: true),
      );
    });

Future<void> completeManyInOtherIsolate(String path, int isolate) =>
    Isolate.run(() async {
      await AppDatabase.init(Directory(path));
      for (var i = 0; i < 25; i++) {
        await AppDatabase.updateHabit(
          'a',
          (habit) => habit.withCompletion(
            DateTime(2020 + isolate).addDays(i),
            completed: true,
          ),
        );
      }
    });

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final today = DateTime.now().addDays(0);
  final yesterday = today.addDays(-1);
  late Directory directory;

  setUp(() async {
    directory = Directory.systemTemp.createTempSync('norm_test');
    await AppDatabase.init(directory);
  });
  tearDown(() => directory.deleteSync(recursive: true));

  test('the app and the widget keep each other\'s changes', () async {
    await AppDatabase.saveHabit(habit('a'));
    final provider = HabitsProvider(await AppDatabase.getHabits());

    await completeInOtherIsolate(directory.path, 'a', yesterday);
    await provider.toggleHabitDone(id: 'a', date: today);
    await provider.reloadHabits();

    expect(provider.habits['a']!.isCompletedForDate(yesterday), isTrue);
    expect(provider.habits['a']!.isCompletedForDate(today), isTrue);
  });

  test('simultaneous changes from several isolates are all kept', () async {
    await AppDatabase.saveHabit(habit('a'));

    await Future.wait([
      for (var isolate = 0; isolate < 4; isolate++)
        completeManyInOtherIsolate(directory.path, isolate),
      for (var i = 0; i < 25; i++)
        AppDatabase.updateHabit(
          'a',
          (h) => h.withCompletion(today.addDays(-1000 - i), completed: true),
        ),
    ]);

    final saved = (await AppDatabase.getHabits())['a']!;
    expect(saved.completions, hasLength(4 * 25 + 25));
  });

  test('a lock left by a killed process is ignored', () async {
    File('${directory.path}/habits.isolate_lock')
      ..createSync()
      ..setLastModifiedSync(DateTime.now().subtract(Duration(minutes: 1)));
    expect(await AppDatabase.getHabits(), isEmpty);
  });

  test('a change made during a reload is not undone by it', () async {
    await AppDatabase.saveHabit(habit('a'));
    final provider = HabitsProvider(await AppDatabase.getHabits());

    final reload = provider.reloadHabits();
    final toggle = provider.toggleHabitDone(id: 'a', date: today);
    await Future.wait([reload, toggle]);

    expect(provider.habits['a']!.isCompletedForDate(today), isTrue);
  });

  test('new habits stay at the end after a reload', () async {
    await AppDatabase.saveHabit(habit('z', order: 0));
    await AppDatabase.saveHabit(habit('y', order: 4));
    final provider = HabitsProvider(await AppDatabase.getHabits());

    await provider.createHabit(name: 'new', description: '', color: Colors.red);
    await provider.reloadHabits();

    expect(provider.habits.values.map((h) => h.name), ['z', 'y', 'new']);
  });

  test('a moved habit stays there and keeps changes by the widget', () async {
    for (final (index, id) in ['a', 'b', 'c'].indexed) {
      await AppDatabase.saveHabit(habit(id, order: index));
    }
    final provider = HabitsProvider(await AppDatabase.getHabits());

    await completeInOtherIsolate(directory.path, 'a', today);
    final move = provider.moveHabit('a', 2);
    expect(provider.habits.keys, ['b', 'c', 'a']);
    await move;
    await provider.reloadHabits();
    expect(provider.habits.keys, ['b', 'c', 'a']);
    expect(provider.habits['a']!.isCompletedForDate(today), isTrue);

    await provider.moveHabit('a', 0);
    await provider.createHabit(name: 'new', description: '', color: Colors.red);
    await provider.reloadHabits();
    expect(provider.habits.values.map((h) => h.name), ['a', 'b', 'c', 'new']);
  });

  test('widget data has the dates completed in the last 7 days', () {
    final data = WidgetService.widgetData([
      habit('a')
          .withCompletion(today, completed: true)
          .withCompletion(today.addDays(-6), completed: true)
          .withCompletion(today.addDays(-7), completed: true),
    ], DateTime.now());

    expect(json.decode(data)['habits'][0]['completedDates'], [
      today.addDays(-6).onlydate,
      today.onlydate,
    ]);
  });

  test('widget data has what the widget draws', () {
    final data = WidgetService.widgetData([
      habit('a')
          .copyWith(color: AppColors.seedColor, shape: HabitShape.heart)
          .withCompletion(today, completed: true)
          .withCompletion(yesterday, completed: true),
    ], DateTime.now());

    final saved = json.decode(data)['habits'][0] as Map;
    expect(saved['color'], AppColors.seedColor.toARGB32());
    expect(saved['colorOnLight'], isNot(saved['color']));
    expect(saved['shape'], 'heart');
    expect(saved['streak'], 2);
    expect(saved['streakEnd'], today.addDays(2).onlydate);
  });

  test('the widget has a drawable for every shape', () {
    for (final shape in HabitShape.values) {
      final name = 'habit_shape_${shape.name}';
      expect(
        File('android/app/src/main/res/drawable/$name.xml').existsSync(),
        isTrue,
      );
      expect(
        File(
          'android/app/src/main/kotlin/com/tusharghige/norm/WidgetHabit.kt',
        ).readAsStringSync(),
        shape == HabitShape.cookie
            ? contains('R.drawable.$name')
            : contains('"${shape.name}" -> R.drawable.$name'),
      );
    }
  });

  testWidgets('a saved colour is shown as selected', (tester) async {
    // The last one was offered up to 0.4.0.
    final removed = HSLColor.fromAHSL(1.0, 90.0, 0.7, 0.6).toColor();
    for (final color in [
      for (final option in AppColors.habitColors) option.color,
      removed,
    ]) {
      final saved = HabitModel.fromJson(
        habit('a').copyWith(color: color).toJson(),
      );
      await tester.pumpWidget(
        MaterialApp(
          home: Material(
            child: ColorPickerRow(
              key: ValueKey(color),
              onColorSelected: (_) {},
              selectedColor: saved.color,
              shape: saved.shape,
            ),
          ),
        ),
      );
      expect(find.byType(Icon), findsOne, reason: '$color');
    }
  });
}
