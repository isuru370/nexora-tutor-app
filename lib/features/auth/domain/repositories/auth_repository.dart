import '../entities/otp_sent.dart';
import '../entities/profile_form.dart';
import '../entities/session.dart';

/// Every method throws a [Failure] (core/error/failure.dart) on error.
abstract class AuthRepository {
  Future<bool> isLoggedIn();

  /// Sends the SMS code. [mobile] is 94XXXXXXXXX.
  Future<OtpSent> requestOtp(String mobile);

  /// Checks the code, saves the token and the session on the phone.
  Future<Session> verifyOtp({required String mobile, required String code});

  /// Latest session from the server (also saved on the phone).
  Future<Session> getCurrentSession();

  /// Session saved on the phone at the last login / refresh (offline).
  Future<Session?> getSavedSession();

  /// First login: the name
  Future<Session> register(String name);

  /// The profile form (the first save sends it to Nexora for approval)
  Future<Session> updateProfile(ProfileForm form);

  /// base64 JPEG / PNG, or null to remove
  Future<Session> setPhoto(String? base64);
  Future<Session> setLogo(String? base64);

  /// 6-digit email code
  Future<String> sendEmailCode();
  Future<Session> verifyEmail(String code);

  /// SMS sender name (Nexora approves after payment)
  /// The tutor accepted the prices (asked on the phone first)
  Future<Session> requestSmsSender(String name);

  /// "Delete my account" (asked / cancelled)
  Future<Session> requestAccountDeletion(String? reason);
  Future<Session> cancelAccountDeletion();

  /// Bank receipt photo, base64
  Future<Session> uploadSmsReceipt(String base64);

  /// Settings page, server keys (needs internet)
  Future<Session> saveSettings(Map<String, Object> changes);

  /// Close a message from Nexora
  Future<Session> readNotice(int id);

  /// Logs out on the server (if reachable) and always on the phone.
  Future<void> logout();

  /// Forgets the login on the phone only.
  Future<void> clearLocalSession();
}
