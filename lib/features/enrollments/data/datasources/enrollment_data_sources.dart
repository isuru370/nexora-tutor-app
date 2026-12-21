import 'package:nexora_tutor/core/network/api_client.dart';
import 'package:nexora_tutor/core/storage/local_cache.dart';
import 'package:nexora_tutor/features/enrollments/data/models/enrollment.dart';
import 'package:nexora_tutor/features/enrollments/data/models/enrollment_model.dart';

/// /api/v1/enrollments (server: EnrollmentController). Throws ApiException.
class EnrollmentRemoteDataSource {
  const EnrollmentRemoteDataSource(this._api);

  final ApiClient _api;

  Future<Enrollment> enroll(Enrollment e) async {
    final json = await _api.post('/enrollments', EnrollmentModel.toRequestJson(e));
    return EnrollmentModel.fromJson(json['data'] as Map<String, dynamic>);
  }

  /// PUT /enrollments/{id}: another fee option, or free card on / off
  Future<Enrollment> changeFee(int enrollmentId, {int? feeOptionId, required bool freeCard}) async {
    final json = await _api.put('/enrollments/$enrollmentId', {
      if (feeOptionId != null) 'fee_option_id': feeOptionId,
      'free_card': freeCard,
    });
    return EnrollmentModel.fromJson(json['data'] as Map<String, dynamic>);
  }

  Future<List<Enrollment>> forStudent(int studentId) async {
    final json = await _api.get('/students/$studentId/enrollments');
    return [
      for (final item in (json['data'] as List? ?? const []))
        if (item is Map<String, dynamic>) EnrollmentModel.fromJson(item),
    ];
  }
}

/// enrollments_pending: added offline, waiting to be sent
class EnrollmentLocalDataSource {
  const EnrollmentLocalDataSource(this._cache);

  static const _pendingKey = 'enrollments_pending';

  final LocalCache _cache;

  Future<List<Enrollment>> getPending() async =>
      (await _cache.readList(_pendingKey)).map((j) => EnrollmentModel.fromJson(j, isSynced: false)).toList();

  Future<void> addPending(Enrollment e) async =>
      _save([...(await getPending()).where((p) => p.clientUuid != e.clientUuid), e]);

  Future<void> removePending(String clientUuid) async =>
      _save((await getPending()).where((p) => p.clientUuid != clientUuid).toList());

  Future<void> _save(List<Enrollment> list) => _cache.writeList(_pendingKey, list.map(EnrollmentModel.toJson).toList());
}
