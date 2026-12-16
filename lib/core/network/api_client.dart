import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import 'package:nexora_tutor/core/config/api_config.dart';
import 'package:nexora_tutor/core/storage/token_storage.dart';

/// An error the screens can show as it is.
class ApiException implements Exception {
  ApiException(
    this.message, {
    this.statusCode,
    this.fieldErrors = const {},
    this.data = const {},
  });

  final String message;
  final int? statusCode;

  /// Laravel validation errors: field -> first message
  final Map<String, String> fieldErrors;

  /// The whole JSON body (retry_after, attempts_left ...)
  final Map<String, dynamic> data;

  bool get isUnauthorized => statusCode == 401;

  @override
  String toString() => message;
}

/// Talks to /api/v1 with JSON and the saved token.
///
///  - Every error becomes an [ApiException] with a message for the user.
///  - A 401 on a logged-in call runs [onUnauthorized] (back to login).
class ApiClient {
  ApiClient({
    required this.tokenStorage,
    http.Client? client,
    this.timeout = const Duration(seconds: 20),
  }) : _client = client ?? http.Client();

  final TokenStorage tokenStorage;
  final http.Client _client;
  final Duration timeout;

  void Function()? onUnauthorized;

  Future<Map<String, dynamic>> get(String path) => _send('GET', path);

  Future<Map<String, dynamic>> post(String path, [Map<String, dynamic>? body]) =>
      _send('POST', path, body);

  Future<Map<String, dynamic>> put(String path, [Map<String, dynamic>? body]) =>
      _send('PUT', path, body);

  Future<Map<String, dynamic>> delete(String path) => _send('DELETE', path);

  /// A file (Excel, a print page ...): the body as bytes and the headers.
  Future<({List<int> bytes, Map<String, String> headers})> download(String path) async {
    final request = http.Request('GET', Uri.parse('${ApiConfig.apiUrl}$path'));
    final token = await tokenStorage.read();
    if (token != null) request.headers['Authorization'] = 'Bearer $token';

    final http.Response response;
    try {
      // The whole file in 60 seconds (not only the first bytes)
      response = await http.Response.fromStream(await _client.send(request).timeout(timeout))
          .timeout(const Duration(seconds: 60));
    } on TimeoutException {
      throw ApiException('The server is not responding. Please try again.');
    } on SocketException {
      throw ApiException('No internet connection. Please check and try again.');
    } on http.ClientException {
      throw ApiException('Could not reach the server. Please try again.');
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return (bytes: response.bodyBytes, headers: response.headers);
    }
    final json = _decode(response.body);
    if (response.statusCode == 401 && token != null) onUnauthorized?.call();
    throw ApiException(_message(response.statusCode, json), statusCode: response.statusCode, data: json);
  }

  Future<Map<String, dynamic>> _send(
    String method,
    String path, [
    Map<String, dynamic>? body,
  ]) async {
    final request = http.Request(method, Uri.parse('${ApiConfig.apiUrl}$path'));
    request.headers['Accept'] = 'application/json';

    final token = await tokenStorage.read();
    if (token != null) {
      request.headers['Authorization'] = 'Bearer $token';
    }

    if (body != null) {
      request.headers['Content-Type'] = 'application/json';
      request.body = jsonEncode(body);
    }

    final http.Response response;
    try {
      response = await http.Response.fromStream(
        await _client.send(request).timeout(timeout),
      );
    } on TimeoutException {
      throw ApiException('The server is not responding. Please try again.');
    } on SocketException {
      throw ApiException('No internet connection. Please check and try again.');
    } on http.ClientException {
      throw ApiException('Could not reach the server. Please try again.');
    }

    final json = _decode(response.body);

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return json;
    }

    if (response.statusCode == 401 && token != null) {
      onUnauthorized?.call();
    }

    throw ApiException(
      _message(response.statusCode, json),
      statusCode: response.statusCode,
      fieldErrors: _fieldErrors(json),
      data: json,
    );
  }

  static Map<String, dynamic> _decode(String body) {
    try {
      final decoded = jsonDecode(body);
      if (decoded is Map<String, dynamic>) return decoded;
    } catch (_) {
      // not JSON (proxy error page ...)
    }
    return {};
  }

  static String _message(int status, Map<String, dynamic> json) {
    final errors = _fieldErrors(json);
    if (errors.isNotEmpty) return errors.values.first;

    final message = json['message'];
    if (message is String && message.trim().isNotEmpty) return message;

    return switch (status) {
      401 => 'Please log in again.',
      403 => 'You are not allowed to do this.',
      404 => 'Not found.',
      429 => 'Too many tries. Please wait a little and try again.',
      >= 500 => 'Server error ($status). Please try again.',
      _ => 'Request failed ($status). Please try again.',
    };
  }

  static Map<String, String> _fieldErrors(Map<String, dynamic> json) {
    final errors = json['errors'];
    if (errors is! Map) return const {};

    return {
      for (final entry in errors.entries)
        if (entry.value is List && (entry.value as List).isNotEmpty)
          entry.key.toString(): (entry.value as List).first.toString()
        else if (entry.value is String)
          entry.key.toString(): entry.value as String,
    };
  }
}
