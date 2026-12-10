import '../../../../core/error/failure.dart';
import '../../../../core/utils/phone.dart';
import '../entities/otp_sent.dart';
import '../entities/session.dart';
import '../repositories/auth_repository.dart';

/// Checks the number on the phone, then asks the server for a code.
class RequestOtp {
  const RequestOtp(this._repository);

  final AuthRepository _repository;

  Future<OtpSent> call(String input) async {
    final mobile = Phone.normalize(input);

    if (mobile == null) {
      throw const Failure(
        'Enter a valid mobile number, like 0771234567.',
        type: FailureType.validation,
      );
    }

    return _repository.requestOtp(mobile);
  }
}

class VerifyOtp {
  const VerifyOtp(this._repository);

  static const codeLength = 6;

  final AuthRepository _repository;

  Future<Session> call({required String mobile, required String code}) async {
    final clean = code.replaceAll(RegExp(r'\D'), '');

    if (clean.length != codeLength) {
      throw const Failure(
        'Enter the 6-digit code from the SMS.',
        type: FailureType.validation,
      );
    }

    return _repository.verifyOtp(mobile: mobile, code: clean);
  }
}

class GetCurrentSession {
  const GetCurrentSession(this._repository);

  final AuthRepository _repository;

  Future<Session> call() => _repository.getCurrentSession();
}

class GetSavedSession {
  const GetSavedSession(this._repository);

  final AuthRepository _repository;

  Future<Session?> call() => _repository.getSavedSession();
}

class IsLoggedIn {
  const IsLoggedIn(this._repository);

  final AuthRepository _repository;

  Future<bool> call() => _repository.isLoggedIn();
}

class UpdateProfile {
  const UpdateProfile(this._repository);

  final AuthRepository _repository;

  Future<Session> call({
    required String name,
    required String businessName,
    String? subject,
  }) async {
    if (name.trim().isEmpty || businessName.trim().isEmpty) {
      throw const Failure('Please fill in your name and class name.', type: FailureType.validation);
    }

    return _repository.updateProfile(
      name: name.trim(),
      businessName: businessName.trim(),
      subject: subject?.trim(),
    );
  }
}

class Logout {
  const Logout(this._repository);

  final AuthRepository _repository;

  Future<void> call() => _repository.logout();
}

class ClearLocalSession {
  const ClearLocalSession(this._repository);

  final AuthRepository _repository;

  Future<void> call() => _repository.clearLocalSession();
}
