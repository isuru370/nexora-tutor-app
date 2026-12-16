import 'package:nexora_tutor/core/storage/local_cache.dart';

/// The last 20 class / month reports opened on the phone (for offline)
class ReportsLocalDataSource {
  const ReportsLocalDataSource(this._cache);

  static const copyKey = 'class_report_copies';
  static const keep = 20;

  final LocalCache _cache;

  Future<void> save(int categoryId, String month, Map<String, dynamic> data) async {
    final others = (await _cache.readList(copyKey)).where((c) => !(c['category'] == categoryId && c['month'] == month)).toList();
    await _cache.writeList(copyKey, [
      {'category': categoryId, 'month': month, 'data': data},
      ...others.take(keep - 1),
    ]);
  }

  Future<Map<String, dynamic>?> copy(int categoryId, String month) async {
    for (final c in await _cache.readList(copyKey)) {
      if (c['category'] == categoryId && c['month'] == month) return Map<String, dynamic>.from(c['data'] as Map);
    }
    return null;
  }
}
