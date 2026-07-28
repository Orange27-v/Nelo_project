import 'package:flutter_test/flutter_test.dart';
import 'package:nelo/data/api_exception.dart';
import 'package:nelo/data/repositories/onboarding_repository.dart';
import 'package:nelo/data/repositories/session_repository.dart';
import 'package:nelo/logic/blocs/auth/business/business_auth_bloc.dart';
import 'package:nelo/logic/blocs/auth/business/business_auth_event.dart';
import 'package:nelo/logic/blocs/auth/business/business_auth_state.dart';
import 'package:nelo/models/interest_option.dart';
import 'package:nelo/models/session.dart';

/// The merchant funnel differs from the customer one in a way worth pinning
/// down: the business profile does not exist until the terms are accepted, and
/// the terms in question are the ₦36 per-sync terms. Nothing that can be
/// charged should exist before somebody agrees to be charged.
void main() {
  late _StubSessions sessions;
  late _StubOnboarding onboarding;

  setUp(() {
    sessions = _StubSessions();
    onboarding = _StubOnboarding();
  });

  BusinessAuthBloc build() =>
      BusinessAuthBloc(sessions: sessions, onboarding: onboarding);

  Future<void> settle() =>
      Future<void>.delayed(const Duration(milliseconds: 10));

  Future<BusinessAuthState> next(
    BusinessAuthBloc bloc,
    BusinessAuthEvent event,
  ) async {
    await settle();

    final before = bloc.state;
    final settled =
        bloc.stream.firstWhere((s) => !s.isSubmitting && s != before);

    bloc.add(event);

    return settled;
  }

  group('signing in', () {
    test('sends an existing merchant straight to the dashboard', () async {
      sessions.session = _session(withBusiness: true);

      final bloc = build()..add(const BusinessLoginRequested());
      await next(bloc, const BusinessPhoneSubmitted('08031234567'));

      final state = await next(bloc, const BusinessOtpVerified('123456'));

      expect(state.stage, BusinessAuthStage.authenticated);

      await bloc.close();
    });

    test('drops an account with no business into registration', () async {
      // Somebody who signed up as a customer and is now registering a shop.
      sessions.session = _session(withBusiness: false);

      final bloc = build()..add(const BusinessLoginRequested());
      await next(bloc, const BusinessPhoneSubmitted('08031234567'));

      final state = await next(bloc, const BusinessOtpVerified('123456'));

      expect(state.stage, BusinessAuthStage.businessProfile);

      await bloc.close();
    });
  });

  group('registering', () {
    Future<BusinessAuthBloc> atTerms() async {
      sessions.session = _session(withBusiness: false);

      final bloc = build()..add(const BusinessRegistrationRequested());
      await next(bloc, const BusinessPhoneSubmitted('08031234567'));
      await next(bloc, const BusinessOtpVerified('123456'));
      await next(
        bloc,
        const BusinessProfileSubmitted(
          businessName: 'Emeka Fashions',
          businessEmail: 'shop@example.com',
          category: 'Fashion & Apparel',
          description: 'Tailoring since 2011',
        ),
      );
      await next(
        bloc,
        const BusinessStateSubmitted(stateId: '25', stateName: 'Lagos'),
      );
      await next(bloc, const BusinessLgaSubmitted(lgaId: '1', lga: 'Ikeja'));
      await next(bloc, const BusinessAudienceSubmitted(['fashion']));

      return bloc;
    }

    test('creates nothing until the merchant terms are accepted', () async {
      final bloc = await atTerms();

      // Four screens of details collected, and still no business — because
      // nothing chargeable should exist before the charging terms are agreed.
      expect(sessions.created, isNull);
      expect(bloc.state.stage, BusinessAuthStage.terms);

      await bloc.close();
    });

    test('creates the business with everything collected', () async {
      final bloc = await atTerms();

      final state = await next(bloc, const BusinessTermsAccepted());

      expect(sessions.created, isNotNull);
      expect(sessions.created!['name'], 'Emeka Fashions');
      expect(sessions.created!['category'], 'Fashion & Apparel');
      expect(sessions.created!['state'], 'Lagos');
      expect(sessions.created!['lga'], 'Ikeja');
      // Slugs, because that is what the API takes.
      expect(sessions.created!['audience'], ['fashion']);

      expect(state.stage, BusinessAuthStage.contactPermission);

      await bloc.close();
    });

    test('keeps the merchant on the terms screen when the create fails',
        () async {
      final bloc = await atTerms();
      sessions.createFailure = const ValidationException(
        message: 'Please enter a business name.',
        errors: {'name': ['Please enter a business name.']},
      );

      final state = await next(bloc, const BusinessTermsAccepted());

      expect(state.hasError, isTrue);
      expect(state.stage, BusinessAuthStage.terms);

      await bloc.close();
    });

    test('carries on when the business already exists', () async {
      final bloc = await atTerms();
      sessions.createFailure = const ConflictException(
        code: 'business_profile_exists',
        message: 'This account already has a business profile.',
      );

      final state = await next(bloc, const BusinessTermsAccepted());

      // A retried create, or a funnel resumed after the first one landed.
      // Stranding them on the terms screen would be the wrong answer.
      expect(state.stage, BusinessAuthStage.contactPermission);

      await bloc.close();
    });
  });

  group('permissions', () {
    test('are written to the account, not the business profile', () async {
      // The merchant holds a BUSINESS token by this point, and permissions
      // live on the shared route precisely so that still works.
      final bloc = build();

      await next(
        bloc,
        const BusinessContactPermissionAnswered(true),
      );

      expect(onboarding.contactsWritten, isTrue);

      await bloc.close();
    });

    test('a failed write does not strand the merchant', () async {
      onboarding.failure = const NetworkException();

      final bloc = build();
      final state = await next(
        bloc,
        const BusinessContactPermissionAnswered(true),
      );

      // The server asks again next session; being unable to move on because
      // the network blinked would be worse than a missing flag.
      expect(state.stage, BusinessAuthStage.notificationPermission);

      await bloc.close();
    });
  });
}

