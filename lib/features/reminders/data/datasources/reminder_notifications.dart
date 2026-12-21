import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import 'package:nexora_tutor/features/reminders/data/models/class_reminder.dart';

/// The phone's notifications: set for a time, shown even when the app is
/// closed (Android alarm; set again after a restart).
class ReminderNotifications {
  ReminderNotifications([FlutterLocalNotificationsPlugin? plugin]) : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  final FlutterLocalNotificationsPlugin _plugin;
  bool _ready = false;

  static const _details = NotificationDetails(
    android: AndroidNotificationDetails(
      'class_days',
      'Class days',
      channelDescription: 'In the morning on a day with classes',
      importance: Importance.high,
      priority: Priority.high,
      styleInformation: BigTextStyleInformation(''),
    ),
  );

  Future<void> _init() async {
    if (_ready) return;
    tzdata.initializeTimeZones();
    await _plugin.initialize(
      settings: const InitializationSettings(android: AndroidInitializationSettings('@mipmap/ic_launcher')),
    );
    _ready = true;
  }

  /// Android 13+: "Allow notifications?" Returns false when refused.
  Future<bool> askPermission() async {
    await _init();
    final android = _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    return await android?.requestNotificationsPermission() ?? true;
  }

  /// Remove every set reminder, then set these
  Future<void> replaceAll(List<ClassReminder> reminders) async {
    await _init();
    await _plugin.cancelAllPendingNotifications();
    final colombo = tz.getLocation('Asia/Colombo');
    for (final r in reminders) {
      await _plugin.zonedSchedule(
        id: r.id,
        scheduledDate: tz.TZDateTime(colombo, r.at.year, r.at.month, r.at.day, r.at.hour, r.at.minute),
        notificationDetails: _details,
        // Not to the second: Android may show it a few minutes late (no
        // special "exact alarm" permission needed)
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        title: r.title,
        body: r.body,
      );
    }
  }

  Future<void> cancelAll() async {
    await _init();
    await _plugin.cancelAllPendingNotifications();
  }
}
