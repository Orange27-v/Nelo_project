import 'package:nelo/models/money.dart';

/// A failure the API reported, in a form a screen can act on.
///
/// The backend answers every domain failure with a stable `error` code and a
/// message written for a customer — `insufficient_funds`, `resend_too_soon`,
/// `balance_remaining`. Screens branch on the code; the message is shown as-is
/// rather than replaced with something generic, because the server's wording is
/// the one that has been thought about ("Withdraw your ₦500 before closing the
/// account", not "Something went wrong").
sealed class ApiException implements Exception {
  const ApiException({
    required this.code,
    required this.message,
    this.status,
  });

  /// Stable machine code. Branch on this, never on the message.
  final String code;

  /// Written for the person holding the phone. Safe to display.
  final String message;

  final int? status;

  @override
  String toString() => '$runtimeType($code): $message';
}

/// 422 — the request was understood and refused.
///
/// Carries Laravel's per-field errors so a form can mark the offending input
/// rather than showing one message above everything.
final class ValidationException extends ApiException {
  const ValidationException({
    required super.message,
    this.errors = const {},
    super.code = 'validation_failed',
    super.status = 422,
  });

  /// field name → the messages for it.
  final Map<String, List<String>> errors;

  /// The first message for [field], if it was rejected.
  String? forField(String field) => errors[field]?.firstOrNull;

  bool has(String field) => errors.containsKey(field);
}

/// 409 — the state moved underneath the request.
///
/// `request_not_pending` (somebody already answered), `already_connected`,
/// `withdrawal_in_flight`, `balance_remaining`. Almost always the right response
/// is to refresh and show what is true now.
final class ConflictException extends ApiException {
  const ConflictException({
    required super.code,
    required super.message,
    super.status = 409,
  });
}

/// The wallet does not cover it.
///
/// Kept separate from the other 422s because the screen response is specific:
/// a merchant gets a top-up call to action sized by the shortfall.
final class InsufficientFundsException extends ApiException {
  const InsufficientFundsException({
    required super.message,
    required this.available,
    required this.required_,
    required this.shortfall,
    super.code = 'insufficient_funds',
    super.status = 422,
  });

  final Money available;
  final Money required_;
  final Money shortfall;
}

/// 401 — the token is gone or was never valid.
///
/// The interceptor clears the session before this is thrown, so anything
/// catching it only has to route back to the door.
final class SessionExpiredException extends ApiException {
  const SessionExpiredException({
    super.code = 'session_expired',
    super.message = 'Please sign in again.',
    super.status = 401,
  });
}

/// 403 — authenticated, and still not allowed.
final class ForbiddenException extends ApiException {
  const ForbiddenException({
    required super.code,
    required super.message,
    super.status = 403,
  });
}

final class NotFoundException extends ApiException {
  const NotFoundException({
    required super.code,
    required super.message,
    super.status = 404,
  });
}

/// 429 — too fast, or a ceiling reached.
///
/// [retryAfter] is present for the OTP resend cooldown, which the screen turns
/// into a visible countdown rather than a disabled button with no explanation.
final class RateLimitedException extends ApiException {
  const RateLimitedException({
    required super.code,
    required super.message,
    this.retryAfter,
    super.status = 429,
  });

  final Duration? retryAfter;
}

/// 410 — it was there and its time is up. An expired story, an expired code.
final class GoneException extends ApiException {
  const GoneException({
    required super.code,
    required super.message,
    super.status = 410,
  });
}

/// 502 — an upstream provider failed: Paystack, Termii, Bunny.
///
/// Distinct from a bug on our side, and the honest thing to tell someone is
/// that it is worth trying again shortly.
final class UpstreamException extends ApiException {
  const UpstreamException({
    required super.code,
    required super.message,
    super.status = 502,
  });
}

/// 5xx from our own server. Not the customer's problem and not retryable by
/// pressing harder.
final class ServerException extends ApiException {
  const ServerException({
    super.code = 'server_error',
    super.message = 'Something went wrong on our side. Please try again.',
    super.status,
  });
}

/// No usable connection, or the request timed out.
///
/// The one failure with no `error` code from the server, because the server was
/// never reached.
final class NetworkException extends ApiException {
  const NetworkException({
    super.code = 'network_unavailable',
    super.message = 'No connection. Check your network and try again.',
    super.status,
  });
}
