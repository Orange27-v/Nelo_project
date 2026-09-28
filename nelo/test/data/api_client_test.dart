import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nelo/data/api_client.dart';
import 'package:nelo/data/api_exception.dart';
import 'package:nelo/data/token_store.dart';
import 'package:nelo/models/money.dart';
import 'package:nelo/services/device_identity_service.dart';

import '../support/fake_storage.dart';

/// The client's job is to turn what the server said into something a screen
/// can act on. These assert the mapping the backend actually produces — the
/// error codes are copied from its controllers, not invented here.
void main() {
  late Dio dio;
  late FakeStorage storage;
  late TokenStore tokens;
  late ApiClient api;
  var sessionExpiredFired = 0;

  /// Answers every request with one canned response.
  void respond(int status, Object body) {
    dio.httpClientAdapter = _StubAdapter(status: status, body: body);
  }

  setUp(() {
    sessionExpiredFired = 0;
    storage = FakeStorage();
    tokens = TokenStore(storage: storage);
    dio = Dio();
    api = ApiClient(
      tokens: tokens,
      dio: dio,
      baseUrl: 'http://test.local/api/v1',
      onSessionExpired: () => sessionExpiredFired++,
    );
  });

  group('the happy path', () {
    test('returns the decoded body', () async {
      respond(200, {'available_kobo': 2500});

      expect(await api.get('/customer/wallet'), {'available_kobo': 2500});
    });

    test('sends the bearer token when there is one', () async {
      await tokens.save('secret-token', profile: 'customer');

      late RequestOptions seen;
      dio.httpClientAdapter = _StubAdapter(
        status: 200,
        body: const {},
        onRequest: (options) => seen = options,
      );

      await api.get('/session');

      expect(seen.headers['Authorization'], 'Bearer secret-token');
    });

    test('sends no Authorization header before sign-in', () async {
      late RequestOptions seen;
      dio.httpClientAdapter = _StubAdapter(
        status: 202,
        body: const {},
        onRequest: (options) => seen = options,
      );

      await api.post('/auth/otp/request');

      expect(seen.headers.containsKey('Authorization'), isFalse);
    });

    test('treats a 204 with no body as an empty map', () async {
      respond(204, '');

      expect(await api.delete('/me'), isEmpty);
    });

    test('attaches device identity headers when DeviceIdentityService is configured', () async {
      final deviceIdentity = DeviceIdentityService(storage: FakeStorage());
      final clientWithDevice = ApiClient(
        tokens: tokens,
        deviceIdentity: deviceIdentity,
        dio: dio,
        baseUrl: 'http://test.local/api/v1',
      );

      late RequestOptions seen;
      dio.httpClientAdapter = _StubAdapter(
        status: 200,
        body: const {},
        onRequest: (options) => seen = options,
      );

      await clientWithDevice.get('/session');

      expect(seen.headers['X-Device-Fingerprint'], isNotNull);
      expect(seen.headers['X-Device-Is-Physical'], isNotNull);
      expect(seen.headers['X-Device-Platform'], isNotNull);
    });
  });

  group('a rejected session', () {
    test('clears the token and reports it once', () async {
      await tokens.save('stale-token', profile: 'customer');
      respond(401, {'message': 'Unauthenticated.'});

      await expectLater(
        api.get('/session'),
        throwsA(isA<SessionExpiredException>()),
      );

      // A token the server has already rejected must not survive to be sent
      // again by some other in-flight request.
      expect(await tokens.read(), isNull);
      expect(sessionExpiredFired, 1);
    });
  });

  group('money failures', () {
    test('carries the shortfall so a top-up can be sized', () async {
      respond(422, {
        'error': 'insufficient_funds',
        'message': 'Your wallet does not cover this. Top up to continue.',
        'available_kobo': 2000,
        'required_kobo': 3600,
        'shortfall_kobo': 1600,
      });

      try {
        await api.post('/business/leads/sync');
        fail('expected InsufficientFundsException');
      } on InsufficientFundsException catch (e) {
        expect(e.available, Money.fromNaira(20));
        expect(e.required_, Money.fromNaira(36));
        expect(e.shortfall, Money.fromNaira(16));
        expect(e.message, contains('Top up'));
      }
    });

    test('keeps the withdrawal refusal codes distinguishable', () async {
      for (final code in const [
        'below_minimum',
        'above_maximum',
        'account_not_payable',
      ]) {
        respond(422, {'error': code, 'message': 'nope'});

        try {
          await api.post('/customer/wallet/withdraw');
          fail('expected a failure for $code');
        } on ValidationException catch (e) {
          expect(e.code, code);
        }
      }
    });
  });

  group('everything else the backend answers with', () {
    test('maps a field-validation 422 to per-field messages', () async {
      respond(422, {
        'message': 'The given data was invalid.',
        'errors': {
          'phone': ['Enter a valid Nigerian mobile number.'],
          'dob': ['You must be at least 18 to earn on Nelo.'],
        },
      });

      try {
        await api.put('/customer/profile');
        fail('expected ValidationException');
      } on ValidationException catch (e) {
        expect(e.has('phone'), isTrue);
        expect(e.forField('dob'), contains('at least 18'));
        expect(e.forField('name'), isNull);
      }
    });

    test('maps a 409 to a conflict, keeping the code', () async {
      respond(409, {
        'error': 'withdrawal_in_flight',
        'message': 'You already have a withdrawal being processed.',
      });

      try {
        await api.post('/customer/wallet/withdraw');
        fail('expected ConflictException');
      } on ConflictException catch (e) {
        expect(e.code, 'withdrawal_in_flight');
      }
    });

    test('carries retry_after so the OTP countdown is real', () async {
      respond(429, {
        'error': 'resend_too_soon',
        'message': 'You can ask for another code in 42 seconds.',
        'retry_after': 42,
      });

      try {
        await api.post('/auth/otp/request');
        fail('expected RateLimitedException');
      } on RateLimitedException catch (e) {
        expect(e.retryAfter, const Duration(seconds: 42));
      }
    });

    test('maps an expired story to Gone', () async {
      respond(410, {'error': 'story_expired', 'message': 'That story has ended.'});

      await expectLater(
        api.get('/customer/stories/1'),
        throwsA(isA<GoneException>()),
      );
    });

    test('separates an upstream provider failure from our own', () async {
      respond(502, {
        'error': 'payment_provider_error',
        'message': 'We could not reach the payment provider.',
      });

      await expectLater(
        api.post('/business/wallet/top-up'),
        throwsA(isA<UpstreamException>()),
      );

      respond(500, {'message': 'Server Error'});

      await expectLater(
        api.get('/customer/wallet'),
        throwsA(isA<ServerException>()),
      );
    });

    test('maps a locked OTP challenge to a refusal, not a crash', () async {
      respond(423, {
        'error': 'challenge_locked',
        'message': 'Too many incorrect codes.',
      });

      try {
        await api.post('/auth/otp/verify');
        fail('expected ForbiddenException');
      } on ForbiddenException catch (e) {
        expect(e.code, 'challenge_locked');
      }
    });
  });

  group('no server at all', () {
    test('reports a timeout as a network problem, not a bug', () async {
      dio.httpClientAdapter = _ThrowingAdapter(DioExceptionType.receiveTimeout);

      await expectLater(
        api.get('/customer/wallet'),
        throwsA(isA<NetworkException>()),
      );
    });

    test('reports a dead connection the same way', () async {
      dio.httpClientAdapter = _ThrowingAdapter(DioExceptionType.connectionError);

      try {
        await api.get('/customer/wallet');
        fail('expected NetworkException');
      } on NetworkException catch (e) {
        // The one failure with no server-side code, because the server was
        // never reached.
        expect(e.message, contains('connection'));
      }
    });
  });
}

