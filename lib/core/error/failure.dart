import 'package:equatable/equatable.dart';

enum FailureType {
  /// No internet / timeout / server down
  network,

  /// Token no longer valid
  unauthorized,

  /// Account disabled / not allowed
  forbidden,

  /// Wrong input (wrong code, invalid number ...)
  validation,

  /// Too many tries
  tooManyRequests,

  /// Anything else from the server
  server,
}

/// What the domain and presentation layers see when something goes wrong.
/// The data layer turns every exception into one of these.
class Failure extends Equatable implements Exception {
  const Failure(this.message, {this.type = FailureType.server});

  final String message;
  final FailureType type;

  bool get isNetwork => type == FailureType.network;
  bool get isUnauthorized => type == FailureType.unauthorized;
  bool get isForbidden => type == FailureType.forbidden;

  @override
  List<Object?> get props => [message, type];

  @override
  String toString() => message;
}
