import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import 'package:flutter_timezone/flutter_timezone.dart';
import '../models/recurring_item.dart';
import 'package:hive/hive.dart';

class NotificationService {
  static String _soundFor(String key, String fallback) {
    try {
      return Hive.box('app_settings').get(key, defaultValue: fallback)
          as String;
    } catch (e) {
      return fallback;
    }
  }

  static RawResourceAndroidNotificationSound? _rawSound(
      String key, String fallback) {
    final v = _soundFor(key, fallback);
    return v == 'default' ? null : RawResourceAndroidNotificationSound(v);
  }

  static final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  static Future<void> init() async {
    tz.initializeTimeZones();
    try {
      final localTz = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(localTz.identifier));
    } catch (e) {
      // Keep default timezone if reading it fails
    }

    const AndroidInitializationSettings androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    const InitializationSettings settings =
        InitializationSettings(android: androidSettings);

    try {
      await _plugin.initialize(settings);
      await _plugin
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>()
          ?.requestNotificationsPermission();
    } catch (e) {
      // Safely ignore notification initialization errors on Windows
    }
  }

  static Future<void> scheduleNotification(
      int id, String title, String body, DateTime scheduledDate) async {
    if (scheduledDate.isBefore(DateTime.now())) return;

    try {
      await _plugin.zonedSchedule(
        id,
        title,
        body,
        tz.TZDateTime.from(scheduledDate, tz.local),
        NotificationDetails(
          android: AndroidNotificationDetails(
            'pocket_reminders_${_soundFor('reminderSound', 'pocket_reminder')}',
            'Dirhami Reminders',
            importance: Importance.max,
            priority: Priority.high,
            sound: _rawSound('reminderSound', 'pocket_reminder'),
            playSound: true,
          ),
        ),
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        // ADDED THIS LINE:
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
      );
    } catch (e) {
      // Safely ignore scheduling errors on Windows
    }
  }

  static Future<void> cancelNotification(int id) async {
    try {
      await _plugin.cancel(id);
    } catch (e) {
      // Safely ignore on Windows
    }
  }

  static Future<void> showNow(String title, String body) async {
    try {
      await _plugin.show(
        DateTime.now().millisecondsSinceEpoch ~/ 1000,
        title,
        body,
        NotificationDetails(
          android: AndroidNotificationDetails(
            'pocket_budget_${_soundFor('budgetSound', 'pocket_warning')}',
            'Budget Alerts',
            importance: Importance.high,
            priority: Priority.high,
            sound: _rawSound('budgetSound', 'pocket_warning'),
            playSound: true,
          ),
        ),
      );
    } catch (e) {
      // Safely ignore on Windows
    }
  }

  static Future<void> scheduleRecurringItem(RecurringItem item) async {
    DateTime now = DateTime.now();
    DateTime scheduledDate = DateTime(now.year, now.month, now.day, 9, 0);

    if (item.frequency == 'Daily') {
      if (scheduledDate.isBefore(now)) {
        scheduledDate = scheduledDate.add(const Duration(days: 1));
      }
    } else if (item.frequency == 'Weekly') {
      int daysUntil = item.triggerDay - now.weekday;
      if (daysUntil < 0) daysUntil += 7;
      scheduledDate = scheduledDate.add(Duration(days: daysUntil));
      if (scheduledDate.isBefore(now)) {
        scheduledDate = scheduledDate.add(const Duration(days: 7));
      }
    } else if (item.frequency == 'Monthly') {
      int lastDayOfMonth = DateTime(now.year, now.month + 1, 0).day;
      int actualDay =
          item.triggerDay > lastDayOfMonth ? lastDayOfMonth : item.triggerDay;

      scheduledDate = DateTime(now.year, now.month, actualDay, 9, 0);
      if (scheduledDate.isBefore(now)) {
        int nextMonth = now.month == 12 ? 1 : now.month + 1;
        int nextYear = now.month == 12 ? now.year + 1 : now.year;
        lastDayOfMonth = DateTime(nextYear, nextMonth + 1, 0).day;
        actualDay =
            item.triggerDay > lastDayOfMonth ? lastDayOfMonth : item.triggerDay;
        scheduledDate = DateTime(nextYear, nextMonth, actualDay, 9, 0);
      }
    }

    await scheduleNotification(
        item.id.hashCode,
        item.isIncome ? 'Income Reminder' : 'Bill Reminder',
        '${item.description} (AED ${item.amount.toStringAsFixed(2)}) is due today.',
        scheduledDate);
  }
}
