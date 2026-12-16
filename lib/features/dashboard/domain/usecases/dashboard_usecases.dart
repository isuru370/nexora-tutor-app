import 'package:nexora_tutor/features/dashboard/data/models/dashboard_data.dart';
import 'package:nexora_tutor/features/dashboard/domain/repositories/dashboard_repository.dart';

class GetDashboard {
  const GetDashboard(this._repository);

  final DashboardRepository _repository;

  /// Throws a network Failure only when offline with no copy yet
  Future<DashboardData> call() => _repository.get();
}