Session _session({required bool withBusiness}) => Session(
      user: const SessionUser(id: 1, phone: '+2348031234567', name: 'Emeka'),
      profile:
          withBusiness ? SessionProfile.business : SessionProfile.customer,
      nextStep: OnboardingStep.done,
      business: withBusiness
          ? const SessionBusiness(
              id: 1,
              name: 'Emeka Fashions',
              category: 'Fashion & Apparel',
            )
          : null,
      token: 'issued-token',
    );

class _StubSessions implements SessionRepository {
  Session? session;
  Map<String, Object?>? created;
  ApiException? createFailure;

  @override
  Session? get current => session;

  @override
  Future<OtpChallenge> requestOtp({
    required String phone,
    required bool isSignup,
  }) async =>
      OtpChallenge(
        sentTo: '+234 80•• ••• 4567',
        expiresAt: DateTime.now().add(const Duration(minutes: 10)),
        resendIn: const Duration(seconds: 60),
      );

  @override
  Future<Session> verifyOtp({
    required String phone,
    required String code,
    SessionProfile profile = SessionProfile.customer,
    String? deviceName,
  }) async =>
      session ??= _session(withBusiness: false);

  @override
  Future<Session> createBusinessProfile(Map<String, Object?> profile) async {
    final failure = createFailure;
    if (failure != null) throw failure;

    created = profile;

    return session = _session(withBusiness: true);
  }

  @override
  void remember(Session updated) => session = updated;

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName} is not stubbed');
}

class _StubOnboarding implements OnboardingRepository {
  bool? contactsWritten;
  ApiException? failure;

  @override
  Future<List<InterestOption>> interests({bool refresh = false}) async =>
      const [InterestOption(slug: 'fashion', name: 'Fashion')];

  @override
  Future<Session> setPermissions({bool? contacts, bool? notifications}) async {
    final error = failure;
    if (error != null) throw error;

    if (contacts != null) contactsWritten = contacts;

    return _session(withBusiness: true);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName} is not stubbed');
}
