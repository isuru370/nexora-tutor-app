import 'package:flutter_test/flutter_test.dart';
import 'package:nexora_tutor/core/error/failure.dart';
import 'package:nexora_tutor/features/reminders/data/models/class_reminder.dart';
import 'package:nexora_tutor/features/reminders/domain/repositories/reminder_repository.dart';
import 'package:nexora_tutor/features/reminders/domain/usecases/reminder_usecases.dart';
import 'package:nexora_tutor/features/schedule/data/models/class_day.dart';
import 'package:nexora_tutor/features/schedule/domain/repositories/schedule_repository.dart';

ClassDay day(DateTime date, String start, String name, {String status = 'scheduled', String? hall}) => ClassDay(
    id: date.day * 100 + int.parse(start.substring(0, 2)), classId: 1, className: name, categoryId: 1, categoryName: 'Theory',
    date: date, startTime: start, endTime: '23:00', hall: hall, status: status);

class FakeSchedule implements ScheduleRepository {
  List<ClassDay> list = [];
  bool offline = false;
  final asked = <(DateTime, DateTime)>[];

  @override
  Future<List<ClassDay>> days(DateTime from, DateTime to) async {
    if (offline) throw const Failure('No internet', type: FailureType.network);
    asked.add((from, to));
    return list;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class FakeReminders implements ReminderRepository {
  bool on = true;
  bool allowed = true;
  DateTime? planned;
  List<ClassReminder>? set;
  int cancels = 0;

  @override
  Future<bool> isOn() async => on;
  @override
  Future<void> setOn(bool v) async => on = v;
  @override
  Future<DateTime?> plannedAt() async => planned;
  @override
  Future<void> replaceAll(List<ClassReminder> r, DateTime now) async => (set = r, planned = now);
  @override
  Future<void> cancelAll() async => (cancels++, set = [], planned = null);
  @override
  Future<bool> askPermission() async => allowed;
  int askedOnce = 0;
  @override
  Future<void> askPermissionOnce() async => askedOnce++;
}

void main() {
  // Saturday 9 Jan 2027, 6:30 AM
  final now = DateTime(2027, 1, 9, 6, 30);

  test('one reminder a day at 7:00: classes in time order, cancelled ones left out, passed mornings skipped', () {
    final list = [
      day(DateTime(2027, 1, 9), '16:00', 'Grade 9 Maths', hall: 'Hall B'),
      day(DateTime(2027, 1, 9), '08:00', 'Grade 11 Maths'),
      day(DateTime(2027, 1, 10), '08:00', 'Grade 10 Maths', status: 'cancelled'),
      day(DateTime(2027, 1, 16), '08:00', 'Grade 11 Maths'),
    ];
    final r = PlanClassReminders.build(list, now);
    expect(r.length, 2);
    expect(r.first.at, DateTime(2027, 1, 9, 7));
    expect(r.first.id, 20270109);
    expect(r.first.title, '2 classes today');
    expect(r.first.body, '8:00 AM Grade 11 Maths · Theory\n4:00 PM Grade 9 Maths · Theory (Hall B)');
    expect(r.last.title, 'Class today');

    // At 7:30 today's morning has passed
    expect(PlanClassReminders.build(list, DateTime(2027, 1, 9, 7, 30)).single.at, DateTime(2027, 1, 16, 7));
  });

  test('set from the next 14 days, at most once an hour; no internet keeps them; off cancels', () async {
    final schedule = FakeSchedule()..list = [day(DateTime(2027, 1, 9), '08:00', 'Grade 11 Maths')];
    final reminders = FakeReminders();
    final plan = PlanClassReminders(schedule, reminders);

    expect(await plan(now: now), 1);
    expect(reminders.askedOnce, 1); // the phone is asked to allow notifications
    expect(schedule.asked.single, (DateTime(2027, 1, 9), DateTime(2027, 1, 22)));
    expect(await plan(now: now.add(const Duration(minutes: 10))), isNull); // too soon
    expect(schedule.asked.length, 1);

    schedule.offline = true;
    expect(await plan(now: now.add(const Duration(hours: 2))), isNull);
    expect(reminders.set!.length, 1); // still set

    reminders.on = false;
    expect(await plan(now: now.add(const Duration(hours: 3))), 0);
    expect(reminders.set, isEmpty);
  });

  test('the settings switch: asks to allow notifications; refused = stays off', () async {
    final schedule = FakeSchedule()..list = [day(DateTime(2027, 1, 16), '08:00', 'Grade 11 Maths')];
    final reminders = FakeReminders()..on = false;
    final set = SetClassReminders(reminders, PlanClassReminders(schedule, reminders));

    expect(await set(true), isTrue);
    expect(reminders.on, isTrue);
    expect(reminders.set!.length, 1);

    reminders.allowed = false;
    expect(await set(true), isFalse);
    expect(reminders.on, isFalse);
    expect(reminders.set, isEmpty);
  });
}
