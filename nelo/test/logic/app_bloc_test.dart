import 'package:flutter_test/flutter_test.dart';
import 'package:nelo/data/api_exception.dart';
import 'package:nelo/data/repositories/session_repository.dart';
import 'package:nelo/data/token_store.dart';
import 'package:nelo/logic/blocs/app/app_bloc.dart';
import 'package:nelo/logic/blocs/app/app_event.dart';
import 'package:nelo/logic/blocs/app/app_state.dart';
import 'package:nelo/models/session.dart';

import '../support/fake_storage.dart';

/// Where the app opens is decided by the server, not by the client's memory.
///
/// These cover the four launches that matter: never signed in, signed in and
/// finished, signed in and halfway through the funnel, and signed in with no
/// network — which must NOT dump somebody back to the carousel.
void main() {
  late FakeStorage storage;
  late TokenStore tokens;
  late _StubSessionRepository sessions;

  setUp(() {
    storage = FakeStorage();
    tokens = TokenStore(storage: storage);
    sessions = _StubSessionRepository(tokens: tokens);
  });

  AppBloc build() => AppBloc(sessions: sessions);

  Future<AppState> launch(AppBloc bloc) async {
    bloc.add(const AppStarted());

    return bloc.stream.firstWhere((s) => s.stage != AppStage.splash);
  }

  group('a launch with no token', () {
    test('shows the onboarding carousel', () async {
      final bloc = build();

      expect((await launch(bloc)).stage, AppStage.onboarding);

      // Nothing was asked of the server — there is nothing to ask about.
      expect(sessions.restoreCalls, 0);

      await bloc.close();
    });
  });

  group('a launch with a token', () {
    test('opens a finished customer straight on the dashboard', () async {
      await tokens.save('t', profile: 'customer');
      sessions.session = _session(nextStep: OnboardingStep.done);

      final bloc = build();

      // The whole point: a signed-in customer never sees the intro again.
      expect((await launch(bloc)).stage, AppStage.customerDashboard);

      await bloc.close();
    });

    test('opens a finished merchant on the business dashboard', () async {
      await tokens.save('t', profile: 'business');
      sessions.session = _session(
        nextStep: OnboardingStep.done,
        profile: SessionProfile.business,
      );

      final bloc = build();

      expect((await launch(bloc)).stage, AppStage.businessDashboard);

      await bloc.close();
    });

    test('resumes an unfinished funnel rather than starting it again', () async {
      await tokens.save('t', profile: 'customer');
      sessions.session = _session(nextStep: OnboardingStep.interests);

      final bloc = build();
      final state = await launch(bloc);

      // Back into the funnel, carrying the step the SERVER says is missing —
      // so an abandoned signup resumes here even on a different device.
      expect(state.stage, AppStage.customerAuth);
      expect(state.session?.nextStep, OnboardingStep.interests);

      await bloc.close();
    });
  });

  group('a token the server will not accept', () {
    test('drops to onboarding, because there is nothing to resume', () async {
      await tokens.save('stale', profile: 'customer');
      sessions.failure = const SessionExpiredException();

      final bloc = build();
      final state = await launch(bloc);

      expect(state.stage, AppStage.onboarding);
      expect(state.session, isNull);

      await bloc.close();
    });
  });

  group('a token that could not be checked', () {
    test('keeps the session and offers a retry', () async {
      await tokens.save('t', profile: 'customer');
      sessions.failure = const NetworkException();

      final bloc = build();
      final state = await launch(bloc);

      // NOT onboarding. Making somebody verify their phone again because a
      // train went into a tunnel would cost them an OTP and cost us the send.
      expect(state.stage, AppStage.bootstrapError);
      expect(state.bootstrapMessage, contains('connection'));

      // And the token survives, because it is probably still perfectly good.
      expect(await tokens.read(), 't');

      await bloc.close();
    });

    test('retrying gets in once the network is back', () async {
      await tokens.save('t', profile: 'customer');
      sessions.failure = const NetworkException();

      final bloc = build();
      await launch(bloc);

      sessions
        ..failure = null
        ..session = _session(nextStep: OnboardingStep.done);

      bloc.add(const BootstrapRetried());

      final state = await bloc.stream.firstWhere(
        (s) => s.stage == AppStage.customerDashboard,
      );

      expect(state.stage, AppStage.customerDashboard);

      await bloc.close();
    });
  });

  group('mid-session', () {
    test('a rejected token returns to role selection', () async {
      await tokens.save('t', profile: 'customer');
      sessions.session = _session(nextStep: OnboardingStep.done);

      final bloc = build();
      await launch(bloc);

      bloc.add(const SessionExpired());

      final state = await bloc.stream.firstWhere(
        (s) => s.stage == AppStage.roleSelection,
      );

      expect(state.session, isNull);
      expect(await tokens.read(), isNull);

      await bloc.close();
    });

    test('a funnel step that completes onboarding lands on the dashboard',
        () async {
      await tokens.save('t', profile: 'customer');
      sessions.session = _session(nextStep: OnboardingStep.contactPermission);

      final bloc = build();
      expect((await launch(bloc)).stage, AppStage.customerAuth);

      // The last step wrote, and the server now says there is nothing left.
      bloc.add(SessionRefreshed(_session(nextStep: OnboardingStep.done)));

      final state = await bloc.stream.firstWhere(
        (s) => s.stage == AppStage.customerDashboard,
      );

      expect(state.session?.isOnboarded, isTrue);

      await bloc.close();
    });

    test('signing out clears the token even when the call fails', () async {
      await tokens.save('t', profile: 'customer');
      sessions
        ..session = _session(nextStep: OnboardingStep.done)
        ..signOutThrows = true;

      final bloc = build();
      await launch(bloc);

      bloc.add(const SignedOut());

      await bloc.stream.firstWhere((s) => s.stage == AppStage.roleSelection);

      // A device somebody asked to sign out of must not keep a usable token
      // because the network happened to be down.
      expect(await tokens.read(), isNull);

      await bloc.close();
    });
  });

  group('an unknown next_step', () {
    test('resumes at the earliest step rather than claiming completion', () {
      // A server that adds a step this build has never heard of must not be
      // able to wave somebody through onto a dashboard they are not ready for.
      expect(OnboardingStep.fromJson('something_new'), OnboardingStep.location);
      expect(OnboardingStep.fromJson(null), OnboardingStep.location);
    });
  });
}

