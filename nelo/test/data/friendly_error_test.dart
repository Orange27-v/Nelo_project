import 'package:flutter_test/flutter_test.dart';
import 'package:nelo/data/api_exception.dart';
import 'package:nelo/data/friendly_error.dart';
import 'package:nelo/models/money.dart';

/// What people actually read when something fails.
///
/// These assert on the *shape* of the wording rather than exact strings, so
/// the copy can be improved without a test rewrite — but the two rules behind
/// it cannot quietly be dropped.
void main() {
  test('tells somebody what to do, not just that they were wrong', () {
    // "Invalid code" is a verdict. This has to be an instruction.
    expect(
      friendlyError(const ConflictException(
        code: 'invalid_code',
        message: 'The code is invalid.',
      )),
      contains('try again'),
    );

    expect(
      friendlyError(const ConflictException(
        code: 'code_expired',
        message: 'Expired.',
      )),
      contains('new one'),
    );
  });

  test('points a wrong-door signup at the right door', () {
    expect(
      friendlyError(const ConflictException(
        code: 'phone_already_registered',
        message: 'Taken.',
      )),
      contains('Sign in'),
    );

    expect(
      friendlyError(const ConflictException(
        code: 'phone_not_registered',
        message: 'Unknown.',
      )),
      contains('Create one'),
    );
  });

  test('never blames the person for our own failure', () {
    for (final ours in [
      const NetworkException(),
      const ServerException(message: 'Internal Server Error'),
      const UpstreamException(code: 'upstream', message: 'Bad gateway'),
    ]) {
      final message = friendlyError(ours).toLowerCase();

      expect(message, isNot(contains('invalid')));
      expect(message, isNot(contains('you must')));
      expect(message, contains('try again'),
          reason: 'our failures should offer a retry, got: $message');
    }
  });

  test('says how long to wait rather than just refusing', () {
    expect(
      friendlyError(const RateLimitedException(
        code: 'resend_too_soon',
        message: 'Slow down.',
        retryAfter: Duration(seconds: 45),
      )),
      contains('45 seconds'),
    );

    expect(
      friendlyError(const RateLimitedException(
        code: 'resend_too_soon',
        message: 'Slow down.',
        retryAfter: Duration(minutes: 2),
      )),
      contains('2 minutes'),
    );
  });

  test('puts the actual shortfall in front of somebody', () {
    final message = friendlyError(InsufficientFundsException(
      available: Money.fromNaira(1200),
      required_: Money.fromNaira(5000),
      shortfall: Money.fromNaira(3800),
      message: 'raw server text',
    ));

    // Grouped, because a figure somebody has to count digits in is not a
    // figure they can act on.
    expect(message, contains('₦1,200'));
    expect(message, contains('₦3,800'));
  });

  test('keeps a validation message the server already wrote for people', () {
    // "Enter a valid Nigerian mobile number" is clearer than anything a
    // generic mapper would say, so it is passed through rather than replaced.
    expect(
      friendlyError(const ValidationException(
        message: 'Enter a valid Nigerian mobile number.',
        errors: {'phone': ['Enter a valid Nigerian mobile number.']},
      )),
      'Enter a valid Nigerian mobile number.',
    );
  });

  test('still says something when the server said nothing', () {
    expect(
      friendlyError(const ConflictException(code: 'weird_new_code', message: '')),
      isNotEmpty,
    );
  });
}
