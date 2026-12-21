import 'package:shared_preferences/shared_preferences.dart';

/// On this phone: morning reminders on / off, and when they were last set
class ReminderSettings {
  static const _onKey = 'class_reminders_on';
  static const _plannedKey = 'class_reminders_planned_at';
  static const _askedKey = 'class_reminders_asked';

  Future<bool> asked() async => (await SharedPreferences.getInstance()).getBool(_askedKey) ?? false;

  Future<void> setAsked() async => (await SharedPreferences.getInstance()).setBool(_askedKey, true);

  Future<bool> isOn() async => (await SharedPreferences.getInstance()).getBool(_onKey) ?? true;

  Future<void> setOn(bool on) async => (await SharedPreferences.getInstance()).setBool(_onKey, on);

  Future<DateTime?> plannedAt() async {
    final ms = (await SharedPreferences.getInstance()).getInt(_plannedKey);
    return ms == null ? null : DateTime.fromMillisecondsSinceEpoch(ms);
  }

  Future<void> setPlannedAt(DateTime? at) async {
    final prefs = await SharedPreferences.getInstance();
    at == null ? await prefs.remove(_plannedKey) : await prefs.setInt(_plannedKey, at.millisecondsSinceEpoch);
  }
}
