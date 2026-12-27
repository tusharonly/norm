import 'dart:isolate';
import 'dart:ui';

import 'package:home_widget/home_widget.dart';
import 'package:material_ui/material_ui.dart';
import 'package:norm/src/app.dart';
import 'package:norm/src/core/database.dart';
import 'package:norm/src/haptics.dart';
import 'package:norm/src/providers/habits_provider.dart';
import 'package:norm/src/providers/settings_provider.dart';
import 'package:norm/src/services/notification_service.dart';
import 'package:norm/src/services/widget_service.dart';
import 'package:norm/src/utils/extensions.dart';
import 'package:provider/provider.dart';

/// Port the widget's background isolate uses to tell a running app to reload.
const _habitsChangedPort = 'norm_habits_changed';

Future<void> main() async {
  HapticsBinding();

  await AppDatabase.init();
  final provider = HabitsProvider(await AppDatabase.getHabits());
  final settingsProvider = await SettingsProvider.load();

  await NotificationService().initialize();

  HomeWidget.registerInteractivityCallback(backgroundCallback);

  final habitsChanged = ReceivePort()..listen((_) => provider.reloadHabits());
  IsolateNameServer.removePortNameMapping(_habitsChangedPort);
  IsolateNameServer.registerPortWithName(
    habitsChanged.sendPort,
    _habitsChangedPort,
  );

  WidgetService.updateWidget(provider.habits);

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: provider),
        ChangeNotifierProvider.value(value: settingsProvider),
      ],
      child: NormApp(),
    ),
  );
}

/// Handles taps on the home screen widget, in a separate isolate.
@pragma('vm:entry-point')
Future<void> backgroundCallback(Uri? uri) async {
  final habitId = uri?.queryParameters['habitId'];
  final date = DateTimeExtension.tryParseOnlydate(uri?.queryParameters['date']);
  if (habitId == null || date == null) return;

  WidgetsFlutterBinding.ensureInitialized();
  await AppDatabase.init();

  await AppDatabase.updateHabit(
    habitId,
    (habit) => habit.withCompletion(
      date,
      completed: !habit.isCompletedForDate(date),
    ),
  );

  await WidgetService.updateWidget(await AppDatabase.getHabits());
  IsolateNameServer.lookupPortByName(_habitsChangedPort)?.send(null);
}
