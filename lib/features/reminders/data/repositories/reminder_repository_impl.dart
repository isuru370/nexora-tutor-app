import 'package:nexora_tutor/features/reminders/data/datasources/reminder_notifications.dart';
import 'package:nexora_tutor/features/reminders/data/datasources/reminder_settings.dart';
import 'package:nexora_tutor/features/reminders/data/models/class_reminder.dart';
import 'package:nexora_tutor/features/reminders/domain/repositories/reminder_repository.dart';

class ReminderRepositoryImpl implements ReminderRepository {
  ReminderRepositoryImpl({required this.notifications, required this.settings});

  final ReminderNotifications notifications;
  final ReminderSettings settings;

  @override
  Future<bool> isOn() => settings.isOn();

  @override
  Future<void> setOn(bool on) => settings.setOn(on);

  @override
  Future<DateTime?> plannedAt() => settings.plannedAt();

  @override
  Future<void> replaceAll(List<ClassReminder> reminders, DateTime now) async {
    await notifications.replaceAll(reminders);
    await settings.setPlannedAt(now);
  }

  @override
  Future<void> cancelAll() async {
    await notifications.cancelAll();
    await settings.setPlannedAt(null);
  }

  @override
  Future<bool> askPermission() => notifications.askPermission();

  @override
  Future<void> askPermissionOnce() async {
    if (await settings.asked()) return;
    await settings.setAsked();
    await notifications.askPermission();
  }
}
