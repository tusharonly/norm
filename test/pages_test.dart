import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:norm/src/haptics.dart';
import 'package:norm/src/models/habit_model.dart';
import 'package:norm/src/models/habit_shape.dart';
import 'package:norm/src/app.dart';
import 'package:norm/src/core/database.dart';
import 'package:norm/src/models/reminder_model.dart';
import 'package:norm/src/pages/create_or_edit_habit_page.dart';
import 'package:norm/src/pages/habit_details_page.dart';
import 'package:norm/src/pages/home_page.dart';
import 'package:norm/src/pages/settings_page.dart';
import 'package:norm/src/providers/habits_provider.dart';
import 'package:norm/src/providers/settings_provider.dart';
import 'package:norm/src/router.dart';
import 'package:norm/src/theme.dart';
import 'package:norm/src/utils/extensions.dart';
import 'package:norm/src/widgets/add_button.dart';
import 'package:norm/src/widgets/add_reminder_sheet.dart';
import 'package:norm/src/widgets/day_marker.dart';
import 'package:norm/src/widgets/habit_day_row.dart';
import 'package:norm/src/widgets/habit_history_tile.dart';
import 'package:norm/src/widgets/habit_row.dart';
import 'package:norm/src/widgets/tile_group.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:provider/provider.dart';

