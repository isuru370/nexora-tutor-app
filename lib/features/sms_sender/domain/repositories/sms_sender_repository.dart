import 'package:nexora_tutor/features/auth/data/models/session.dart';

/// The tutor's own SMS sender ID (Nexora approves after payment)
abstract class SmsSenderRepository {
  /// The tutor accepted the prices (asked on the phone first)
  Future<Session> requestSmsSender(String name);

  /// Bank receipt photo, base64
  Future<Session> uploadSmsReceipt(String base64);
}
