import 'package:nexora_tutor/core/error/failure.dart';
import 'package:nexora_tutor/core/network/api_client.dart';
import 'package:nexora_tutor/features/schedule/data/datasources/schedule_remote_data_source.dart';
import 'package:nexora_tutor/features/schedule/data/models/class_day.dart';
import 'package:nexora_tutor/features/schedule/domain/repositories/schedule_repository.dart';

/// /api/v1/sessions (server: SessionController). Needs internet.
class ScheduleRepositoryImpl implements ScheduleRepository {
  const ScheduleRepositoryImpl(this._remote);

  final ScheduleRemoteDataSource _remote;

  @override
  Future<List<ClassDay>> days(DateTime from, DateTime to) => _guard(() async {
        return [
          for (final d in await _remote.days(from, to))
            if (d is Map<String, dynamic>) ClassDayModel.fromJson(d),
        ];
      });

  @override
  Future<ClassDay> change(ClassDay day, ClassDayInput input) =>
      _guard(() async => ClassDayModel.fromJson(await _remote.change(day.id, ClassDayModel.toBody(input))));

  @override
  Future<ClassDay> cancel(ClassDay day, String? reason) =>
      _guard(() async => ClassDayModel.fromJson(await _remote.cancel(day.id, reason)));

  @override
  Future<ClassDay> restore(ClassDay day) => _guard(() async => ClassDayModel.fromJson(await _remote.restore(day.id)));

  @override
  Future<ClassDay> addExtra(int categoryId, ClassDayInput input) =>
      _guard(() async => ClassDayModel.fromJson(await _remote.add({'class_category_id': categoryId, ...ClassDayModel.toBody(input)})));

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
