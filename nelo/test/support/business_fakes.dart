import 'package:nelo/data/repositories/business_repository.dart';
import 'package:nelo/data/repositories/session_repository.dart';
import 'package:nelo/models/insights.dart';
import 'package:nelo/models/money.dart';
import 'package:nelo/models/session.dart';

/// A merchant repository the widget tests can hand to a real bloc.
///
/// Implements the repository rather than faking the bloc, so what is under
/// test is the same code that runs in production — only the network is swapped.
class FakeBusinessRepository implements BusinessRepository {
  /// Keyed by window, so a period change genuinely returns different figures
  /// — the screen must be reading state rather than a const list.
  Map<int, BusinessInsights> byPeriod = const {};

  BusinessInsights? insights_;

  int? askedFor;

  @override
  Future<BusinessInsights> insights({int periodDays = 30}) async {
    askedFor = periodDays;

    return byPeriod[periodDays] ?? insights_ ?? BusinessInsights.empty;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName} is not stubbed');
}

class FakeBusinessSessions implements SessionRepository {
  @override
  Session? get current => const Session(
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

  @override
  void remember(Session session) {}

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName} is not stubbed');
}

/// Insights with enough in them for every section of the screen to render.
BusinessInsights sampleInsights({
  int periodDays = 30,
  int reach = 12400,
  int syncs = 340,
}) =>
    BusinessInsights(
      periodDays: periodDays,
      reach: reach,
      syncs: syncs,
      spent: Money.fromKobo(syncs * 3600),
      acceptanceRate: 72,
      reachDelta: 0.12,
      syncsDelta: 0.15,
      stories: [
        StoryInsight(
          id: 1,
          caption: 'New collection is here',
          postedAt: DateTime(2026, 7, 20, 14),
          views: 4820,
          reactions: 612,
          shares: 88,
          syncs: 143,
        ),
      ],
      byLocation: const [
        InsightSlice(label: 'Ikeja', value: 128),
        InsightSlice(label: 'Lekki', value: 61),
      ],
      byInterest: const [
        InsightSlice(label: 'Fashion & Apparel', value: 141),
        InsightSlice(label: 'Shoes', value: 82),
      ],
      byHour: const [
        InsightSlice(label: '12p', value: 58),
        InsightSlice(label: '6p', value: 89),
      ],
      byGender: const [
        InsightSlice(label: 'Female', value: 196),
        InsightSlice(label: 'Male', value: 128),
        InsightSlice(label: 'Undisclosed', value: 16),
      ],
    );
