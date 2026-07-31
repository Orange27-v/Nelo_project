import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nelo/data/api_client.dart';
import 'package:nelo/data/repositories/app_repository.dart';
import 'package:nelo/data/token_store.dart';
import 'package:nelo/models/app_update.dart';

import '../support/fake_storage.dart';

/// Reading the update floor.
///
/// One rule matters more than the rest and it is the reason this file exists:
/// a check that cannot be completed must answer "nothing to do". A gate that
/// closed on a failed request would turn a brief outage into every install on
/// the network locking itself out at once — and everybody who could fix it
/// would be behind the same gate.
void main() {
  late Dio dio;
  late AppRepository app;

  setUp(() {
    // package_info_plus reaches the platform channel; the binding has to exist
    // even though these tests only exercise the network side.
    TestWidgetsFlutterBinding.ensureInitialized();

    dio = Dio();

    app = AppRepository(
      api: ApiClient(
        tokens: TokenStore(storage: FakeStorage()),
        dio: dio,
        baseUrl: 'http://test.local/api/v1',
      ),
    );
  });

  test('reads the floor the server published', () async {
    dio.httpClientAdapter = _Stub(status: 200, body: {
      'min_build': 12,
      'latest_build': 20,
      'latest_version': '1.4.0',
      'store_url': 'https://play.google.com/store/apps/details?id=ng.nelo.app',
    });

    final update = await app.requirement();

    expect(update.minBuild, 12);
    expect(update.requirementFor(11), UpdateRequirement.required);
    expect(update.requirementFor(12), UpdateRequirement.optional);
  });

  group('never blocks when it cannot ask', () {
    test('the server is unreachable', () async {
      dio.httpClientAdapter = _Throwing();

      expect((await app.requirement()).requirementFor(1),
          UpdateRequirement.none);
    });

    test('the server answers an error', () async {
      dio.httpClientAdapter = _Stub(status: 500, body: const {});

      expect((await app.requirement()).requirementFor(1),
          UpdateRequirement.none);
    });

    test('the body is not what was expected', () async {
      // A response this cannot understand is not grounds for locking somebody
      // out of their own wallet.
      dio.httpClientAdapter = _Stub(status: 200, body: {'min_build': 'twelve'});

      expect((await app.requirement()).requirementFor(1),
          UpdateRequirement.none);
    });

    test('the endpoint is missing entirely', () async {
      // An older server that has never heard of this route. The app has to
      // keep working against it.
      dio.httpClientAdapter = _Stub(status: 404, body: const {});

      expect((await app.requirement()).requirementFor(1),
          UpdateRequirement.none);
    });
  });
}

class _Stub implements HttpClientAdapter {
  _Stub({required this.status, required this.body});

  final int status;
  final Object body;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<List<int>>? requestStream,
    Future<void>? cancelFuture,
  ) async =>
      ResponseBody.fromString(
        jsonEncode(body),
        status,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        },
      );

  @override
  void close({bool force = false}) {}
}

class _Throwing implements HttpClientAdapter {
  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<List<int>>? requestStream,
    Future<void>? cancelFuture,
  ) async =>
      throw DioException.connectionError(
        requestOptions: options,
        reason: 'no route to host',
      );

  @override
  void close({bool force = false}) {}
}
