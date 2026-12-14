import 'package:intl/intl.dart';

import '../../../core/error/failure.dart';
import '../../../core/network/api_client.dart';
import '../domain/schedule.dart';

final _ymd = DateFormat('yyyy-MM-dd');

/// /api/v1/sessions (server: SessionController). Needs internet.
class ScheduleRepositoryImpl implements ScheduleRepository {
  const ScheduleRepositoryImpl(this._api);

  final ApiClient _api;

  static ClassDay fromJson(Map<String, dynamic> j) => ClassDay(
        id: j['id'] as int,
        classId: j['class_id'] as int,
        className: (j['class_name'] ?? '').toString(),
        categoryId: j['category_id'] as int,
        categoryName: (j['category_name'] ?? '').toString(),
        date: DateTime.parse(j['date'] as String),
        startTime: (j['start_time'] ?? '').toString(),
        endTime: (j['end_time'] ?? '').toString(),
        hall: j['hall'] as String?,
        note: j['note'] as String?,
        status: (j['status'] ?? 'scheduled').toString(),
        isExtra: j['is_extra'] == true,
        autoCancelled: j['auto_cancelled'] == true,
        editable: j['editable'] == true,
      );

  static Map<String, dynamic> _body(ClassDayInput i) => {
        'date': _ymd.format(i.date),
        'start_time': i.startTime,
        'end_time': i.endTime,
        'hall': (i.hall ?? '').trim().isEmpty ? null : i.hall!.trim(),
        if ((i.note ?? '').trim().isNotEmpty) 'note': i.note!.trim(),
      };

  @override
  Future<List<ClassDay>> days(DateTime from, DateTime to) => _guard(() async {
        final json = await _api.get('/sessions?from=${_ymd.format(from)}&to=${_ymd.format(to)}');
        return [
          for (final d in (json['data'] as List? ?? const []))
            if (d is Map<String, dynamic>) fromJson(d),
        ];
      });

  @override
  Future<ClassDay> change(ClassDay day, ClassDayInput input) =>
      _guard(() async => _one(await _api.put('/sessions/${day.id}', _body(input))));

  @override
  Future<ClassDay> cancel(ClassDay day, String? reason) =>
      _guard(() async => _one(await _api.post('/sessions/${day.id}/cancel', {if (reason != null) 'reason': reason})));

  @override
  Future<ClassDay> restore(ClassDay day) => _guard(() async => _one(await _api.post('/sessions/${day.id}/restore')));

  @override
  Future<ClassDay> addExtra(int categoryId, ClassDayInput input) =>
      _guard(() async => _one(await _api.post('/sessions', {'class_category_id': categoryId, ..._body(input)})));

  static ClassDay _one(Map<String, dynamic> json) => fromJson(json['data'] as Map<String, dynamic>);

  static Future<T> _guard<T>(Future<T> Function() call) async {
    try {
      return await call();
    } on ApiException catch (e) {
      if (e.statusCode == null || e.statusCode == 502 || e.statusCode == 503 || e.statusCode == 504) {
        throw const Failure('Connect to the internet to see and change the schedule.', type: FailureType.network);
      }
      final type = switch (e.statusCode) {
        401 => FailureType.unauthorized,
        403 => FailureType.forbidden,
        422 => FailureType.validation,
        429 => FailureType.tooManyRequests,
        _ => FailureType.server,
      };
      throw Failure(e.message, type: type);
    }
  }
}
