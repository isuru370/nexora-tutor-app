import 'package:nexora_tutor/core/error/failure.dart';
import 'package:nexora_tutor/features/auth/data/models/session.dart';
import 'package:nexora_tutor/features/settings/domain/repositories/settings_repository.dart';

/// Receipt SMS go only in the tutor's own approved sender ID
class SaveSettings {
  const SaveSettings(this._repository);

  final SettingsRepository _repository;

  /// [changes]: server keys, e.g. {'sms_attendance': true}
  Future<Session> call(Session current, Map<String, Object> changes) {
    final turnsOnSms = changes.entries.any((e) => e.key.startsWith('sms_') && e.value == true);
    if (turnsOnSms && !current.tenant.hasSenderId) {
      throw const Failure('You need an approved SMS Sender ID first.', type: FailureType.validation);
    }
    for (final key in ['attendance_before_minutes', 'attendance_after_minutes']) {
      final v = changes[key];
      if (v is int && (v < 0 || v > 720)) {
        throw const Failure('Minutes must be 0 to 720.', type: FailureType.validation);
      }
    }
    return _repository.saveSettings(changes);
  }
}
