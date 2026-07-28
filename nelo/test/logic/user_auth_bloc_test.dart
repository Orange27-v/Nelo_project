import 'package:flutter_test/flutter_test.dart';
import 'package:nelo/data/api_exception.dart';
import 'package:nelo/data/repositories/onboarding_repository.dart';
import 'package:nelo/data/repositories/session_repository.dart';
import 'package:nelo/logic/blocs/auth/user/user_auth_bloc.dart';
import 'package:nelo/logic/blocs/auth/user/user_auth_event.dart';
import 'package:nelo/logic/blocs/auth/user/user_auth_state.dart';
import 'package:nelo/models/interest_option.dart';
import 'package:nelo/models/session.dart';

/// The funnel is driven by the server, not by the client's memory of how far
/// somebody got. These check that the bloc renders whatever `next_step` says
/// and surfaces the server's refusals rather than inventing its own.
void main() {
  late _StubSessions sessions;
  late _StubOnboarding onboarding;

  setUp(() {
    sessions = _StubSessions();
    onboarding = _StubOnboarding();
  });

  UserAuthBloc build() =>
      UserAuthBloc(sessions: sessions, onboarding: onboarding);

  /// Lets already-queued events drain, so the next assertion is about the
  /// event it names rather than one still in flight behind it.
  Future<void> settle() =>
      Future<void>.delayed(const Duration(milliseconds: 10));

  /// Dispatches [event] and returns the state it settles on.
  ///
  /// Skips the state the bloc was already in. Matching on "not submitting"
  /// alone would catch the state from *before* the event — the setup event's
  /// own emission — and leave every assertion one step behind.
  Future<UserAuthState> next(UserAuthBloc bloc, UserAuthEvent event) async {
    await settle();

    final before = bloc.state;
    final settled =
        bloc.stream.firstWhere((s) => !s.isSubmitting && s != before);

    bloc.add(event);

    return settled;
  }

  group('asking for a code', () {
    test('moves to the OTP screen and starts the server\'s countdown',
        () async {
      final bloc = build()..add(const UserSignupRequested());

      final state = await next(bloc, const UserPhoneSubmitted('08031234567'));

      expect(state.stage, UserAuthStage.signupOtp);
      // Masked by the server, not built locally from the digits typed.
      expect(state.maskedPhone, '+234 80•• ••• 4567');
      // And the cooldown is the server's number, so the countdown on screen
      // cannot disagree with the rule it is describing.
      expect(state.resendCountdown(), greaterThan(50));

      await bloc.close();
    });

    test('surfaces "already registered" so the screen can offer sign-in',
        () async {
      sessions.otpFailure = const ConflictException(
        code: 'phone_already_registered',
        message: 'That number already has a Nelo account. Sign in instead.',
      );

      final bloc = build()..add(const UserSignupRequested());
      final state = await next(bloc, const UserPhoneSubmitted('08031234567'));

      // Not a dead end: the code is what lets the screen route them to login
      // with the number already filled in.
      expect(state.errorCode, 'phone_already_registered');
      expect(state.hasError, isTrue);
      expect(state.stage, UserAuthStage.signupPhone);

      await bloc.close();
    });

    test('refuses to resend while the cooldown is running', () async {
      final bloc = build()..add(const UserSignupRequested());
      await next(bloc, const UserPhoneSubmitted('08031234567'));

      final sendsBefore = sessions.otpRequests;
      bloc.add(const UserOtpResendRequested());
      await Future<void>.delayed(const Duration(milliseconds: 20));

      // Every send is billed. The client does not even ask.
      expect(sessions.otpRequests, sendsBefore);

      await bloc.close();
    });
  });

  group('verifying', () {
    test('sends a returning customer straight through', () async {
      sessions.session = _session(OnboardingStep.done);

      final bloc = build()..add(const UserLoginRequested());
      await next(bloc, const UserPhoneSubmitted('08031234567'));

      final state = await next(bloc, const UserOtpVerified('123456'));

      expect(state.stage, UserAuthStage.authenticated);

      await bloc.close();
    });

    test('drops a new account into the funnel at the server\'s step', () async {
      sessions.session = _session(OnboardingStep.location);

      final bloc = build()..add(const UserSignupRequested());
      await next(bloc, const UserPhoneSubmitted('08031234567'));

      final state = await next(bloc, const UserOtpVerified('123456'));

      expect(state.stage, UserAuthStage.stateSelection);

      await bloc.close();
    });

    test('keeps the customer on the code screen when it is wrong', () async {
      sessions.verifyFailure = const ValidationException(
        code: 'invalid_code',
        message: 'That code is not right.',
      );

      final bloc = build()..add(const UserSignupRequested());
      await next(bloc, const UserPhoneSubmitted('08031234567'));

      final state = await next(bloc, const UserOtpVerified('000000'));

      expect(state.stage, UserAuthStage.signupOtp);
      expect(state.errorCode, 'invalid_code');

      await bloc.close();
    });
  });

  group('the funnel follows the server', () {
    test('a write that answers "interests" renders the interests step',
        () async {
      onboarding.session = _session(OnboardingStep.interests);

      final bloc = build();
      final state = await next(
        bloc,
        const UserLgaSubmitted(lgaId: '1', lga: 'Ikeja'),
      );

      expect(state.stage, UserAuthStage.interests);

      await bloc.close();
    });

    test('writes interests as slugs, because names are not the key', () async {
      onboarding.session = _session(OnboardingStep.profile);

      final bloc = build();
      await next(bloc, const UserInterestsSubmitted(['fashion', 'food']));

      expect(onboarding.writtenInterests, ['fashion', 'food']);

      await bloc.close();
    });

    test('a rejected write keeps the customer on the step', () async {
      onboarding.failure = const ValidationException(
        message: 'You must be at least 18 to earn on Nelo.',
        errors: {'dob': ['You must be at least 18 to earn on Nelo.']},
      );

      final bloc = build();
      final state = await next(
        bloc,
        const UserProfileSubmitted(
          fullName: 'Too Young',
          gender: '',
          dob: '2015-01-01',
          bio: '',
        ),
      );

      expect(state.hasError, isTrue);
      expect(state.fieldErrors['dob']?.first, contains('at least 18'));

      await bloc.close();
    });

    test('resumes an unfinished funnel at the step the server names', () async {
      final bloc = build();

      bloc.add(UserFunnelResumed(_session(OnboardingStep.terms)));
      final state = await bloc.stream.first;

      expect(state.stage, UserAuthStage.terms);

      await bloc.close();
    });

    test('resumes on the LGA picker when the state is already recorded',
        () async {
      // Two screens, one server step. Somebody who already chose Lagos should
      // not be made to choose it again.
      final bloc = build();

      bloc.add(UserFunnelResumed(_session(
        OnboardingStep.location,
        user: const SessionUser(
          id: 1,
          phone: '+2348031234567',
          state: 'Lagos',
        ),
      )));

      final state = await bloc.stream.first;

      expect(state.stage, UserAuthStage.lgaSelection);
      expect(state.stateName, 'Lagos');

      await bloc.close();
    });
  });
}