void main() {
  late Directory directory;
  late SettingsProvider settings;

  setUpAll(() async {
    directory = await Directory.systemTemp.createTemp('norm_pages_test');
    await AppDatabase.init(directory);
    settings = await SettingsProvider.load();
    PackageInfo.setMockInitialValues(
      appName: 'Norm',
      packageName: 'com.tusharghige.norm',
      version: '1.0.0',
      buildNumber: '1',
      buildSignature: '',
    );
    final font = FontLoader('Figtree')
      ..addFont(rootBundle.load('fonts/Figtree-Regular.ttf'));
    await font.load();
  });

  tearDownAll(() => directory.delete(recursive: true));

  final today = DateTime.now();
  var habit = HabitModel(
    id: 'a',
    name: 'Practise the piano before breakfast',
    description: 'Scales first',
    color: AppColors.habitColors[2].color,
    order: 0,
    interval: HabitInterval.weekly,
    targetFrequency: 3,
    reminders: [
      ReminderModel(id: 'r', hour: 7, minute: 30, selectedDays: [1, 3, 5]),
    ],
  );
  for (var day = 0; day < 40; day++) {
    habit = habit.withCompletion(today.addDays(-day), completed: true);
  }

  final pages = <String, Widget?>{
    'home': null,
    'details': HabitDetailsPage(habit: habit),
    'create': const CreateOrEditHabitPage(),
    'edit': CreateOrEditHabitPage(habit: habit),
    'settings': const SettingsPage(),
    'reminder sheet': const Material(child: AddReminderSheet()),
  };

  Future<void> pumpApp(WidgetTester tester, List<HabitModel> habits) =>
      tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider(
              create: (_) => HabitsProvider({for (final h in habits) h.id: h}),
            ),
            ChangeNotifierProvider.value(value: settings),
          ],
          child: const NormApp(),
        ),
      );

  for (final brightness in Brightness.values) {
    for (final textScale in [1.0, 2.0]) {
      for (final MapEntry(key: name, value: page) in pages.entries) {
        testWidgets('$name fits a small ${brightness.name} screen at '
            '${textScale}x text', (tester) async {
          tester.view.physicalSize = const Size(320, 640);
          tester.view.devicePixelRatio = 1;
          tester.platformDispatcher.platformBrightnessTestValue = brightness;
          tester.platformDispatcher.textScaleFactorTestValue = textScale;
          addTearDown(tester.view.reset);
          addTearDown(tester.platformDispatcher.clearAllTestValues);

          await pumpApp(tester, [habit]);
          if (page != null) AppRouter.push(page);
          await tester.pumpAndSettle();

          // Lay out everything further down the page as well.
          if (find.byType(Scrollable).evaluate().isNotEmpty) {
            await tester.drag(
              find.byType(Scrollable).first,
              const Offset(0, -2000),
            );
            await tester.pumpAndSettle();
          }
          expect(tester.takeException(), isNull);
        });
      }
    }
  }

  for (final view in HomeView.values) {
    for (final textScale in [1.0, 2.0]) {
      testWidgets('the ${view.name} view fits a small screen at ${textScale}x '
          'text and ticks off today', (tester) async {
        tester.view.physicalSize = const Size(320, 640);
        tester.view.devicePixelRatio = 1;
        tester.platformDispatcher.textScaleFactorTestValue = textScale;
        addTearDown(tester.view.reset);
        addTearDown(tester.platformDispatcher.clearAllTestValues);
        await tester.runAsync(() => settings.setHomeView(view));
        addTearDown(
          () => tester.runAsync(() => settings.setHomeView(HomeView.week)),
        );

        await pumpApp(tester, [habit]);
        await tester.pumpAndSettle();
        final provider = tester
            .element(find.byType(HomePage))
            .read<HabitsProvider>();
        expect(provider.habits['a']!.isCompletedForDate(today), isTrue);

        await tester.tap(find.byType(DayMarker).last);
        await tester.pumpAndSettle();
        expect(provider.habits['a']!.isCompletedForDate(today), isFalse);
        expect(tester.takeException(), isNull);
      });
    }
  }

  for (final view in HomeView.values) {
    testWidgets('a long press reorders habits in the ${view.name} view', (
      tester,
    ) async {
      await tester.runAsync(() => settings.setHomeView(view));
      addTearDown(
        () => tester.runAsync(() => settings.setHomeView(HomeView.week)),
      );
      await pumpApp(tester, [
        for (final (index, id) in ['a', 'b', 'c'].indexed)
          HabitModel(
            id: id,
            name: id,
            color: AppColors.seedColor,
            order: index,
          ),
      ]);
      await tester.pumpAndSettle();
      final provider = tester
          .element(find.byType(HomePage))
          .read<HabitsProvider>();

      final drag = await tester.startGesture(tester.getCenter(find.text('a')));
      await tester.pump(const Duration(milliseconds: 600));
      final distance =
          tester.getCenter(find.text('c')).dy -
          tester.getCenter(find.text('b')).dy;
      for (var step = 0; step < 10; step++) {
        await drag.moveBy(Offset(0, distance * 0.12));
        await tester.pump(const Duration(milliseconds: 50));
      }
      await tester.pumpAndSettle();

      // The habit that is now on top gets the rounded corners of the block.
      final tile = find.ancestor(
        of: find.text('b'),
        matching: find.byType(GroupedTile),
      );
      final corner = tester.getTopLeft(tile);
      final image = (await tester.runAsync(
        () => captureImage(tester.element(find.byType(NormApp))),
      ))!;
      final pixels = (await tester.runAsync(image.toByteData))!;
      int colorAt(Offset position) {
        final pixel = position * tester.view.devicePixelRatio;
        return pixels.getUint32(
          4 * (pixel.dy.toInt() * image.width + pixel.dx.toInt()),
        );
      }

      final background = colorAt(corner + const Offset(-6, 4));
      expect(colorAt(corner + const Offset(4, 4)), background);
      expect(colorAt(corner + const Offset(40, 4)), isNot(background));
      image.dispose();

      await tester.runAsync(() async {
        await drag.up();
        await Future<void>.delayed(const Duration(milliseconds: 50));
      });
      await tester.pumpAndSettle();

      expect(provider.habits.keys, ['b', 'a', 'c']);
      expect(find.byType(HabitDetailsPage), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('the toolbar switches between the home views', (tester) async {
    addTearDown(
      () => tester.runAsync(() => settings.setHomeView(HomeView.week)),
    );
    await pumpApp(tester, [habit]);
    await tester.pumpAndSettle();
    expect(find.byType(HabitRow), findsOne);

    for (final (label, view, row) in [
      ('History', HomeView.history, HabitHistoryTile),
      ('Day', HomeView.day, HabitDayRow),
      ('Week', HomeView.week, HabitRow),
    ]) {
      await tester.runAsync(() async {
        await tester.tap(
          find.byWidgetPredicate((w) => w is Tooltip && w.message == label),
        );
        await Future<void>.delayed(const Duration(milliseconds: 50));
      });
      await tester.pumpAndSettle();
      expect(settings.homeView, view);
      expect(find.byType(row), findsOne);
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('ticking off a day feels different from undoing it', (
    tester,
  ) async {
    final felt = <Object?>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'HapticFeedback.vibrate') felt.add(call.arguments);
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );

    await pumpApp(tester, [habit]);
    await tester.pumpAndSettle();
    for (var i = 0; i < 2; i++) {
      await tester.tap(find.byType(DayMarker).last);
      await tester.pumpAndSettle();
    }
    expect(felt, [
      'HapticFeedbackType.selectionClick',
      'HapticFeedbackType.heavyImpact',
    ]);
  });

  testWidgets('haptics can be turned off', (tester) async {
    addTearDown(() => tester.runAsync(() => settings.setHaptics(true)));
    final sent = <String>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        sent.add(call.method);
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    final channel = MethodChannel(
      SystemChannels.platform.name,
      SystemChannels.platform.codec,
      HapticsFilter(tester.binding.defaultBinaryMessenger),
    );

    await pumpApp(tester, [habit]);
    AppRouter.push(const SettingsPage());
    await tester.pumpAndSettle();
    for (final enabled in [false, true]) {
      await tester.runAsync(() async {
        await tester.tap(find.byType(Switch));
        await Future<void>.delayed(const Duration(milliseconds: 50));
      });
      await tester.pumpAndSettle();
      expect(settings.haptics, enabled);
      expect(tester.widget<Switch>(find.byType(Switch)).value, enabled);

      sent.clear();
      await channel.invokeMethod<void>('HapticFeedback.vibrate');
      await channel.invokeMethod<void>('SystemSound.play');
      expect(sent, [
        if (enabled) 'HapticFeedback.vibrate',
        'SystemSound.play',
      ]);
    }
  });

  testWidgets('the add button changes shape while pressed', (tester) async {
    await pumpApp(tester, []);
    ShapeBorder? shape() => tester
        .widget<Material>(
          find.descendant(
            of: find.byType(AddButton),
            matching: find.byType(Material),
          ),
        )
        .shape;
    final circle = MaterialShapeBorder(shape: MaterialShapes.circle);
    expect(shape(), circle);

    final press = await tester.startGesture(
      tester.getCenter(find.byType(AddButton)),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 460));
    expect(shape(), MaterialShapeBorder(shape: MaterialShapes.cookie9Sided));

    // Moving away releases the button without pressing it.
    await press.moveBy(const Offset(-200, -200));
    await press.up();
    await tester.pump(const Duration(milliseconds: 210));
    await tester.pumpAndSettle();
    expect(shape(), circle);

    await tester.tap(find.byType(AddButton));
    await tester.pumpAndSettle();
    expect(find.byType(CreateOrEditHabitPage), findsOne);
  });

  testWidgets('a new habit is blue and gets the picked shape', (tester) async {
    await pumpApp(tester, []);
    final provider = tester
        .element(find.byType(HomePage))
        .read<HabitsProvider>();
    await tester.tap(find.byType(AddButton));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'Run');
    final heart = find.bySemanticsLabel('Heart');
    await tester.scrollUntilVisible(
      heart,
      200,
      scrollable: find
          .descendant(
            of: find.byType(ListView),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.pumpAndSettle();
    await tester.tap(heart);
    await tester.pumpAndSettle();
    await tester.runAsync(() async {
      await tester.tap(find.text('Create habit'));
      await Future<void>.delayed(const Duration(milliseconds: 200));
    });
    await tester.pumpAndSettle();

    final created = provider.habits.values.single;
    expect(created.color, AppColors.seedColor);
    expect(created.shape, HabitShape.heart);
  });

  testWidgets('home without habits invites to add one', (tester) async {
    await pumpApp(tester, []);
    expect(find.text('Start with one habit'), findsOne);
  });
}
