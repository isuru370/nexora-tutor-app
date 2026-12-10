import 'package:equatable/equatable.dart';

/// How students pay for a category.
enum FeeType {
  /// Once a month (one payment per student per month)
  monthly,

  /// On each day the student comes (one payment per class day)
  weekly;

  String get label => this == monthly ? 'Monthly' : 'Weekly';

  String get hint => this == monthly ? 'Once a month' : 'Each day they come';

  static FeeType parse(String? value) => value == 'weekly' ? weekly : monthly;
}

/// A teacher's class, e.g. "Grade 11 Maths".
class TutorClass extends Equatable {
  const TutorClass({
    required this.clientUuid,
    required this.name,
    required this.categories,
    this.id,
    this.grade,
    this.subject,
    this.sessionsCount = 0,
    this.nextSessionDate,
    this.isSynced = true,
  });

  /// null until the server has it (saved offline)
  final int? id;
  final String clientUuid;
  final String name;
  final String? grade;
  final String? subject;
  final List<ClassCategory> categories;
  final int sessionsCount;
  final DateTime? nextSessionDate;

  /// false = saved on this phone, waiting for internet
  final bool isSynced;

  @override
  List<Object?> get props =>
      [id, clientUuid, name, grade, subject, categories, sessionsCount, nextSessionDate, isSynced];
}

/// Theory / Revision / Paper class ... with its own day, time, months and fees.
class ClassCategory extends Equatable {
  const ClassCategory({
    required this.name,
    required this.feeType,
    required this.dayOfWeek,
    required this.startTime,
    required this.endTime,
    required this.startMonth,
    required this.endMonth,
    required this.feeOptions,
    this.id,
    this.hall,
  });

  final int? id;
  final String name;
  final FeeType feeType;

  /// 1 = Monday ... 7 = Sunday
  final int dayOfWeek;

  /// "08:00"
  final String startTime;
  final String endTime;

  /// First day of the month
  final DateTime startMonth;
  final DateTime endMonth;

  final String? hall;
  final List<FeeOption> feeOptions;

  static const dayNames = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];

  String get dayName => dayNames[(dayOfWeek - 1).clamp(0, 6)];

  @override
  List<Object?> get props =>
      [id, name, feeType, dayOfWeek, startTime, endTime, startMonth, endMonth, hall, feeOptions];
}

/// A price for a category: Normal 2000, 50% discount 1000, With theory 1800 ...
class FeeOption extends Equatable {
  const FeeOption({
    required this.name,
    required this.amount,
    this.isDefault = false,
    this.id,
  });

  final int? id;
  final String name;
  final double amount;
  final bool isDefault;

  @override
  List<Object?> get props => [id, name, amount, isDefault];
}
