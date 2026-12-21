import 'package:nexora_tutor/features/reminders/data/models/class_reminder.dart';

abstract class ReminderRepository {
  Future<bool> isOn();
  Future<void> setOn(bool on);

  /// When the reminders were last set (null = never / turned off)
  Future<DateTime?> plannedAt();

  /// Remove the set reminders and set these
  Future<void> replaceAll(List<ClassReminder> reminders, DateTime now);
  Future<void> cancelAll();
  Future<bool> askPermission();

  /// The first time only: ask the phone to allow notifications
  Future<void> askPermissionOnce();
}
