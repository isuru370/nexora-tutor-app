
/// The web dashboard's numbers for the app (GET /dashboard).
/// Offline: the last copy, with the time it was taken.

class DashMoney {
  const DashMoney({
    required this.today,
    required this.month,
    required this.expenses,
    required this.profit,
    required this.classFees,
    required this.monthLabel,
  });

  final double today;
  final double month;
  final double expenses;
  final double profit;
  final double classFees;

  /// "December"
  final String monthLabel;
}

class DashMonth {
  const DashMonth({required this.label, required this.income, required this.expenses});

  final String label;
  final double income;
  final double expenses;
}

/// One of today's class days, with who came
class DashClassDay {
  const DashClassDay({
    required this.className,
    required this.categoryName,
    required this.startTime,
    required this.endTime,
    required this.state,
    required this.present,
    required this.enrolled,
    this.hall,
  });

  final String className;
  final String categoryName;
  final String startTime;
  final String endTime;
  final String? hall;

  /// live | later | done | cancelled
  final String state;
  final int present;
  final int enrolled;
}

class DashReceipt {
  const DashReceipt({
    required this.receiptNo,
    required this.studentName,
    required this.total,
    required this.cancelled,
    required this.kinds,
    this.paidAt,
  });

  final String receiptNo;
  final String studentName;
  final double total;
  final DateTime? paidAt;
  final bool cancelled;

  /// class_fee / admission / card_replace
  final List<String> kinds;
}

class DashPerson {
  const DashPerson({required this.id, required this.name, required this.cardNumber});

  final int id;
  final String name;
  final String cardNumber;
}

class DashboardData {
  const DashboardData({
    required this.at,
    required this.classes,
    required this.students,
    required this.todayCount,
    required this.presentToday,
    required this.today,
    required this.money,
    required this.months,
    required this.latest,
    required this.attendancePercent,
    required this.came,
    required this.absent,
    required this.held,
    required this.feeDueCount,
    required this.feeDuePeople,
    required this.feeDueStudents,
    required this.unpaidAdmissions,
    required this.birthdays,
    this.smsApproved = false,
    this.smsBalance = 0,
    this.offline = false,
  });

  /// When the server made these numbers
  final DateTime at;

  /// From the phone's last copy (no internet)
  final bool offline;

  final int classes;
  final int students;
  final int todayCount;
  final int presentToday;
  final List<DashClassDay> today;
  final DashMoney money;
  final List<DashMonth> months;
  final List<DashReceipt> latest;

  /// This month
  final double attendancePercent;
  final int came;
  final int absent;
  final int held;

  /// Came to a monthly class this month, this month not paid
  final int feeDueCount;
  final int feeDuePeople;
  final List<DashPerson> feeDueStudents;

  final int unpaidAdmissions;
  final List<DashPerson> birthdays;

  /// SMS left (shown only with an approved sender ID)
  final bool smsApproved;
  final int smsBalance;
}

// The server's JSON -> the models

double _d(Object? v) => (v as num? ?? 0).toDouble();
int _i(Object? v) => (v as num? ?? 0).toInt();
List<Map<String, dynamic>> _list(Object? v) => [for (final e in (v as List? ?? const [])) if (e is Map) Map<String, dynamic>.from(e)];

DashPerson _person(Map<String, dynamic> j) =>
    DashPerson(id: _i(j['id']), name: (j['name'] ?? '').toString(), cardNumber: (j['card_number'] ?? '').toString());

DashboardData parseDashboard(Map<String, dynamic> j, {bool offline = false}) {
  final stats = Map<String, dynamic>.from(j['stats'] as Map? ?? const {});
  final money = Map<String, dynamic>.from(j['money'] as Map? ?? const {});
  final att = Map<String, dynamic>.from(j['attendance'] as Map? ?? const {});
  final due = Map<String, dynamic>.from(j['fee_due'] as Map? ?? const {});

  return DashboardData(
    at: DateTime.tryParse((j['at'] ?? '').toString())?.toLocal() ?? DateTime.now(),
    offline: offline,
    classes: _i(stats['classes']),
    students: _i(stats['students']),
    todayCount: _i(stats['today']),
    presentToday: _i(stats['present']),
    today: [
      for (final t in _list(j['today']))
        DashClassDay(
          className: (t['class_name'] ?? '').toString(),
          categoryName: (t['category_name'] ?? '').toString(),
          startTime: (t['start_time'] ?? '').toString(),
          endTime: (t['end_time'] ?? '').toString(),
          hall: t['hall'] as String?,
          state: (t['state'] ?? 'later').toString(),
          present: _i(t['present']),
          enrolled: _i(t['enrolled']),
        ),
    ],
    money: DashMoney(
      today: _d(money['today']),
      month: _d(money['month']),
      expenses: _d(money['expenses']),
      profit: _d(money['profit']),
      classFees: _d(money['class_fees']),
      monthLabel: (money['month_label'] ?? '').toString(),
    ),
    months: [
      for (final m in _list(j['months'])) DashMonth(label: (m['label'] ?? '').toString(), income: _d(m['income']), expenses: _d(m['expenses'])),
    ],
    latest: [
      for (final r in _list(j['latest']))
        DashReceipt(
          receiptNo: (r['receipt_no'] ?? '').toString(),
          studentName: (r['student_name'] ?? '').toString(),
          total: _d(r['total']),
          paidAt: DateTime.tryParse((r['paid_at'] ?? '').toString())?.toLocal(),
          cancelled: r['cancelled'] == true,
          kinds: [for (final k in (r['kinds'] as List? ?? const [])) k.toString()],
        ),
    ],
    attendancePercent: _d(att['percent']),
    came: _i(att['came']),
    absent: _i(att['absent']),
    held: _i(att['held']),
    feeDueCount: _i(due['count']),
    feeDuePeople: _i(due['people']),
    feeDueStudents: [for (final s in _list(due['students'])) _person(s)],
    unpaidAdmissions: _i(j['unpaid_admissions']),
    birthdays: [for (final s in _list(j['birthdays'])) _person(s)],
    smsApproved: (j['sms'] as Map?)?['approved'] == true,
    smsBalance: _i((j['sms'] as Map?)?['balance']),
  );
}
