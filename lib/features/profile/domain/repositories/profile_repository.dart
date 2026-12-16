import 'package:nexora_tutor/features/auth/data/models/session.dart';
import 'package:nexora_tutor/features/profile/data/models/profile_form.dart';

/// The tutor's profile. Every method throws a [Failure] on error and
/// answers with the new session (also saved on the phone).
abstract class ProfileRepository {
  /// The profile form (the first save sends it to Nexora for approval)
  Future<Session> updateProfile(ProfileForm form);

  /// base64 JPEG / PNG, or null to remove
  Future<Session> setPhoto(String? base64);
  Future<Session> setLogo(String? base64);

  /// 6-digit email code
  Future<String> sendEmailCode();
  Future<Session> verifyEmail(String code);

  /// "Delete my account" (asked / cancelled)
  Future<Session> requestAccountDeletion(String? reason);
  Future<Session> cancelAccountDeletion();
}
