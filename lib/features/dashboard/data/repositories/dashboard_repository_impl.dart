import 'package:nexora_tutor/core/error/failure.dart';
import 'package:nexora_tutor/core/network/api_client.dart';
import 'package:nexora_tutor/features/dashboard/data/datasources/dashboard_local_data_source.dart';
import 'package:nexora_tutor/features/dashboard/data/datasources/dashboard_remote_data_source.dart';
import 'package:nexora_tutor/features/dashboard/data/models/dashboard_data.dart';
import 'package:nexora_tutor/features/dashboard/domain/repositories/dashboard_repository.dart';

/// GET /dashboard; the last answer is kept for offline.
class DashboardRepositoryImpl implements DashboardRepository {
  DashboardRepositoryImpl({required this.remote, required this.local});

  final DashboardRemoteDataSource remote;
  final DashboardLocalDataSource local;

  @override
  Future<DashboardData> get() async {
    try {
      final data = await remote.get();
      await local.save(data);
      return parseDashboard(data);
    } on ApiException catch (e) {
      final network = e.statusCode == null || e.statusCode == 502 || e.statusCode == 503 || e.statusCode == 504;
      if (!network) {
        throw Failure(e.message, type: e.statusCode == 401 ? FailureType.unauthorized : FailureType.server);
      }
      final copy = await local.copy();
      if (copy == null) {
        throw const Failure('Connect to the internet once to see the dashboard numbers.', type: FailureType.network);
      }
      return parseDashboard(copy, offline: true);
    }
  }
}
