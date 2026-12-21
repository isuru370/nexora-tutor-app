import 'package:nexora_tutor/core/error/failure.dart';
import 'package:nexora_tutor/features/reminders/data/models/class_reminder.dart';
import 'package:nexora_tutor/features/reminders/domain/repositories/reminder_repository.dart';
import 'package:nexora_tutor/features/schedule/data/models/class_day.dart';
import 'package:nexora_tutor/features/schedule/domain/repositories/schedule_repository.dart';

/// Morning notifications: at 7:00 on each day with a class (the next 14
/// days), "Classes today: 4:00 PM Grade 9 Maths · Theory ...".
/// Run when the app opens / gets internet; set again at most once an hour.
class PlanClassReminders {
  const PlanClassReminders(this._schedule, this._reminders);

  final ScheduleRepository _schedule;
  final ReminderRepository _reminders;

  static const hour = 7;
  static const days = 14;

  /// Returns how many days got a reminder (null = nothing done now)
  Future<int?> call({DateTime? now, bool force = false}) async {
    final time = now ?? DateTime.now();
    if (!await _reminders.isOn()) {
      await _reminders.cancelAll();
      return 0;
    }
    final last = await _reminders.plannedAt();
    if (!force && last != null && time.difference(last).inMinutes < 60) return null;

    final today = DateTime(time.year, time.month, time.day);
    final List<ClassDay> list;
    try {
      list = await _schedule.days(today, today.add(const Duration(days: days - 1)));
    } on Failure catch (f) {
      // No internet: the reminders already set stay
      if (f.type == FailureType.network) return null;
      rethrow;
    }
    final reminders = build(list, time);
    if (reminders.isNotEmpty) await _reminders.askPermissionOnce();
    await _reminders.replaceAll(reminders, time);
    return reminders.length;
  }

  /// One reminder per day with classes (not cancelled), only times still ahead
  static List<ClassReminder> build(List<ClassDay> list, DateTime now) {
    final byDay = <DateTime, List<ClassDay>>{};
    for (final d in list.where((d) => !d.isCancelled)) {
      byDay.putIfAbsent(DateTime(d.date.year, d.date.month, d.date.day), () => []).add(d);
    }
    final out = <ClassReminder>[];
    for (final e in byDay.entries) {
      final at = DateTime(e.key.year, e.key.month, e.key.day, hour);
      if (!at.isAfter(now)) continue;
      final classes = e.value..sort((a, b) => a.startTime.compareTo(b.startTime));
      out.add(ClassReminder(
        at: at,
        title: classes.length == 1 ? 'Class today' : '${classes.length} classes today',
        body: [
          for (final c in classes)
            '${_time(c.startTime)} ${c.className} · ${c.categoryName}${(c.hall ?? '').isEmpty ? '' : ' (${c.hall})'}',
        ].join('\n'),
      ));
    }
    return out..sort((a, b) => a.at.compareTo(b.at));
  }

  /// "16:00" -> "4:00 PM"
  static String _time(String hhmm) {
    final p = hhmm.split(':');
    final h = int.tryParse(p.first) ?? 0;
    final m = p.length > 1 ? p[1].padLeft(2, '0').substring(0, 2) : '00';
    return '${h % 12 == 0 ? 12 : h % 12}:$m ${h < 12 ? 'AM' : 'PM'}';
  }
}

/// Settings switch: turn the morning reminders on / off
class SetClassReminders {
  const SetClassReminders(this._reminders, this._plan);

  final ReminderRepository _reminders;
  final PlanClassReminders _plan;

  /// false = the phone did not allow notifications (switch stays off)
  Future<bool> call(bool on) async {
    if (on && !await _reminders.askPermission()) {
      await _reminders.setOn(false);
      await _reminders.cancelAll();
      return false;
    }
    await _reminders.setOn(on);
    await _plan(force: true);
    return true;
  }
}

class GetClassRemindersOn {
  const GetClassRemindersOn(this._reminders);

  final ReminderRepository _reminders;

  Future<bool> call() => _reminders.isOn();
}
