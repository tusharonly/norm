import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:norm/src/models/habit_model.dart';
import 'package:norm/src/models/reminder_model.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final FlutterLocalNotificationsPlugin _notifications =
      FlutterLocalNotificationsPlugin();

  bool _initialized = false;

  Future<void> initialize() async {
    if (_initialized) return;

    tz.initializeTimeZones();
    final timeZoneInfo = await FlutterTimezone.getLocalTimezone();
    tz.setLocalLocation(tz.getLocation(timeZoneInfo.identifier));

    const androidSettings = AndroidInitializationSettings(
      '@mipmap/ic_launcher',
    );

    const initSettings = InitializationSettings(android: androidSettings);

    await _notifications.initialize(initSettings);

    if (Platform.isAndroid) {
      const AndroidNotificationChannel channel = AndroidNotificationChannel(
        'habit_reminders',
        'Habit Reminders',
        description: 'Notifications for habit reminders',
        importance: Importance.max,
      );

      await _notifications
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >()
          ?.createNotificationChannel(channel);

      debugPrint('Notification channel created');
    }

    _initialized = true;
    debugPrint('NotificationService initialized');
  }

  Future<bool> requestPermissions() async {
    debugPrint('📱 Requesting notification permissions...');

    if (!await Permission.notification.isGranted) {
      debugPrint('Requesting notification permission...');
      final notificationStatus = await Permission.notification.request();
      debugPrint('Notification permission: ${notificationStatus.isGranted}');

      if (!notificationStatus.isGranted) {
        debugPrint('❌ Notification permission denied');
        return false;
      }
    } else {
      debugPrint('✅ Notification permission already granted');
    }

    // Without exact alarms reminders still arrive, only less punctually, so a
    // refusal here is not a failure.
    if (Platform.isAndroid && !await Permission.scheduleExactAlarm.isGranted) {
      await Permission.scheduleExactAlarm.request();
    }

    debugPrint('✅ Notification permission granted');
    return true;
  }

  Future<void> scheduleHabitReminders(HabitModel habit) async {
    if (!_initialized) {
      debugPrint('⚠️ NotificationService not initialized. Initializing now...');
      await initialize();
    }

    await cancelHabitReminders(habit.id);

    debugPrint('Scheduling reminders for habit: ${habit.name}');
    final scheduleMode = await _scheduleMode();
    for (final reminder in habit.reminders) {
      await _scheduleReminder(habit, reminder, scheduleMode);
    }

    final pending = await getPendingNotifications();
    debugPrint('Total pending notifications: ${pending.length}');
  }

  Future<AndroidScheduleMode> _scheduleMode() async {
    final canScheduleExact = await _notifications
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.canScheduleExactNotifications();
    return canScheduleExact ?? false
        ? AndroidScheduleMode.exactAllowWhileIdle
        : AndroidScheduleMode.inexactAllowWhileIdle;
  }

  Future<void> _scheduleReminder(
    HabitModel habit,
    ReminderModel reminder,
    AndroidScheduleMode scheduleMode,
  ) async {
    for (final day in reminder.selectedDays) {
      final notificationId = _generateNotificationId(
        habit.id,
        reminder.id,
        day,
      );

      final now = tz.TZDateTime.now(tz.local);
      tz.TZDateTime occurrence(int daysFromNow) => tz.TZDateTime(
        tz.local,
        now.year,
        now.month,
        now.day + daysFromNow,
        reminder.hour,
        reminder.minute,
      );
      final daysUntil = (day - now.weekday) % 7;
      var scheduledDate = occurrence(daysUntil);
      if (!scheduledDate.isAfter(now)) {
        scheduledDate = occurrence(daysUntil + 7);
      }

      try {
        debugPrint(
          'Scheduling notification #$notificationId for ${habit.name} '
          'on day $day at ${reminder.hour}:${reminder.minute} '
          '(${scheduledDate.toString()})',
        );

        await _notifications.zonedSchedule(
          notificationId,
          'Norm Reminder: ${habit.name}',
          'Time to log your habit!',
          scheduledDate,
          NotificationDetails(
            android: AndroidNotificationDetails(
              'habit_reminders',
              'Habit Reminders',
              channelDescription: 'Notifications for habit reminders',
              importance: Importance.high,
              priority: Priority.high,
              color: habit.color,
              playSound: true,
              enableVibration: true,
              largeIcon: const DrawableResourceAndroidBitmap(
                '@mipmap/ic_launcher',
              ),
            ),
          ),
          payload: habit.id,
          androidScheduleMode: scheduleMode,
          matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
        );

        debugPrint('✅ Notification #$notificationId scheduled successfully');
      } catch (e, stackTrace) {
        debugPrint('❌ Error scheduling notification #$notificationId: $e');
        debugPrint(stackTrace.toString());
      }
    }
  }

  Future<void> cancelHabitReminders(String habitId) async {
    final pendingNotifications = await _notifications
        .pendingNotificationRequests();

    for (final notification in pendingNotifications) {
      if (notification.payload == habitId) {
        await _notifications.cancel(notification.id);
      }
    }
  }

  int _generateNotificationId(String habitId, String reminderId, int day) {
    return '$habitId/$reminderId/$day'.hashCode & 0x7fffffff;
  }

  Future<List<PendingNotificationRequest>> getPendingNotifications() async {
    return await _notifications.pendingNotificationRequests();
  }
}
