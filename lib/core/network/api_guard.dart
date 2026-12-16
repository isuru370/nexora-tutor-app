import 'package:nexora_tutor/core/error/failure.dart';
import 'package:nexora_tutor/core/network/api_client.dart';

/// Runs a server call; an [ApiException] (data layer) becomes a [Failure] (domain).
Future<T> guardApi<T>(Future<T> Function() action) async {
  try {
    return await action();
  } on ApiException catch (e) {
    throw Failure(e.message, type: failureTypeOf(e));
  }
}

FailureType failureTypeOf(ApiException e) {
  final status = e.statusCode;
  if (status == null) return FailureType.network;
  if (status == 401) return FailureType.unauthorized;
  if (status == 403) return FailureType.forbidden;
  if (status == 422) return FailureType.validation;
  if (status == 429) return FailureType.tooManyRequests;
  // 502 / 503 / 504: server not reachable -> keep working offline
  if (status == 502 || status == 503 || status == 504) return FailureType.network;
  return FailureType.server;
}
