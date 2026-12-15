import '../../../../core/error/failure.dart';
import '../../../../core/utils/phone.dart';
import '../entities/otp_sent.dart';
import '../entities/profile_form.dart';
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

/// Checks the profile form on the phone (same rules as the server), then saves.
class UpdateProfile {
  const UpdateProfile(this._repository);

  final AuthRepository _repository;

  static final _email = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  Future<Session> call(ProfileForm form) async {
    String? problem;
    if (form.name.trim().isEmpty) {
      problem = 'Enter your full name.';
    } else if (form.businessName.trim().isEmpty) {
      problem = 'Enter the class name students know.';
    } else if (!_email.hasMatch(form.email.trim())) {
      problem = 'Enter a valid email.';
    } else if ((form.whatsapp ?? '').trim().isNotEmpty && Phone.normalize(form.whatsapp!) == null) {
      problem = 'Enter a valid WhatsApp number, like 0771234567.';
    } else if (form.subjects.isEmpty) {
      problem = 'Add at least one subject you teach.';
    }

    if (problem != null) throw Failure(problem, type: FailureType.validation);

    return _repository.updateProfile(ProfileForm(
      name: form.name,
      businessName: form.businessName,
      email: form.email,
      whatsapp: (form.whatsapp ?? '').trim().isEmpty ? null : Phone.normalize(form.whatsapp!),
      address: form.address,
      town: form.town,
      subjects: form.subjects,
      grades: form.grades,
    ));
  }
}

class SetPhoto {
  const SetPhoto(this._repository);

  final AuthRepository _repository;

  /// null removes the photo
  Future<Session> call(String? base64) => _repository.setPhoto(base64);
}

class SetLogo {
  const SetLogo(this._repository);

  final AuthRepository _repository;

  Future<Session> call(String? base64) => _repository.setLogo(base64);
}

class SendEmailCode {
  const SendEmailCode(this._repository);

  final AuthRepository _repository;

  Future<String> call() => _repository.sendEmailCode();
}

class VerifyEmail {
  const VerifyEmail(this._repository);

  final AuthRepository _repository;

  Future<Session> call(String code) async {
    final clean = code.replaceAll(RegExp(r'\D'), '');
    if (clean.length != 6) {
      throw const Failure('Enter the 6-digit code from the email.', type: FailureType.validation);
    }
    return _repository.verifyEmail(clean);
  }
}

class RequestSmsSender {
  const RequestSmsSender(this._repository);

  final AuthRepository _repository;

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

  final AuthRepository _repository;

  Future<Session> call(String base64) => _repository.uploadSmsReceipt(base64);
}

/// Receipt SMS go only in the tutor's own approved sender ID
class SaveSettings {
  const SaveSettings(this._repository);

  final AuthRepository _repository;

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

/// "Delete my account" (Google Play rule): Nexora deletes the account and
/// all its data within 30 days; the tutor can cancel until then.
class RequestAccountDeletion {
  const RequestAccountDeletion(this._repository);

  final AuthRepository _repository;

  Future<Session> call({String? reason}) => _repository.requestAccountDeletion(reason);

  Future<Session> cancel() => _repository.cancelAccountDeletion();
}
