import 'package:nexora_tutor/features/dashboard/data/models/dashboard_data.dart';

abstract class DashboardRepository {
  Future<DashboardData> get();
}
