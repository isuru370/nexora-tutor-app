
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
    this.institute = 0,
    this.tutorShare,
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

  /// Kept by the institute (a class at an institute); the rest is the tutor's
  final double institute;
  final double? tutorShare;

  double get yourShare => tutorShare ?? collected - institute;

  /// Months to choose from: (2026-12, December 2026)
  final List<(String, String)> months;

  /// From the phone's copy (no internet)
  final bool offline;

  String get title => '$className · $categoryName';
}

// The server's JSON -> the models

double _d(Object? v) => (v as num? ?? 0).toDouble();
int _i(Object? v) => (v as num? ?? 0).toInt();

ClassReport parseClassReport(Map<String, dynamic> j, {bool offline = false}) {
  final counts = <ReportStatus, int>{};
  final rawCounts = j['counts'];
  if (rawCounts is Map) {
    rawCounts.forEach((k, v) => counts[reportStatusFrom(k.toString())] = _i(v));
  }

  return ClassReport(
    className: (j['class_name'] ?? '').toString(),
    categoryId: _i(j['category_id']),
    categoryName: (j['category_name'] ?? '').toString(),
    month: (j['month'] ?? '').toString(),
    monthLabel: (j['month_label'] ?? '').toString(),
    monthly: j['monthly'] == true,
    days: [
      for (final d in (j['days'] as List? ?? const []))
        if (d is Map)
          ReportDay(
            date: DateTime.tryParse(d['date'].toString()) ?? DateTime(2000),
            label: (d['label'] ?? '').toString(),
            weekday: (d['weekday'] ?? '').toString(),
          ),
    ],
    rows: [
      for (final r in (j['rows'] as List? ?? const []))
        if (r is Map)
          ReportRow(
            studentId: _i(r['student_id']),
            card: (r['card'] ?? '').toString(),
            name: (r['name'] ?? '').toString(),
            isNew: r['new'] == true,
            marks: [for (final m in (r['marks'] as List? ?? const [])) m is bool ? m : null],
            came: _i(r['came']),
            absent: _i(r['absent']),
            percent: _d(r['percent']),
            status: reportStatusFrom(r['status'] as String?),
            paid: _d(r['paid']),
            paidOn: r['paid_on'] as String?,
            alert: r['alert'] == true,
          ),
    ],
    came: _i(j['came']),
    absent: _i(j['absent']),
    percent: _d(j['percent']),
    counts: counts,
    alerts: _i(j['alerts']),
    collected: _d(j['collected']),
    institute: _d(j['institute']),
    tutorShare: (j['tutor_share'] as num?)?.toDouble(),
    months: [
      for (final m in (j['months'] as List? ?? const []))
        if (m is Map) ((m['value'] ?? '').toString(), (m['label'] ?? '').toString()),
    ],
    offline: offline,
  );
}