Session _session(OnboardingStep step, {SessionUser? user}) => Session(
      user: user ??
          const SessionUser(id: 1, phone: '+2348031234567', name: 'Miracle'),
      profile: SessionProfile.customer,
      nextStep: step,
      token: 'issued-token',
    );

class _StubSessions implements SessionRepository {
  Session? session;
  ApiException? otpFailure;
  ApiException? verifyFailure;
  int otpRequests = 0;

  @override
  Session? get current => session;

  @override
  Future<OtpChallenge> requestOtp({
    required String phone,
    required bool isSignup,
  }) async {
    otpRequests++;

    final failure = otpFailure;
    if (failure != null) throw failure;

    return OtpChallenge(
      sentTo: '+234 80•• ••• 4567',
      expiresAt: DateTime.now().add(const Duration(minutes: 10)),
      resendIn: const Duration(seconds: 60),
    );
  }

  @override
  Future<Session> verifyOtp({
    required String phone,
    required String code,
    SessionProfile profile = SessionProfile.customer,
    String? deviceName,
  }) async {
    final failure = verifyFailure;
    if (failure != null) throw failure;

    return session ??= _session(OnboardingStep.done);
  }

  @override
  void remember(Session updated) => session = updated;

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName} is not stubbed');
}

class _StubOnboarding implements OnboardingRepository {
  Session? session;
  ApiException? failure;
  List<String>? writtenInterests;

  Future<Session> _answer() async {
    final error = failure;
    if (error != null) throw error;

    return session ?? _session(OnboardingStep.done);
  }

  @override
  Future<List<InterestOption>> interests({bool refresh = false}) async =>
      const [InterestOption(slug: 'fashion', name: 'Fashion')];

  @override
  Future<Session> setLocation({
    required String state,
    required String lga,
  }) =>
      _answer();

  @override
  Future<Session> setInterests(List<String> slugs) {
    writtenInterests = slugs;

    return _answer();
  }

  @override
  Future<Session> setProfile({
    required String name,
    String? gender,
    DateTime? dateOfBirth,
    String? bio,
  }) =>
      _answer();

  @override
  Future<Session> acceptTerms({String documentId = 'terms.user'}) => _answer();

  @override
  Future<Session> setPermissions({bool? contacts, bool? notifications}) =>
      _answer();

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName} is not stubbed');
}
