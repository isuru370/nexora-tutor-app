import 'package:equatable/equatable.dart';

/// The SMS code was sent.
class OtpSent extends Equatable {
  const OtpSent({required this.mobile, required this.expiresIn});

  /// 94XXXXXXXXX
  final String mobile;

  /// Seconds until the code expires
  final int expiresIn;

  @override
  List<Object?> get props => [mobile, expiresIn];
}
