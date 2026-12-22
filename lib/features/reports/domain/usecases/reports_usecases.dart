import 'package:nexora_tutor/features/reports/data/models/fee_summary.dart';
import 'package:nexora_tutor/core/error/failure.dart';
import 'package:nexora_tutor/features/reports/data/models/phone_reports.dart';
import 'package:nexora_tutor/features/reports/data/models/report_file.dart';
import 'package:nexora_tutor/features/reports/data/models/class_report.dart';
import 'package:nexora_tutor/features/reports/domain/repositories/reports_repository.dart';

class GetClassReport {
  const GetClassReport(this._repository);

  final ReportsRepository _repository;

  Future<ClassReport> call(int categoryId, String month) => _repository.classMonth(categoryId, month);
}

class GetWebReportUrl {
  const GetWebReportUrl(this._repository);

  final ReportsRepository _repository;

  Future<String> call(String path) => _repository.webReportUrl(path);
}

class GetReportFile {
  const GetReportFile(this._repository);

  final ReportsRepository _repository;

  Future<ReportFile> call(String page, String format, {required String fallbackName}) =>
      _repository.reportFile(page, format, fallbackName: fallbackName);
}

class GetDayAttendance {
  const GetDayAttendance(this._repository);

  final ReportsRepository _repository;

  Future<DayAttendance> call(DateTime date) => _repository.dayAttendance(date);
}

/// One class in a date range: most present first
class GetClassAttendance {
  const GetClassAttendance(this._repository);

  final ReportsRepository _repository;

  Future<ClassAttendance> call(int categoryId, DateTime from, DateTime to) async {
    if (to.isBefore(from)) {
      throw const Failure('The "to" date must be after the "from" date.', type: FailureType.validation);
    }
    if (to.difference(from).inDays > 400) {
      throw const Failure('Choose a range of one year or less.', type: FailureType.validation);
    }
    return _repository.classAttendance(categoryId, from, to);
  }
}

class GetDayCollection {
  const GetDayCollection(this._repository);

  final ReportsRepository _repository;

  Future<DayCollection> call(DateTime date) => _repository.dayCollection(date);
}

/// Dashboard: class fees of a month (needs internet)
class GetFeeSummary {
  const GetFeeSummary(this._repository);

  final ReportsRepository _repository;

  /// [month] any day in the month
  Future<FeeSummary> call(DateTime month) =>
      _repository.feeSummary('${month.year}-${month.month.toString().padLeft(2, '0')}');
}
