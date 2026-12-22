import 'package:nexora_tutor/features/reports/data/models/monthly_profit.dart';
import 'package:nexora_tutor/features/reports/data/models/fee_summary.dart';
import 'package:nexora_tutor/features/reports/data/models/phone_reports.dart';
import 'package:nexora_tutor/core/network/api_client.dart';

/// GET /reports/class (throws [ApiException])
class ReportsRemoteDataSource {
  const ReportsRemoteDataSource(this._api);

  final ApiClient _api;

  Future<Map<String, dynamic>> classMonth(int categoryId, String month) async =>
      Map<String, dynamic>.from((await _api.get('/reports/class?category=$categoryId&month=$month'))['data'] as Map);

  /// POST /web-link: a one-time link that opens a web report in the app
  Future<String> webLink(String path) async => (await _api.post('/web-link', {'to': path}))['path'].toString();

  /// GET /reports/file: the report as a PDF / Excel file
  Future<({List<int> bytes, Map<String, String> headers})> file(String page, String format) =>
      _api.download('/reports/file?format=$format&to=${Uri.encodeQueryComponent(page)}');

  static String _day(DateTime d) => d.toIso8601String().substring(0, 10);

  Future<DayAttendance> dayAttendance(DateTime date) async =>
      DayAttendance.fromJson((await _api.get('/reports/day-attendance?date=${_day(date)}'))['data'] as Map<String, dynamic>);

  Future<ClassAttendance> classAttendance(int categoryId, DateTime from, DateTime to) async => ClassAttendance.fromJson(
      (await _api.get('/reports/class-attendance?category=$categoryId&from=${_day(from)}&to=${_day(to)}'))['data']
          as Map<String, dynamic>);

  Future<DayCollection> dayCollection(DateTime date) async =>
      DayCollection.fromJson((await _api.get('/reports/day-collection?date=${_day(date)}'))['data'] as Map<String, dynamic>);

  Future<FeeSummary> feeSummary(String month) async =>
      FeeSummary.fromJson((await _api.get('/reports/fee-summary?month=$month'))['data'] as Map<String, dynamic>);

  Future<MonthlyProfit> monthlyProfit(String month) async =>
      MonthlyProfit.fromJson((await _api.get('/reports/monthly-profit?month=$month'))['data'] as Map<String, dynamic>);

  /// New (no id) or changed expense
  Future<Expense> saveExpense(Expense e) async {
    final json = e.id == null ? await _api.post('/expenses', e.toJson()) : await _api.put('/expenses/${e.id}', e.toJson());
    return Expense.fromJson(json['data'] as Map<String, dynamic>);
  }

  Future<void> deleteExpense(int id) => _api.delete('/expenses/$id');
}
