import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nelo/data/repositories/sync_repository.dart';
import 'package:nelo/models/business_card.dart';
import 'package:nelo/models/connection.dart';
import 'package:nelo/models/money.dart';
import 'package:nelo/models/sync_request.dart';
import 'package:nelo/services/device_contacts.dart';
import 'package:nelo/widgets/contact_sync_modal.dart';

/// What the modal is allowed to say.
///
/// The words matter more than usual here. "Synced" means a number was
/// exchanged and is now in the phone; "request sent" means nothing has
/// happened yet. Using the first where the second is true would be the app
/// telling somebody they have earned ₦25 that nobody has agreed to pay.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late _StubSyncs syncs;
  late _StubContacts contacts;

  setUp(() {
    syncs = _StubSyncs();
    contacts = _StubContacts();
  });

  Future<void> open(
    WidgetTester tester,
    void Function(BuildContext context) launch,
  ) async {
    await tester.pumpWidget(
      MultiRepositoryProvider(
        providers: [
          RepositoryProvider<SyncRepository>.value(value: syncs),
          RepositoryProvider<DeviceContacts>.value(value: contacts),
        ],
        child: MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () => launch(context),
                child: const Text('Go'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Go'));
    await tester.pump();
  }

  testWidgets('an ask ends at "request sent", never at "synced"',
      (tester) async {
    await open(
      tester,
      (context) => ContactSyncModal.request(
        context,
        businessId: 7,
        businessName: 'Emeka Fashions',
      ),
    );

    await tester.pump();

    expect(find.text('Request sent'), findsOneWidget);
    expect(find.text('Synced'), findsNothing);
    expect(contacts.written, isEmpty);

    await tester.pump(const Duration(seconds: 2));
  });

  testWidgets('accepting says synced once the contact is on the phone',
      (tester) async {
    await open(
      tester,
      (context) => ContactSyncModal.accept(
        context,
        requestId: 3,
        businessName: 'Emeka Fashions',
      ),
    );

    await tester.pump();
    await tester.pump();

    expect(find.text('Synced'), findsOneWidget);
    expect(contacts.written, [42]);

    await tester.pump(const Duration(seconds: 2));
  });

  testWidgets('a refused address book is shown as such, with a way out',
      (tester) async {
    contacts.failure = const ContactWriteException(
      ContactWriteFailure.denied,
      'Nelo needs permission to save this contact to your phone.',
    );

    await open(
      tester,
      (context) => ContactSyncModal.accept(
        context,
        requestId: 3,
        businessName: 'Emeka Fashions',
      ),
    );

    await tester.pump();
    await tester.pump();

    // The connection is open and the merchant has been charged, so the
    // outstanding work is named rather than hidden behind a tick.
    expect(find.text('Synced, but not saved'), findsOneWidget);
    expect(find.text('Synced'), findsNothing);
    expect(find.text('Try again'), findsOneWidget);
  });
}

class _StubSyncs implements SyncRepository {
  @override
  Future<SyncRequest> requestSync(int businessId) async => SyncRequest(
        id: 1,
        status: 'pending',
        initiator: 'customer',
        awaitingYou: false,
        requestedAt: DateTime.now(),
        business: const BusinessCard(
          id: 7,
          name: 'Emeka Fashions',
          category: 'Fashion',
        ),
        reward: const Money.fromKobo(2500),
      );

  @override
  Future<Connection> accept(int requestId) async => Connection(
        id: 42,
        status: 'active',
        syncedAt: DateTime.now(),
        counterparty: const Counterparty(
          kind: 'business',
          id: 7,
          name: 'Emeka Fashions',
          phone: '+2348031234567',
          category: 'Fashion',
        ),
      );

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
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName} is not stubbed');
}
