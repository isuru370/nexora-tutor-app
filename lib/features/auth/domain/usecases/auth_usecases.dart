import 'package:nexora_tutor/core/error/failure.dart';
import 'package:nexora_tutor/core/utils/phone.dart';
import 'package:nexora_tutor/features/auth/data/models/otp_sent.dart';
import 'package:nexora_tutor/features/auth/data/models/session.dart';
import 'package:nexora_tutor/features/auth/domain/repositories/auth_repository.dart';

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

class Register {
  const Register(this._repository);

  final AuthRepository _repository;

  Future<Session> call(String name) async {
    if (name.trim().length < 2) {
      throw const Failure('Enter your full name.', type: FailureType.validation);
    }
    return _repository.register(name.trim());
  }
}

class ReadNotice {
  const ReadNotice(this._repository);

  final AuthRepository _repository;

  Future<Session> call(int id) => _repository.readNotice(id);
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
