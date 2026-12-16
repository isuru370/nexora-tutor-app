import 'package:intl/intl.dart';

import 'package:nexora_tutor/core/network/api_client.dart';

final _ymd = DateFormat('yyyy-MM-dd');

/// /api/v1/sessions (throws [ApiException])
class ScheduleRemoteDataSource {
  const ScheduleRemoteDataSource(this._api);

  final ApiClient _api;

  Future<List> days(DateTime from, DateTime to) async =>
      (await _api.get('/sessions?from=${_ymd.format(from)}&to=${_ymd.format(to)}'))['data'] as List? ?? const [];

  Future<Map<String, dynamic>> change(int id, Map<String, dynamic> body) async => _data(await _api.put('/sessions/$id', body));

  Future<Map<String, dynamic>> cancel(int id, String? reason) async =>
      _data(await _api.post('/sessions/$id/cancel', {if (reason != null) 'reason': reason}));

  Future<Map<String, dynamic>> restore(int id) async => _data(await _api.post('/sessions/$id/restore'));

  Future<Map<String, dynamic>> add(Map<String, dynamic> body) async => _data(await _api.post('/sessions', body));

  static Map<String, dynamic> _data(Map<String, dynamic> json) => json['data'] as Map<String, dynamic>;
}
