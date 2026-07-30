import 'package:flutter_test/flutter_test.dart';
import 'package:nelo/data/api_exception.dart';
import 'package:nelo/data/repositories/business_repository.dart';
import 'package:nelo/data/repositories/session_repository.dart';
import 'package:nelo/logic/blocs/business/business_bloc.dart';
import 'package:nelo/models/insights.dart';
import 'package:nelo/models/money.dart';
import 'package:nelo/models/session.dart';

/// The merchant's profile and insights.
///
/// The figures used to be generated on the device and scaled off a hardcoded
/// baseline. These cover what replaced that: the server's numbers, shown as
/// they came, with "no data" kept distinct from "zero".
void main() {
  late _StubBusiness business;
  late _StubSessions sessions;

  setUp(() {
    business = _StubBusiness();
    sessions = _StubSessions();
  });

  BusinessBloc build() =>
      BusinessBloc(business: business, sessions: sessions);

  Future<BusinessState> settled(BusinessBloc bloc) => bloc.stream
      .firstWhere((state) => !state.isLoading && !state.isSubmitting);

  test('shows the figures the server counted', () async {
    business.insights_ = _insights(reach: 4820, syncs: 143);

    final bloc = build();
    final done = settled(bloc);

    bloc.add(const BusinessProfileRequested());

    final state = await done;

    expect(state.reach, 4820);
    expect(state.syncedCustomers, 143);
    expect(state.businessName, 'Emeka Fashions');

    await bloc.close();
  });

  test('refetches when the window changes rather than rescaling', () async {
    business.insights_ = _insights(reach: 100, syncs: 10);

    final bloc = build();
    final first = settled(bloc);
    bloc.add(const BusinessProfileRequested());
    await first;

    business.insights_ = _insights(reach: 30, syncs: 3);

    final second = settled(bloc);
    bloc.add(const InsightsPeriodChanged(InsightsPeriod.week));

    final state = await second;

    // Seven days is not thirty days divided by four. Asking the server is the
    // only way the number means anything.
    expect(business.askedFor, 7);
    expect(state.reach, 30);
    expect(state.period, InsightsPeriod.week);

    await bloc.close();
  });

  test('treats an empty window as empty, not as a page of zeroes', () async {
    business.insights_ = _insights(reach: 0, syncs: 0);

    final bloc = build();
    final done = settled(bloc);

    bloc.add(const BusinessProfileRequested());

    final state = await done;

    expect(state.hasInsights, isFalse);
    // An arrow implies a trend; there is nothing here to have a trend.
    expect(state.acceptanceRate, isNull);

    await bloc.close();
  });

  test('never lets the app claim verification', () async {
    final bloc = build();
    final first = settled(bloc);
    bloc.add(const BusinessProfileRequested());
    await first;

    final done = settled(bloc);
    bloc.add(const BusinessProfileSubmitted(name: 'Emeka Fashions Ltd'));

    await done;

    // The event has no verification field at all, so there is nothing for the
    // server to have to reject. Verification raises visibility in Discover
    // and is an administrator's to grant.
    expect(business.lastProfileWrite, isNotNull);
    expect(business.lastProfileWrite!.containsKey('verification_tier'), isFalse);

    await bloc.close();
  });

  test('surfaces a rejected edit rather than pretending it saved', () async {
    business.failure = const ValidationException(
      message: 'That name is already taken.',
      errors: {'name': ['That name is already taken.']},
    );

    final bloc = build();
    final done = settled(bloc);

    bloc.add(const BusinessProfileSubmitted(name: 'Taken'));

    expect((await done).message, 'That name is already taken.');

    await bloc.close();
  });
}

BusinessInsights _insights({required int reach, required int syncs}) =>
    BusinessInsights(
      periodDays: 30,
      reach: reach,
      syncs: syncs,
      spent: Money.fromKobo(syncs * 3600),
      stories: const [],
      byLocation: const [],
      byInterest: const [],
      byHour: const [],
      byGender: const [],
    );

class _StubBusiness implements BusinessRepository {
  BusinessInsights insights_ = BusinessInsights.empty;
  ApiException? failure;

  int? askedFor;
  Map<String, Object?>? lastProfileWrite;

  @override
  Future<BusinessInsights> insights({int periodDays = 30}) async {
    _maybeThrow();

    askedFor = periodDays;

    return insights_;
  }

  @override
  Future<Session> updateProfile({
    String? name,
    String? category,
    String? tagline,
    String? description,
    String? email,
    String? phone,
    String? address,
    String? state,
    String? lga,
    Map<String, String>? workingHours,
    bool? allowBusinessSync,
  }) async {
    _maybeThrow();

    lastProfileWrite = {
      if (name != null) 'name': name,
      if (category != null) 'category': category,
      if (tagline != null) 'tagline': tagline,
    };

    return _session();
  }

  @override
  Future<Session> setAudience(List<String> slugs) async {
    _maybeThrow();

    return _session();
  }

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
  @override
  Session? get current => _session();

  @override
  void remember(Session session) {}

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName} is not stubbed');
}

Session _session() => const Session(
      user: SessionUser(id: 1, phone: '+2348031234567', name: 'Emeka'),
      profile: SessionProfile.business,
      nextStep: OnboardingStep.done,
      business: SessionBusiness(
        id: 1,
        name: 'Emeka Fashions',
        category: 'Fashion & Apparel',
        state: 'Lagos',
        lga: 'Ikeja',
      ),
      token: 'issued-token',
    );
