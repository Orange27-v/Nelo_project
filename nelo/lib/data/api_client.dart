import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:nelo/config/environment.dart';
import 'package:nelo/data/api_exception.dart';
import 'package:nelo/data/token_store.dart';
import 'package:nelo/models/money.dart';
import 'package:nelo/services/device_identity_service.dart';

/// The single way the app talks to the API.
///
/// Everything that would otherwise be repeated at every call site lives here:
/// the bearer token, the 401 handling, and — the part that matters most —
/// turning a response into one of the typed failures in `api_exception.dart`.
///
/// A repository above this never sees a `DioException` or a status code. It
/// catches `InsufficientFundsException` or `RateLimitedException` and the
/// screen branches on that, which is why the withdrawal screen can tell
/// somebody how much they are short rather than "request failed".
class ApiClient {
  ApiClient({
    required TokenStore tokens,
    DeviceIdentityService? deviceIdentity,
    Dio? dio,
    String? baseUrl,
    this.onSessionExpired,
  })  : _tokens = tokens,
        _deviceIdentity = deviceIdentity,
        _dio = dio ?? Dio() {
    _dio.options
      ..baseUrl = baseUrl ?? Environment.apiBaseUrl
      ..connectTimeout = Environment.connectTimeout
      ..receiveTimeout = Environment.receiveTimeout
      ..headers = {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
      }
      // Every status is "successful" as far as Dio is concerned; this class
      // decides what each one means, in one place.
      ..validateStatus = (_) => true;

    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          final token = await _tokens.read();

          if (token != null) {
            options.headers['Authorization'] = 'Bearer $token';
          }

          final deviceIdentity = _deviceIdentity;
          if (deviceIdentity != null) {
            final identity = await deviceIdentity.getIdentity();
            options.headers.addAll(identity.toHeaders());
          }

          handler.next(options);
        },
      ),
    );

    if (kDebugMode) {
      _dio.interceptors.add(
        LogInterceptor(requestBody: true, responseBody: true, logPrint: _log),
      );
    }
  }

  final Dio _dio;
  final TokenStore _tokens;
  final DeviceIdentityService? _deviceIdentity;

  /// Fired once when the server rejects the token, after it has been cleared.
  /// The root router listens and sends the customer back to the door.
  final void Function()? onSessionExpired;

  Future<Map<String, dynamic>> get(
    String path, {
    Map<String, dynamic>? query,
  }) async =>
      _send(() => _dio.get(path, queryParameters: query));

  Future<Map<String, dynamic>> post(String path, {Object? body}) async =>
      _send(() => _dio.post(path, data: body));

  Future<Map<String, dynamic>> put(String path, {Object? body}) async =>
      _send(() => _dio.put(path, data: body));

  Future<Map<String, dynamic>> delete(String path, {Object? body}) async =>
      _send(() => _dio.delete(path, data: body));

  /// Multipart, for the one upload that is proxied through Laravel — story
  /// images. Video does not come through here; it goes straight to Bunny.
  Future<Map<String, dynamic>> upload(
    String path, {
    required FormData form,
    void Function(int sent, int total)? onProgress,
  }) async =>
      _send(
        () => _dio.post(
          path,
          data: form,
          options: Options(contentType: 'multipart/form-data'),
          onSendProgress: onProgress,
        ),
      );

  Future<Map<String, dynamic>> _send(
    Future<Response<dynamic>> Function() request,
  ) async {
    final Response<dynamic> response;

    try {
      response = await request();
    } on DioException catch (e) {
      // The server was never reached, so there is no `error` code to read.
      throw switch (e.type) {
        DioExceptionType.connectionTimeout ||
        DioExceptionType.sendTimeout ||
        DioExceptionType.receiveTimeout =>
          const NetworkException(
            code: 'timeout',
            message: 'That took too long. Check your connection and try again.',
          ),
        DioExceptionType.connectionError ||
        DioExceptionType.unknown =>
          const NetworkException(),
        _ => const ServerException(),
      };
    }

    final status = response.statusCode ?? 0;
    final body = _asMap(response.data);

    if (status >= 200 && status < 300) return body;

    throw await _failureFor(status, body);
  }

  /// Maps a status and body onto the failure the screens branch on.
  Future<ApiException> _failureFor(int status, Map<String, dynamic> body) async {
    final code = (body['error'] ?? 'unknown').toString();
    final message = (body['message'] ?? 'Something went wrong.').toString();

    if (status == 401) {
      // Cleared here rather than by the caller, so a token the server has
      // already rejected cannot be sent again by some other in-flight request.
      await _tokens.clear();
      onSessionExpired?.call();

      return const SessionExpiredException();
    }

    // Sized so the merchant is offered a top-up for the amount they are
    // actually short, rather than a generic failure.
    if (code == 'insufficient_funds') {
      return InsufficientFundsException(
        message: message,
        available: Money.fromJson(body['available_kobo']),
        required_: Money.fromJson(body['required_kobo']),
        shortfall: Money.fromJson(body['shortfall_kobo']),
      );
    }

    return switch (status) {
      403 => ForbiddenException(code: code, message: message),
      404 => NotFoundException(code: code, message: message),
      409 => ConflictException(code: code, message: message),
      410 => GoneException(code: code, message: message),
      422 => _unprocessable(code, message, body),
      423 => ForbiddenException(code: code, message: message),
      429 => RateLimitedException(
          code: code,
          message: message,
          retryAfter: body['retry_after'] is int
              ? Duration(seconds: body['retry_after'] as int)
              : null,
        ),
      502 || 503 || 504 => UpstreamException(code: code, message: message),
      _ => ServerException(message: message, status: status),
    };
  }

  /// A 422 is either a domain refusal with an `error` code — `below_minimum`,
  /// `account_not_payable` — or Laravel's field validation. They read the same
  /// on the wire and need different handling on screen.
  ApiException _unprocessable(
    String code,
    String message,
    Map<String, dynamic> body,
  ) {
    if (body['errors'] is Map) {
      final errors = (body['errors'] as Map).map(
        (key, value) => MapEntry(
          key.toString(),
          (value as List).map((m) => m.toString()).toList(),
        ),
      );

      return ValidationException(
        message: errors.values.firstOrNull?.firstOrNull ?? message,
        errors: errors,
      );
    }

    return ValidationException(code: code, message: message);
  }

  /// A 204 has no body, and some errors arrive as a bare string. Neither should
  /// reach a repository as anything but an empty map.
  Map<String, dynamic> _asMap(Object? data) => switch (data) {
        Map<String, dynamic> map => map,
        Map map => Map<String, dynamic>.from(map),
        _ => const {},
      };

  static void _log(Object object) => debugPrint('[api] $object');
}
