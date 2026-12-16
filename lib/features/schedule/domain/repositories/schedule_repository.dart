import 'package:nexora_tutor/features/schedule/data/models/class_day.dart';

abstract class ScheduleRepository {
  Future<List<ClassDay>> days(DateTime from, DateTime to);
  Future<ClassDay> change(ClassDay day, ClassDayInput input);
  Future<ClassDay> cancel(ClassDay day, String? reason);
  Future<ClassDay> restore(ClassDay day);
  Future<ClassDay> addExtra(int categoryId, ClassDayInput input);
}
