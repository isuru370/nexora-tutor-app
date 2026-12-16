import 'package:nexora_tutor/core/storage/local_cache.dart';

/// The last dashboard on the phone (for offline)
class DashboardLocalDataSource {
  const DashboardLocalDataSource(this._cache);

  static const copyKey = 'dashboard_copy';

  final LocalCache _cache;

  Future<Map<String, dynamic>?> copy() async {
    final list = await _cache.readList(copyKey);
    return list.isEmpty ? null : list.first;
  }

  Future<void> save(Map<String, dynamic> data) => _cache.writeList(copyKey, [data]);
}