Session _session({
  required OnboardingStep nextStep,
  SessionProfile profile = SessionProfile.customer,
}) =>
    Session(
      user: const SessionUser(id: 1, phone: '+2348031234567', name: 'Miracle'),
      profile: profile,
      nextStep: nextStep,
      business: profile == SessionProfile.business
          ? const SessionBusiness(id: 1, name: 'Emeka Fashions', category: 'Fashion')
          : null,
    );

/// Stands in for the network without pretending to be a real repository.
class _StubSessionRepository implements SessionRepository {
  _StubSessionRepository({required TokenStore tokens}) : _tokens = tokens;

  final TokenStore _tokens;

  Session? session;
  ApiException? failure;
  bool signOutThrows = false;
  int restoreCalls = 0;

  @override
  Session? get current => session;

  @override
  Future<bool> hasToken() => _tokens.hasToken();

  @override
  Future<Session> restore() async {
    restoreCalls++;

    final error = failure;

    if (error != null) {
      if (error is SessionExpiredException) await _tokens.clear();

      throw error;
    }

    return session!;
  }

  @override
  Future<bool> signOut() async {
    session = null;
    await _tokens.clear();

    // Mirrors the real repository: the server may not have been told, and
    // that must not stop the device signing out.
    return !signOutThrows;
  }

  @override
  Future<void> forget() async {
    session = null;
    await _tokens.clear();
  }

  @override
  void remember(Session updated) => session = updated;

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName} is not stubbed');
}
