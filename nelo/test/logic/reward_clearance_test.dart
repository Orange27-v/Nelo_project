import 'package:flutter_test/flutter_test.dart';
import 'package:nelo/config/constants.dart';
import 'package:nelo/logic/blocs/wallet/wallet_bloc.dart';
import 'package:nelo/logic/blocs/wallet/wallet_event.dart';
import 'package:nelo/logic/blocs/wallet/wallet_state.dart';
import 'package:nelo/models/pending_reward.dart';

/// The reward is for a connection that holds, not for handing over a contact.
/// These cover the conditions that make that true: nothing credits on sync,
/// a break inside the window costs the reward, and a cleared reward is final.
void main() {
  late WalletBloc bloc;

  /// Fixed so "inside" and "outside" the window are unambiguous.
  final syncedAt = DateTime(2026, 1, 1, 9);
  final insideWindow = syncedAt.add(const Duration(days: 2));
  final afterWindow =
      syncedAt.add(const Duration(days: kEarningsClearanceDays, hours: 1));

  setUp(() => bloc = WalletBloc());
  tearDown(() => bloc.close());

  Future<void> settle() => Future<void>.delayed(Duration.zero);

  Future<void> sync({String id = 'biz-1', String name = 'Tech Hub'}) async {
    bloc.add(SyncConfirmed(
      businessId: id,
      businessName: name,
      syncedAt: syncedAt,
    ));
    await settle();
  }

  Future<void> breakConnection(ConnectionBreak reason,
      {String id = 'biz-1'}) async {
    bloc.add(ConnectionBroken(businessId: id, reason: reason));
    await settle();
  }

  Future<void> sweep(DateTime now) async {
    bloc.add(ClearanceChecked(now: now));
    await settle();
  }

  test('a confirmed sync credits nothing — it only opens the window', () async {
    await sync();

    expect(bloc.state.availableBalance, 0,
        reason: 'the reward is not earned yet');
    expect(bloc.state.pendingBalance, kSyncRewardAmount);
    expect(bloc.state.pendingRewards.single.businessName, 'Tech Hub');
  });

  test('a connection that holds the full window clears', () async {
    await sync();
    await sweep(afterWindow);

    expect(bloc.state.availableBalance, kSyncRewardAmount);
    expect(bloc.state.pendingBalance, 0);
    expect(bloc.state.rewards.single.status, RewardStatus.cleared);
    expect(bloc.state.transactions.first['isCredit'], isTrue);
  });

  test('the window is a condition, not a delay: unsyncing forfeits', () async {
    await sync();
    await breakConnection(ConnectionBreak.customerUnsynced);
    await sweep(afterWindow);

    expect(bloc.state.availableBalance, 0, reason: 'nothing was earned');
    expect(bloc.state.pendingBalance, 0);
    expect(bloc.state.rewards.single.status, RewardStatus.forfeited);
    expect(bloc.state.rewards.single.forfeitReason,
        ConnectionBreak.customerUnsynced);
  });

  test('blocking inside the window forfeits too', () async {
    await sync();
    await breakConnection(ConnectionBreak.customerBlocked);
    await sweep(afterWindow);

    expect(bloc.state.availableBalance, 0);
  });

  test('an unverifiable contact forfeits', () async {
    await sync();
    await breakConnection(ConnectionBreak.verificationFailed);
    await sweep(afterWindow);

    expect(bloc.state.availableBalance, 0);
  });

  test('a business dropping the customer still pays out', () async {
    await sync();
    await breakConnection(ConnectionBreak.businessRemoved);
    await sweep(afterWindow);

    expect(bloc.state.availableBalance, kSyncRewardAmount,
        reason: 'a business must not be able to drop the connection to '
            'avoid paying for it');
  });

  test('a cleared reward is never clawed back', () async {
    await sync();
    await sweep(afterWindow);
    await breakConnection(ConnectionBreak.customerUnsynced);

    expect(bloc.state.availableBalance, kSyncRewardAmount);
    expect(bloc.state.rewards.single.status, RewardStatus.cleared);
  });

  test('sweeping inside the window changes nothing', () async {
    await sync();
    await sweep(insideWindow);

    expect(bloc.state.availableBalance, 0);
    expect(bloc.state.pendingBalance, kSyncRewardAmount);
  });

  test('re-syncing the same business cannot open a second reward', () async {
    await sync();
    await breakConnection(ConnectionBreak.customerUnsynced);
    await sync();

    expect(bloc.state.rewards, hasLength(1),
        reason: 'sync/unsync/re-sync must not farm the same business');
    expect(bloc.state.pendingBalance, 0);
  });

  test('rewards on other businesses are untouched by one break', () async {
    await sync();
    await sync(id: 'biz-2', name: 'Pet Haven');
    await breakConnection(ConnectionBreak.customerUnsynced);
    await sweep(afterWindow);

    expect(bloc.state.availableBalance, kSyncRewardAmount);
    expect(
      bloc.state.rewards
          .firstWhere((reward) => reward.businessId == 'biz-2')
          .status,
      RewardStatus.cleared,
    );
  });

  test('pending rewards stay out of the withdrawable balance', () async {
    await sync();

    bloc.add(WithdrawalRequested(
        amount: bloc.state.totalBalance, reference: 'TEST'));
    await settle();

    expect(bloc.state.status, WalletStatus.failure);
    expect(bloc.state.availableBalance, 0);
  });
}
