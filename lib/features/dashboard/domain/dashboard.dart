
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
}

abstract class DashboardRepository {
  Future<DashboardData> get();
}

class GetDashboard {
  const GetDashboard(this._repository);

  final DashboardRepository _repository;

  /// Throws a network Failure only when offline with no copy yet
  Future<DashboardData> call() => _repository.get();
}

