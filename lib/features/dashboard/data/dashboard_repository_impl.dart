import '../../../core/error/failure.dart';
import '../../../core/network/api_client.dart';
import '../../../core/storage/local_cache.dart';
import '../domain/dashboard.dart';

/// GET /dashboard; the last answer is kept for offline.
class DashboardRepositoryImpl implements DashboardRepository {
  DashboardRepositoryImpl({required this.api, required this.cache});

  static const copyKey = 'dashboard_copy';

  final ApiClient api;
  final LocalCache cache;

  @override
  Future<DashboardData> get() async {
    try {
      final json = await api.get('/dashboard');
      final data = Map<String, dynamic>.from(json['data'] as Map);
      await cache.writeList(copyKey, [data]);
      return parseDashboard(data);
    } on ApiException catch (e) {
      final network = e.statusCode == null || e.statusCode == 502 || e.statusCode == 503 || e.statusCode == 504;
      if (!network) {
        throw Failure(e.message, type: e.statusCode == 401 ? FailureType.unauthorized : FailureType.server);
      }
      final copy = await cache.readList(copyKey);
      if (copy.isEmpty) {
        throw const Failure('Connect to the internet once to see the dashboard numbers.', type: FailureType.network);
      }
      return parseDashboard(copy.first, offline: true);
    }
  }
}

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
  );
}
