import 'package:nexora_tutor/core/error/failure.dart';
import 'package:nexora_tutor/core/utils/phone.dart';
import 'package:nexora_tutor/features/auth/data/models/session.dart';
import 'package:nexora_tutor/features/profile/data/models/profile_form.dart';
import 'package:nexora_tutor/features/profile/domain/repositories/profile_repository.dart';

/// Checks the profile form on the phone (same rules as the server), then saves.
class UpdateProfile {
  const UpdateProfile(this._repository);

  final ProfileRepository _repository;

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

  final ProfileRepository _repository;

  /// null removes the photo
  Future<Session> call(String? base64) => _repository.setPhoto(base64);
}

class SetLogo {
  const SetLogo(this._repository);

  final ProfileRepository _repository;

  Future<Session> call(String? base64) => _repository.setLogo(base64);
}

class SendEmailCode {
  const SendEmailCode(this._repository);

  final ProfileRepository _repository;

  Future<String> call() => _repository.sendEmailCode();
}

class VerifyEmail {
  const VerifyEmail(this._repository);

  final ProfileRepository _repository;

  Future<Session> call(String code) async {
    final clean = code.replaceAll(RegExp(r'\D'), '');
    if (clean.length != 6) {
      throw const Failure('Enter the 6-digit code from the email.', type: FailureType.validation);
    }
    return _repository.verifyEmail(clean);
  }
}

/// "Delete my account" (Google Play rule): Nexora deletes the account and
/// all its data within 30 days; the tutor can cancel until then.
class RequestAccountDeletion {
  const RequestAccountDeletion(this._repository);

  final ProfileRepository _repository;

  Future<Session> call({String? reason}) => _repository.requestAccountDeletion(reason);

  Future<Session> cancel() => _repository.cancelAccountDeletion();
}
