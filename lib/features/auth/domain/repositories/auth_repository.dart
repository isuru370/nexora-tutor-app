import 'package:nexora_tutor/features/auth/data/models/otp_sent.dart';
import 'package:nexora_tutor/features/auth/data/models/session.dart';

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

  /// Close a message from Nexora
  Future<Session> readNotice(int id);

  /// Logs out on the server (if reachable) and always on the phone.
  Future<void> logout();

  /// Forgets the login on the phone only.
  Future<void> clearLocalSession();
}
