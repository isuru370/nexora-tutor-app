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
    this.tutorPercent = 100,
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

  /// The tutor's share of class fees (an institute keeps the rest). 100 = all.
  final double tutorPercent;

  /// "80%" (no ".0")
  String get tutorPercentLabel =>
      '${tutorPercent == tutorPercent.roundToDouble() ? tutorPercent.toInt() : tutorPercent}%';

  @override
  List<Object?> get props =>
      [id, clientUuid, name, grade, subject, categories, sessionsCount, nextSessionDate, isSynced, tutorPercent];
}

/// Theory / Revision / Paper class ... with its months, days and fees.
class ClassCategory extends Equatable {
  const ClassCategory({
    required this.name,
    required this.feeType,
    required this.startMonth,
    required this.endMonth,
    required this.schedules,
    required this.feeOptions,
    this.id,
  });

  final int? id;
  final String name;
  final FeeType feeType;

  /// First day of the month
  final DateTime startMonth;
  final DateTime endMonth;

  /// One or more days a week (Sat 8-10, Wed 4-6 ...)
  final List<ClassSchedule> schedules;

  final List<FeeOption> feeOptions;

  /// "Sat 08:00, Wed 16:00"
  String get daysSummary => schedules.map((s) => '${s.shortDayName} ${s.startTime}').join(', ');

  @override
  List<Object?> get props => [id, name, feeType, startMonth, endMonth, schedules, feeOptions];
}

/// One day a week a category meets: Saturday 08:00-10:00, Hall A.
class ClassSchedule extends Equatable {
  const ClassSchedule({
    required this.dayOfWeek,
    required this.startTime,
    required this.endTime,
    this.hall,
    this.id,
  });

  final int? id;

  /// 1 = Monday ... 7 = Sunday
  final int dayOfWeek;

  /// "08:00"
  final String startTime;
  final String endTime;
  final String? hall;

  static const dayNames = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];

  String get dayName => dayNames[(dayOfWeek - 1).clamp(0, 6)];

  String get shortDayName => dayName.substring(0, 3);

  @override
  List<Object?> get props => [id, dayOfWeek, startTime, endTime, hall];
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
