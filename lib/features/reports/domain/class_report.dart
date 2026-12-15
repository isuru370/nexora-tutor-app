// Class attendance & fees for one class category and one month
// (GET /reports/class). Offline: the last copy of that class and month.

class ReportDay {
  const ReportDay({required this.date, required this.label, required this.weekday});

  final DateTime date;

  /// "9 Jan", "Sat"
  final String label;
  final String weekday;
}

/// paid | part | unpaid | free | no_attendance | no_fee
enum ReportStatus { paid, part, unpaid, free, noAttendance, noFee }

ReportStatus reportStatusFrom(String? v) => switch (v) {
      'paid' => ReportStatus.paid,
      'part' => ReportStatus.part,
      'free' => ReportStatus.free,
      'no_attendance' => ReportStatus.noAttendance,
      'no_fee' => ReportStatus.noFee,
      _ => ReportStatus.unpaid,
    };

class ReportRow {
  const ReportRow({
    required this.studentId,
    required this.card,
    required this.name,
    required this.marks,
    required this.came,
    required this.absent,
    required this.percent,
    required this.status,
    required this.paid,
    this.isNew = false,
    this.paidOn,
    this.alert = false,
  });

  final int studentId;
  final String card;
  final String name;

  /// Joined this month
  final bool isNew;

  /// One per class day: true came, false absent, null not in the class yet
  final List<bool?> marks;
  final int came;
  final int absent;
  final double percent;
  final ReportStatus status;
  final double paid;

  /// "12 Dec"
  final String? paidOn;

  /// Came, but not paid
  final bool alert;
}

class ClassReport {
  const ClassReport({
    required this.className,
    required this.categoryId,
    required this.categoryName,
    required this.month,
    required this.monthLabel,
    required this.monthly,
    required this.days,
    required this.rows,
    required this.came,
    required this.absent,
    required this.percent,
    required this.counts,
    required this.alerts,
    required this.collected,
    required this.months,
    this.offline = false,
  });

  final String className;
  final int categoryId;
  final String categoryName;

  /// 2026-12 / "December 2026"
  final String month;
  final String monthLabel;
  final bool monthly;
  final List<ReportDay> days;
  final List<ReportRow> rows;
  final int came;
  final int absent;
  final double percent;
  final Map<ReportStatus, int> counts;

  /// Came, but not paid
  final int alerts;
  final double collected;

  /// Months to choose from: (2026-12, December 2026)
  final List<(String, String)> months;

  /// From the phone's copy (no internet)
  final bool offline;

  String get title => '$className · $categoryName';
}

abstract class ReportsRepository {
  Future<ClassReport> classMonth(int categoryId, String month);
}

class GetClassReport {
  const GetClassReport(this._repository);

  final ReportsRepository _repository;

  Future<ClassReport> call(int categoryId, String month) => _repository.classMonth(categoryId, month);
}
