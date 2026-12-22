import 'package:nexora_tutor/features/reports/data/models/monthly_profit.dart';
import 'package:nexora_tutor/features/reports/data/models/fee_summary.dart';
import 'package:nexora_tutor/features/reports/data/models/phone_reports.dart';
import 'package:nexora_tutor/core/config/api_config.dart';
import 'package:nexora_tutor/core/network/api_guard.dart';
import 'package:nexora_tutor/features/reports/data/models/report_file.dart';
import 'package:nexora_tutor/core/error/failure.dart';
import 'package:nexora_tutor/core/network/api_client.dart';
import 'package:nexora_tutor/features/reports/data/datasources/reports_local_data_source.dart';
import 'package:nexora_tutor/features/reports/data/datasources/reports_remote_data_source.dart';
import 'package:nexora_tutor/features/reports/data/models/class_report.dart';
import 'package:nexora_tutor/features/reports/domain/repositories/reports_repository.dart';

/// GET /reports/class; the last 20 class / month sheets are kept for offline.
class ReportsRepositoryImpl implements ReportsRepository {
  ReportsRepositoryImpl({required this.remote, required this.local});

  final ReportsRemoteDataSource remote;
  final ReportsLocalDataSource local;

  @override
  Future<ClassReport> classMonth(int categoryId, String month) async {
    try {
      final data = await remote.classMonth(categoryId, month);
      await local.save(categoryId, month, data);
      return parseClassReport(data);
    } on ApiException catch (e) {
      final network = e.statusCode == null || e.statusCode == 502 || e.statusCode == 503 || e.statusCode == 504;
      if (!network) {
        throw Failure(e.message, type: e.statusCode == 422 ? FailureType.validation : FailureType.server);
      }
      final copy = await local.copy(categoryId, month);
      if (copy != null) return parseClassReport(copy, offline: true);
      throw const Failure('No internet, and this class and month was not opened before on this phone.', type: FailureType.network);
    }
  }

  @override
  Future<String> webReportUrl(String path) => _online(() async => '${ApiConfig.baseUrl}${await remote.webLink(path)}');

  @override
  Future<ReportFile> reportFile(String page, String format, {required String fallbackName}) => _online(() async {
        final f = await remote.file(page, format);
        final name = RegExp(r'filename="?([^";]+)"?').firstMatch(f.headers['content-disposition'] ?? '')?.group(1) ??
            f.headers['x-file-name'] ??
            '$fallbackName.$format';
        final mime = format == 'xlsx' ? 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet' : 'application/pdf';
        return ReportFile(bytes: f.bytes, name: name, mime: mime);
      });

  /// Web reports and files need the internet
  static Future<T> _online<T>(Future<T> Function() call) async {
    try {
      return await call();
    } on ApiException catch (e) {
      if (e.statusCode == null) throw const Failure('Reports need the internet. Connect and try again.', type: FailureType.network);
      throw Failure(e.message, type: failureTypeOf(e));
    }
  }

  @override
  Future<DayAttendance> dayAttendance(DateTime date) => guardApi(() => remote.dayAttendance(date));

  @override
  Future<ClassAttendance> classAttendance(int categoryId, DateTime from, DateTime to) =>
      guardApi(() => remote.classAttendance(categoryId, from, to));

  @override
  Future<DayCollection> dayCollection(DateTime date) => guardApi(() => remote.dayCollection(date));

  @override
  Future<FeeSummary> feeSummary(String month) => guardApi(() => remote.feeSummary(month));

  @override
  Future<MonthlyProfit> monthlyProfit(String month) => guardApi(() => remote.monthlyProfit(month));

  @override
  Future<Expense> saveExpense(Expense expense) => guardApi(() => remote.saveExpense(expense));

  @override
  Future<void> deleteExpense(int id) => guardApi(() => remote.deleteExpense(id));
}