class _StubAdapter implements HttpClientAdapter {
  _StubAdapter({required this.status, required this.body, this.onRequest});

  final int status;
  final Object body;
  final void Function(RequestOptions)? onRequest;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<List<int>>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    onRequest?.call(options);

    return ResponseBody.fromString(
      body is String ? body as String : _encode(body),
      status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  String _encode(Object value) =>
      const JsonEncoderShim().convert(value);

  @override
  void close({bool force = false}) {}
}

class _ThrowingAdapter implements HttpClientAdapter {
  _ThrowingAdapter(this.type);

  final DioExceptionType type;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<List<int>>? requestStream,
    Future<void>? cancelFuture,
  ) async =>
      throw DioException(requestOptions: options, type: type);

  @override
  void close({bool force = false}) {}
}

/// Tiny shim so the stub does not need a dart:convert import at the top of a
/// file that is otherwise about HTTP.
class JsonEncoderShim {
  const JsonEncoderShim();

  String convert(Object value) => _json(value);

  static String _json(Object? value) => switch (value) {
        null => 'null',
        bool b => '$b',
        num n => '$n',
        String s => '"${s.replaceAll('"', r'\"')}"',
        List list => '[${list.map(_json).join(',')}]',
        Map map => '{${map.entries.map((e) => '"${e.key}":${_json(e.value)}').join(',')}}',
        _ => '"$value"',
      };
}
