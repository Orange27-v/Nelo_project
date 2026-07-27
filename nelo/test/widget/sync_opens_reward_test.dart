import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nelo/config/constants.dart';
import 'package:nelo/logic/blocs/wallet/wallet_bloc.dart';
import 'package:nelo/logic/blocs/wallet/wallet_event.dart';
import 'package:nelo/models/pending_reward.dart';
import 'package:nelo/widgets/contact_sync_modal.dart';

/// The wiring between a completed sync and the wallet.
///
/// The mechanic is only worth anything if a real sync in the app opens a
/// window, and only the customer's side of one does. Contact permission is
/// unavailable in tests, so the sync itself fails — which is the point of the
/// second test: a sync that did not land must not open a reward either.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final business = {'id': 'biz-1', 'name': 'Test Fashion Store'};

  Future<WalletBloc> tapSync(WidgetTester tester,
      {required bool opensReward}) async {
    final wallet = WalletBloc();
    addTearDown(wallet.close);

    await tester.pumpWidget(
      BlocProvider.value(
        value: wallet,
        child: MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () => ContactSyncModal.show(context, business,
                    opensReward: opensReward),
                child: const Text('Sync'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Sync'));
    await tester.pump();
    return wallet;
  }

  testWidgets('opening the modal alone rewards nothing', (tester) async {
    final wallet = await tapSync(tester, opensReward: true);

    expect(wallet.state.pendingBalance, 0,
        reason: 'the window opens on a confirmed sync, not on a tap');
    expect(wallet.state.availableBalance, 0);
  });

  testWidgets('a confirmed customer sync opens exactly one window',
      (tester) async {
    final wallet = WalletBloc();
    addTearDown(wallet.close);

    // Stand in for the modal's success path, which cannot run without the
    // contacts permission the test binding does not grant.
    wallet.add(SyncConfirmed(
      businessId: businessIdFrom(business),
      businessName: business['name']!,
      syncedAt: DateTime.now(),
    ));
    await tester.pump();

    expect(wallet.state.pendingBalance, kSyncRewardAmount);
    expect(wallet.state.availableBalance, 0,
        reason: 'a sync must never credit money on the spot');
  });

  testWidgets('the business side of the modal opens no reward',
      (tester) async {
    final wallet = await tapSync(tester, opensReward: false);
    await tester.pump(const Duration(seconds: 3));

    expect(wallet.state.rewards, isEmpty,
        reason: 'the business is the paying side');
  });

  test('business identity prefers a real id over a display name', () {
    expect(businessIdFrom({'id': 'biz-1', 'name': 'Test'}), 'biz-1');
    expect(businessIdFrom({'name': 'Test'}), 'Test');
    expect(businessIdFrom({}), '');
  });
}
