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
