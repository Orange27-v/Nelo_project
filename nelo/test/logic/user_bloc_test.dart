import 'package:flutter_test/flutter_test.dart';
import 'package:nelo/data/api_exception.dart';
import 'package:nelo/data/repositories/onboarding_repository.dart';
import 'package:nelo/data/repositories/session_repository.dart';
import 'package:nelo/logic/blocs/user/user_bloc.dart';
import 'package:nelo/models/customer_profile.dart';
import 'package:nelo/models/interest_option.dart';
import 'package:nelo/models/money.dart';
import 'package:nelo/models/session.dart';

/// The customer's own account.
///
/// The interesting behaviour here is what happens when a write fails. These
/// are consent controls, so a switch left showing the new position after a
/// failed write would tell somebody they had withdrawn consent when the server
/// still has them reachable.
void main() {
  late _StubOnboarding onboarding;
  late _StubSessions sessions;

  setUp(() {
    onboarding = _StubOnboarding();
    sessions = _StubSessions();
  });

  UserBloc build() => UserBloc(onboarding: onboarding, sessions: sessions);

  Future<UserState> settled(UserBloc bloc) => bloc.stream
      .firstWhere((state) => !state.isLoading && !state.isSubmitting);

  test('fills the stats strip from the server, not from the device', () async {
    onboarding.profile_ = CustomerProfile(
      totalSyncs: 12,
      activeSyncs: 9,
      totalEarned: Money.fromNaira(300),
      pendingSyncs: 3,
      pending: Money.fromNaira(75),
      disclosures: 9,
    );

    final bloc = build();
    final done = settled(bloc);

    bloc.add(const UserProfileRequested());

    final state = await done;

    expect(state.totalSyncs, 12);
    expect(state.totalEarned, Money.fromNaira(300));
    expect(state.pendingSyncs, 3);

    await bloc.close();
  });

  test('flags stale consent so the app can re-prompt', () async {
    onboarding.profile_ = CustomerProfile(
      totalSyncs: 0,
      activeSyncs: 0,
      totalEarned: Money.zero,
      pendingSyncs: 0,
      pending: Money.zero,
      disclosures: 0,
      consent: ConsentRecord(
        documentId: 'terms',
        version: 'v0-ancient',
        acceptedAt: DateTime(2026),
        isCurrent: false,
      ),
    );

    final bloc = build();
    final done = settled(bloc);

    bloc.add(const UserProfileRequested());

    // The server decides whether the terms have moved, so new terms take
    // effect without waiting for an app release.
    expect((await done).needsReconsent, isTrue);

    await bloc.close();
  });

  group('the reach switches', () {
    Future<UserBloc> loaded() async {
      final bloc = build();
      final done = settled(bloc);

      bloc.add(const UserProfileRequested());
      await done;

      return bloc;
    }

    test('write through to the server', () async {
      final bloc = await loaded();
      final done = settled(bloc);

      bloc.add(const SyncingToggled(false));

      final state = await done;

      expect(onboarding.allowSyncingWritten, isFalse);
      expect(state.allowSyncing, isFalse);

      await bloc.close();
    });

    test('roll back when the write does not land', () async {
      final bloc = await loaded();

      expect(bloc.state.allowSyncing, isTrue);

      onboarding.failure = const NetworkException();

      final done = settled(bloc);
      bloc.add(const SyncingToggled(false));

      final state = await done;

      // Leaving the switch off would tell somebody they had withdrawn consent
      // while every business could still reach them.
      expect(state.allowSyncing, isTrue);
      expect(state.message, contains('not been saved'));

      await bloc.close();
    });

    test('change one without disturbing the other', () async {
      final bloc = await loaded();
      final done = settled(bloc);

      bloc.add(const EarningsPauseToggled(true));

      final state = await done;

      expect(state.pauseEarnings, isTrue);
      expect(state.allowSyncing, isTrue);
      expect(onboarding.allowSyncingWritten, isNull);

      await bloc.close();
    });
  });

  group('deleting the account', () {
    test('clears the session and tells the app to leave', () async {
      final bloc = build();
      final done = settled(bloc);

      bloc.add(const AccountDeletionRequested());

      final state = await done;

      expect(state.isDeleted, isTrue);
      expect(sessions.forgotten, isTrue);

      await bloc.close();
    });

    test('surfaces a refusal instead of pretending it worked', () async {
      onboarding.failure = const ConflictException(
        code: 'balance_remaining',
        message: 'raw server text',
      );

      final bloc = build();
      final done = settled(bloc);

      bloc.add(const AccountDeletionRequested());

      final state = await done;

      // Somebody who deletes with a balance has lost real money. Being
      // stopped is the right outcome, and they need to know what to do.
      expect(state.isDeleted, isFalse);
      expect(state.message, contains('Withdraw your balance first'));
      expect(sessions.forgotten, isFalse);

      await bloc.close();
    });
  });
}

class _StubOnboarding implements OnboardingRepository {
  CustomerProfile profile_ = CustomerProfile.empty;
  ApiException? failure;

  bool? allowSyncingWritten;
  bool? pauseEarningsWritten;

  @override
  Future<CustomerProfile> profile() async => profile_;

  @override
  Future<Session> setSettings({
    bool? allowSyncing,
    bool? pauseEarnings,
  }) async {
    _maybeThrow();

    if (allowSyncing != null) allowSyncingWritten = allowSyncing;
    if (pauseEarnings != null) pauseEarningsWritten = pauseEarnings;

    return _session(
      allowSyncing: allowSyncing ?? true,
      pauseEarnings: pauseEarnings ?? false,
    );
  }

  @override
  Future<void> deleteAccount() async => _maybeThrow();

  @override
  Future<List<InterestOption>> interests({bool refresh = false}) async =>
      const [InterestOption(slug: 'fashion', name: 'Fashion')];

  void _maybeThrow() {
    final error = failure;

    if (error != null) {
      failure = null;
      throw error;
    }
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName} is not stubbed');
}

class _StubSessions implements SessionRepository {
  bool forgotten = false;
  Session? remembered;

  @override
  Session? get current => _session(allowSyncing: true, pauseEarnings: false);

  @override
  void remember(Session session) => remembered = session;

  @override
  Future<void> forget() async => forgotten = true;

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName} is not stubbed');
}

Session _session({
  required bool allowSyncing,
  required bool pauseEarnings,
}) =>
    Session(
      user: SessionUser(
        id: 1,
        phone: '+2348031234567',
        name: 'Chinedu',
        state: 'Enugu',
        lga: 'Enugu North',
        interests: const ['Fashion'],
        allowSyncing: allowSyncing,
        pauseEarnings: pauseEarnings,
      ),
      profile: SessionProfile.customer,
      nextStep: OnboardingStep.done,
      token: 'issued-token',
    );
