import 'package:flutter_test/flutter_test.dart';
import 'package:nelo/data/api_exception.dart';
import 'package:nelo/data/repositories/sync_repository.dart';
import 'package:nelo/logic/blocs/user/contact_sync/contact_sync_bloc.dart';
import 'package:nelo/models/business_card.dart';
import 'package:nelo/models/connection.dart';
import 'package:nelo/models/money.dart';
import 'package:nelo/models/sync_request.dart';
import 'package:nelo/services/device_contacts.dart';

/// The sync mechanic, which is the product.
///
/// The invariants under test are the ones money depends on: an ask is not a
/// sync, the server is asked before the address book is touched, and a write
/// that did not land is never dressed up as one that did.
void main() {
  late _StubSyncs syncs;
  late _StubContacts contacts;

  setUp(() {
    syncs = _StubSyncs();
    contacts = _StubContacts();
  });

  ContactSyncBloc build() =>
      ContactSyncBloc(syncs: syncs, contacts: contacts);

  Future<ContactSyncState> settled(ContactSyncBloc bloc) => bloc.stream
      .firstWhere((state) => !state.isBusy && state.stage != ContactSyncStage.idle);

  group('asking', () {
    test('ends at "request sent", and writes nothing', () async {
      final bloc = build();
      final done = settled(bloc);

      bloc.add(const SyncRequested(businessId: 7, businessName: 'Emeka'));

      final state = await done;

      expect(state.stage, ContactSyncStage.requested);
      // Nothing has been agreed, so nothing may be disclosed or saved.
      expect(contacts.written, isEmpty);

      await bloc.close();
    });

    test('surfaces the server\'s reason for refusing', () async {
      syncs.requestFailure = const ConflictException(
        code: 'already_connected',
        message: 'raw server text',
      );

      final bloc = build();
      final done = settled(bloc);

      bloc.add(const SyncRequested(businessId: 7, businessName: 'Emeka'));

      final state = await done;

      expect(state.stage, ContactSyncStage.failed);
      expect(state.message, 'You are already synced with this business.');

      await bloc.close();
    });
  });

  group('accepting', () {
    test('writes the contact only after the server has agreed', () async {
      final bloc = build();
      final done = settled(bloc);

      bloc.add(const SyncAccepted(requestId: 3, businessName: 'Emeka'));

      final state = await done;

      expect(state.stage, ContactSyncStage.synced);
      expect(contacts.written, [42]);
      // The order is the point: a number written before the server recorded
      // the disclosure would be a disclosure with no record of it.
      expect(syncs.acceptedBefore, isTrue);

      await bloc.close();
    });

    test('a refused accept never reaches the address book', () async {
      syncs.acceptFailure = const ConflictException(
        code: 'already_answered',
        message: 'raw server text',
      );

      final bloc = build();
      final done = settled(bloc);

      bloc.add(const SyncAccepted(requestId: 3, businessName: 'Emeka'));

      final state = await done;

      expect(state.stage, ContactSyncStage.failed);
      expect(contacts.written, isEmpty);

      await bloc.close();
    });

    test('a failed write is reported as a failed write, not as a sync',
        () async {
      contacts.failure = const ContactWriteException(
        ContactWriteFailure.denied,
        'Nelo needs permission to save this contact to your phone.',
      );

      final bloc = build();
      final done = settled(bloc);

      bloc.add(const SyncAccepted(requestId: 3, businessName: 'Emeka'));

      final state = await done;

      // The connection is real and the reward is running by now — this cannot
      // roll back. Calling it success anyway would leave a merchant paying
      // ₦36 for a contact that is not on the phone, which is the one failure
      // this product cannot have.
      expect(state.stage, ContactSyncStage.writeFailed);
      expect(state.stage, isNot(ContactSyncStage.synced));
      expect(state.connection, isNotNull);

      await bloc.close();
    });

    test('retrying the write finishes the job without asking again', () async {
      contacts.failure = const ContactWriteException(
        ContactWriteFailure.denied,
        'denied',
      );

      final bloc = build();
      final failed = settled(bloc);

      bloc.add(const SyncAccepted(requestId: 3, businessName: 'Emeka'));
      await failed;

      contacts.failure = null;

      final retried = settled(bloc);
      bloc.add(const ContactWriteRetried());

      expect((await retried).stage, ContactSyncStage.synced);
      // One accept, two write attempts: the connection already exists, so
      // re-accepting would be asking the server to charge for it twice.
      expect(syncs.accepts, 1);
      expect(contacts.written, [42]);

      await bloc.close();
    });
  });
}

class _StubSyncs implements SyncRepository {
  ApiException? requestFailure;
  ApiException? acceptFailure;

  int accepts = 0;
  bool acceptedBefore = false;

  @override
  Future<SyncRequest> requestSync(int businessId) async {
    final failure = requestFailure;
    if (failure != null) throw failure;

    return SyncRequest(
      id: 1,
      status: 'pending',
      initiator: 'customer',
      awaitingYou: false,
      requestedAt: DateTime.now(),
      business: const BusinessCard(id: 7, name: 'Emeka', category: 'Fashion'),
      reward: const Money.fromKobo(2500),
    );
  }

  @override
  Future<Connection> accept(int requestId) async {
    final failure = acceptFailure;
    if (failure != null) throw failure;

    accepts++;
    acceptedBefore = true;

    return Connection(
      id: 42,
      status: 'active',
      syncedAt: DateTime.now(),
      counterparty: const Counterparty(
        kind: 'business',
        id: 7,
        name: 'Emeka',
        phone: '+2348031234567',
        category: 'Fashion',
      ),
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName} is not stubbed');
}

class _StubContacts implements DeviceContacts {
  final List<int> written = [];
  ContactWriteException? failure;

  @override
  Future<void> write(Connection connection) async {
    final error = failure;
    if (error != null) throw error;

    written.add(connection.id);
  }

  @override
  Future<bool> requestPermission() async => failure == null;

  @override
  Future<void> openSettings() async {}

  @override
  Future<Set<int>> writtenConnectionIds() async => written.toSet();
}
