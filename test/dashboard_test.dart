import 'package:flutter_test/flutter_test.dart';
import 'package:nexora_tutor/features/classes/domain/entities/tutor_class.dart';
import 'package:nexora_tutor/features/dashboard/presentation/pages/dashboard_view.dart';

void main() {
  ClassCategory category(String name, List<ClassSchedule> schedules, {int startMonth = 1, int endMonth = 12}) => ClassCategory(
        name: name,
        feeType: FeeType.monthly,
        startMonth: DateTime(2026, startMonth),
        endMonth: DateTime(2026, endMonth),
        schedules: schedules,
        feeOptions: const [],
      );

  test("today's classes: right weekday and month, sorted by time", () {
    // 14 Dec 2026 is a Monday
    final monday = DateTime(2026, 12, 14, 9);
    final classes = [
      TutorClass(clientUuid: 'a', name: 'Grade 10 Maths', categories: [
        category('Theory', const [
          ClassSchedule(dayOfWeek: 1, startTime: '16:00', endTime: '18:00'),
          ClassSchedule(dayOfWeek: 3, startTime: '16:00', endTime: '18:00'),
        ]),
        category('Revision', const [ClassSchedule(dayOfWeek: 1, startTime: '08:00', endTime: '10:00')]),
      ]),
      // Ended in November: not today
      TutorClass(clientUuid: 'b', name: 'Grade 11 Maths', categories: [
        category('Theory', const [ClassSchedule(dayOfWeek: 1, startTime: '12:00', endTime: '14:00')], endMonth: 11),
      ]),
    ];

    final today = todaysClasses(classes, monday);

    expect(today.map((t) => '${t.tutorClass.name} ${t.category.name} ${t.schedule.startTime}').toList(), [
      'Grade 10 Maths Revision 08:00',
      'Grade 10 Maths Theory 16:00',
    ]);
  });
}
