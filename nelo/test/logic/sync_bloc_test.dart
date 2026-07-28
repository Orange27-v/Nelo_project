import 'package:flutter_test/flutter_test.dart';
import 'package:nelo/data/api_exception.dart';
import 'package:nelo/data/repositories/sync_repository.dart';
import 'package:nelo/logic/blocs/sync/sync_bloc.dart';
import 'package:nelo/models/business_card.dart';
import 'package:nelo/models/connection.dart';
import 'package:nelo/models/money.dart';
import 'package:nelo/models/sync_request.dart';
import 'package:nelo/services/device_contacts.dart';

void main() {
  late _StubSyncs syncs;
  late _StubContacts contacts;

  setUp(() {
    syncs = _StubSyncs();
    contacts = _StubContacts();
  });

  SyncBloc build() => SyncBloc(syncs: syncs, contacts: contacts);

  Future<SyncState> loaded(SyncBloc bloc) =>
      bloc.stream.firstWhere((state) => !state.isLoading);

  test('splits requests by who is waiting on whom', () async {
    syncs.stubRequests = [
      _request(id: 1, awaitingYou: true, initiator: 'business'),
      _request(id: 2, awaitingYou: false, initiator: 'customer'),
    ];

    final bloc = build();
    final done = loaded(bloc);

    bloc.add(const SyncsRequested());

    final state = await done;

    // The badge on the Syncs tab counts asks the customer has to answer, not
    // ones they sent — a count of your own outbox is not a to-do list.
    expect(state.awaitingYou.map((r) => r.id), [1]);
    expect(state.sent.map((r) => r.id), [2]);

    await bloc.close();
  });

  test('flags active connections this device never saved a contact for',
      () async {
    syncs.stubConnections = [_connection(id: 10), _connection(id: 11)];
    contacts.already = {10};

    final bloc = build();
    final done = loaded(bloc);

    bloc.add(const SyncsRequested());

    final state = await done;

    // A merchant who accepted while the app was closed produces exactly this:
    // the reward is running and they have been charged, but the number is not
    // in the phone yet.
    expect(state.unwritten.map((c) => c.id), [11]);

    await bloc.close();
  });

  test('a failed refresh keeps what is already on screen', () async {
    syncs.stubConnections = [_connection(id: 10)];

    final bloc = build();
    final first = loaded(bloc);
    bloc.add(const SyncsRequested());
    await first;

    syncs.failure = const NetworkException();

    final second = loaded(bloc);
    bloc.add(const SyncsRequested(silent: true));

    final state = await second;

    expect(state.status, isNot(SyncStatus.failed));
    expect(state.connections, hasLength(1));

    await bloc.close();
  });

  test('a first load with nothing to keep shows the error', () async {
    syncs.failure = const NetworkException();

    final bloc = build();
    final done = loaded(bloc);

    bloc.add(const SyncsRequested());

    expect((await done).status, SyncStatus.failed);

    await bloc.close();
  });

  test('reporting a business leaves the connection and the reward standing',
      () async {
    syncs.stubConnections = [_connection(id: 10)];

    final bloc = build();
    final first = loaded(bloc);
    bloc.add(const SyncsRequested());
    await first;

    final reported = bloc.stream.firstWhere((s) => s.message != null);

    bloc.add(const ConnectionFlagged(connectionId: 10, reason: 'spam'));

    final state = await reported;

    // Otherwise "report them" becomes a way to claw the ₦36 back, and every
    // dispute turns into a refund button. An administrator decides.
    expect(state.active, hasLength(1));
    expect(syncs.flagged, [10]);

    await bloc.close();
  });

  test('unsyncing replaces the connection with the broken one', () async {
    syncs.stubConnections = [_connection(id: 10)];

    final bloc = build();
    final first = loaded(bloc);
    bloc.add(const SyncsRequested());
    await first;

    final after = bloc.stream.firstWhere((s) => s.active.isEmpty);

    bloc.add(const ConnectionUnsynced(10));

    expect((await after).connections.single.status, 'broken');

    await bloc.close();
  });
}

SyncRequest _request({
  required int id,
  required bool awaitingYou,
  required String initiator,
}) =>
    SyncRequest(
      id: id,
      status: 'pending',
      initiator: initiator,
      awaitingYou: awaitingYou,
      requestedAt: DateTime.now(),
      business: const BusinessCard(id: 7, name: 'Emeka', category: 'Fashion'),
      reward: const Money.fromKobo(2500),
    );

Connection _connection({required int id, String status = 'active'}) =>
    Connection(
      id: id,
      status: status,
      syncedAt: DateTime.now(),
      counterparty: Counterparty(
        kind: 'business',
        id: id,
        name: 'Emeka',
        phone: '+2348031234567',
        category: 'Fashion',
      ),
    );

class _StubSyncs implements SyncRepository {
  List<SyncRequest> stubRequests = const [];
  List<Connection> stubConnections = const [];
  ApiException? failure;
  final List<int> flagged = [];

  @override
  Future<List<SyncRequest>> requests({int page = 1}) async {
    final error = failure;
    if (error != null) throw error;

    return stubRequests;
  }

  @override
  Future<List<Connection>> connections({int page = 1}) async {
    final error = failure;
    if (error != null) throw error;

    return stubConnections;
  }

  @override
  Future<Connection> unsync(int connectionId) async =>
      _connection(id: connectionId, status: 'broken');

  @override
  Future<void> flag(int connectionId,
      {required String reason, String? detail}) async {
    flagged.add(connectionId);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName} is not stubbed');
}

class _StubContacts implements DeviceContacts {
  Set<int> already = const {};

  @override
  Future<Set<int>> writtenConnectionIds() async => already;

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName} is not stubbed');
}
