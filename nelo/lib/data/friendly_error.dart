import 'package:nelo/data/api_exception.dart';

/// Turns a failure into something worth reading.
///
/// Two rules, and they are why this exists rather than showing `e.message`:
///
/// **Say what to do next.** "Invalid code" tells somebody they are wrong.
/// "That code was not right — check it and try again" tells them what to do.
/// Every string here ends with an action or a reassurance.
///
/// **Never blame the person for our problem.** A timeout, a 500 and a dropped
/// connection are all ours. They get "try again", not "invalid request".
///
/// Branching is on `code`, never on the server's prose — codes are stable and
/// the prose is not. Where the server's own message is already the clearest
/// thing available, it is used as the fallback rather than replaced with
/// something vaguer.
String friendlyError(ApiException error) => switch (error) {
      // --- signing in -------------------------------------------------------
      ApiException(code: 'phone_already_registered') =>
        'That number already has an account. Sign in instead.',

      ApiException(code: 'phone_not_registered') =>
        'We could not find an account for that number. Create one instead.',

      ApiException(code: 'invalid_code') =>
        'That code was not right. Check it and try again.',

      ApiException(code: 'code_expired') =>
        'That code has expired. Ask for a new one.',

      ApiException(code: 'no_challenge') =>
        'Ask for a code first, then enter it here.',

      ApiException(code: 'challenge_locked') =>
        'Too many wrong codes. Wait a few minutes, then ask for a new one.',

      ApiException(code: 'too_many_sends') =>
        'That is a lot of codes. Wait a while before asking for another.',

      // The server tells us how long, and a countdown is more use than a
      // scolding — so the number goes in the sentence.
      RateLimitedException(:final retryAfter) => retryAfter == null
          ? 'Slow down a moment, then try again.'
          : 'Wait ${_seconds(retryAfter)} before asking for another code.',

      // --- money ------------------------------------------------------------
      InsufficientFundsException(:final available, :final shortfall) =>
        'You have ${available.formatGrouped()} — '
            '${shortfall.formatGrouped()} short.',

      // --- ours, not theirs -------------------------------------------------
      NetworkException() =>
        'No connection. Check your network and try again.',

      UpstreamException() =>
        'That service is not responding. Nothing has changed — try again '
            'shortly.',

      ServerException() =>
        'Something went wrong on our side. Try again in a moment.',

      SessionExpiredException() =>
        'You have been signed out. Sign in again to continue.',

      // --- everything else --------------------------------------------------
      //
      // Validation messages are written for people already ("Enter a valid
      // Nigerian mobile number"), so passing them through beats replacing
      // them with something more generic.
      _ => error.message.isEmpty
          ? 'That did not work. Try again.'
          : error.message,
    };

String _seconds(Duration duration) {
  final seconds = duration.inSeconds;

  if (seconds < 60) return '$seconds seconds';

  final minutes = (seconds / 60).ceil();

  return minutes == 1 ? 'a minute' : '$minutes minutes';
}
