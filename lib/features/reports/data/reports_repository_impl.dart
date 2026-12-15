import '../../../core/error/failure.dart';
import '../../../core/network/api_client.dart';
import '../../../core/storage/local_cache.dart';
import '../domain/class_report.dart';

/// GET /reports/class; the last 20 class / month sheets are kept for offline.
class ReportsRepositoryImpl implements ReportsRepository {
  ReportsRepositoryImpl({required this.api, required this.cache});

  static const copyKey = 'class_report_copies';
  static const keep = 20;

  final ApiClient api;
  final LocalCache cache;

  @override
  Future<ClassReport> classMonth(int categoryId, String month) async {
    try {
      final json = await api.get('/reports/class?category=$categoryId&month=$month');
      final data = Map<String, dynamic>.from(json['data'] as Map);
      final others = (await cache.readList(copyKey)).where((c) => !(c['category'] == categoryId && c['month'] == month)).toList();
      await cache.writeList(copyKey, [
        {'category': categoryId, 'month': month, 'data': data},
        ...others.take(keep - 1),
      ]);
      return parseClassReport(data);
    } on ApiException catch (e) {
      final network = e.statusCode == null || e.statusCode == 502 || e.statusCode == 503 || e.statusCode == 504;
      if (!network) {
        throw Failure(e.message, type: e.statusCode == 422 ? FailureType.validation : FailureType.server);
      }
      for (final c in await cache.readList(copyKey)) {
        if (c['category'] == categoryId && c['month'] == month) {
          return parseClassReport(Map<String, dynamic>.from(c['data'] as Map), offline: true);
        }
      }
      throw const Failure('No internet, and this class and month was not opened before on this phone.', type: FailureType.network);
    }
  }
}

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
    months: [
      for (final m in (j['months'] as List? ?? const []))
        if (m is Map) ((m['value'] ?? '').toString(), (m['label'] ?? '').toString()),
    ],
    offline: offline,
  );
}
