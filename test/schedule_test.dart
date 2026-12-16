import 'package:flutter_test/flutter_test.dart';
import 'package:nexora_tutor/core/error/failure.dart';
import 'package:nexora_tutor/features/schedule/data/models/class_day.dart';
import 'package:nexora_tutor/features/schedule/domain/repositories/schedule_repository.dart';
import 'package:nexora_tutor/features/schedule/domain/usecases/schedule_rules.dart';
import 'package:nexora_tutor/features/schedule/domain/usecases/schedule_usecases.dart';

void main() {
  final today = DateTime(2026, 12, 14, 15);

  test('only today or later, and the end after the start', () {
    expect(
      () => checkDayInput(ClassDayInput(date: DateTime(2026, 12, 13), startTime: '08:00', endTime: '10:00'), now: today),
      throwsA(isA<Failure>()),
    );
    expect(
      () => checkDayInput(ClassDayInput(date: DateTime(2026, 12, 14), startTime: '10:00', endTime: '09:00'), now: today),
      throwsA(isA<Failure>()),
    );
    // Today is fine
    checkDayInput(ClassDayInput(date: DateTime(2026, 12, 14), startTime: '16:00', endTime: '18:00'), now: today);
  });

  test('reads a class day from the server', () {
    final day = ClassDayModel.fromJson({
      'id': 3, 'class_id': 1, 'class_name': 'Grade 11 Maths', 'category_id': 2, 'category_name': 'Theory',
      'date': '2027-01-09', 'start_time': '08:00', 'end_time': '10:00', 'hall': 'Hall B',
      'status': 'cancelled', 'note': 'Poya day', 'is_extra': false, 'editable': true,
    });

    expect(day.isCancelled, isTrue);
    expect(day.date, DateTime(2027, 1, 9));
    expect(day.editable, isTrue);
  });

  test('a past day cannot be changed on the phone either', () {
    final past = ClassDay(
      id: 1, classId: 1, className: 'Maths', categoryId: 1, categoryName: 'Theory',
      date: DateTime(2026, 12, 1), startTime: '08:00', endTime: '10:00', editable: false,
    );
    expect(() => CancelClassDay(_NoRepo())(past, null), throwsA(isA<Failure>()));
  });
}

class _NoRepo implements ScheduleRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}
