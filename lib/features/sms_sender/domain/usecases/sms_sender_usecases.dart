import 'package:nexora_tutor/core/error/failure.dart';
import 'package:nexora_tutor/features/auth/data/models/session.dart';
import 'package:nexora_tutor/features/sms_sender/domain/repositories/sms_sender_repository.dart';

class RequestSmsSender {
  const RequestSmsSender(this._repository);

  final SmsSenderRepository _repository;

  /// Sri Lankan SMS networks allow at most 11 letters
  static const maxLength = 11;
  static const minLength = 2;

  Future<Session> call(String name, {required bool accepted}) async {
    final clean = name.trim();
    if (clean.length > maxLength) {
      throw Failure(
        'Sender ID එකට අකුරු $maxLength කට වඩා බැහැ. ඔබ අකුරු ${clean.length} ක් ගහලා තියෙනවා.',
        type: FailureType.validation,
      );
    }
    if (clean.length < minLength) {
      throw const Failure('Sender ID එකට අවම වශයෙන් අකුරු 2 ක් ඕනේ.', type: FailureType.validation);
    }
    if (!RegExp(r'^[A-Za-z0-9 ]+$').hasMatch(clean) || !RegExp('[A-Za-z]').hasMatch(clean)) {
      throw const Failure(
        'ඉංග්‍රීසි අකුරු සහ ඉලක්කම් පමණයි, අඩුම තරමින් එක අකුරක් ඕනේ (උදා: SamanMaths).',
        type: FailureType.validation,
      );
    }
    if (!accepted) {
      throw const Failure('Please read the prices and tick to accept.', type: FailureType.validation);
    }
    return _repository.requestSmsSender(clean);
  }
}

class UploadSmsReceipt {
  const UploadSmsReceipt(this._repository);

  final SmsSenderRepository _repository;

  Future<Session> call(String base64) => _repository.uploadSmsReceipt(base64);
}
