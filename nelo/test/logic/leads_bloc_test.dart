import 'package:flutter_test/flutter_test.dart';
import 'package:nelo/data/api_exception.dart';
import 'package:nelo/data/repositories/business_repository.dart';
import 'package:nelo/logic/blocs/leads/leads_bloc.dart';
import 'package:nelo/models/lead.dart';
import 'package:nelo/models/money.dart';

/// Lead search and bulk asking.
///
/// The behaviour worth pinning down is what happens around a partial batch:
/// a merchant who asks fifty people and reaches forty needs to know which ten
/// did not go and why, and must not be left with a selection that no longer
/// matches what is on screen.
void main() {
  late _StubBusiness business;

  setUp(() => business = _StubBusiness());

  LeadsBloc build() => LeadsBloc(business: business);

  Future<LeadsState> settled(LeadsBloc bloc) => bloc.stream
      .firstWhere((state) => !state.isLoading && !state.isSubmitting);

  Future<LeadsBloc> loaded() async {
    business.results = [
      _lead(1, 'Chinedu'),
      _lead(2, 'Amaka'),
      _lead(3, 'Tunde'),
    ];

    final bloc = build();
    final done = settled(bloc);

    bloc.add(const LeadsRequested());
    await done;

    return bloc;
  }

  test('drops a selection that fell out of the new results', () async {
    final bloc = await loaded();

    bloc.add(const LeadSelectionToggled(1));
    bloc.add(const LeadSelectionToggled(3));
    await Future<void>.delayed(Duration.zero);

    business.results = [_lead(1, 'Chinedu')];

    final done = settled(bloc);
    bloc.add(const LeadsRequested(search: 'chi'));

    // Keeping somebody selected who is no longer on screen would send a
    // request the merchant cannot see themselves choosing.
    expect((await done).selected, {1});

    await bloc.close();
  });

  test('keeps skipped leads selected so the reason can be acted on', () async {
    final bloc = await loaded();

    bloc.add(const LeadSelectionToggled(1));
    bloc.add(const LeadSelectionToggled(2));
    await Future<void>.delayed(Duration.zero);

    business.result = const BulkSyncResult(
      sent: 1,
      skipped: [SkippedLead(userId: 2, reason: 'not_reachable')],
    );

    final done = settled(bloc);
    bloc.add(const SelectedLeadsSynced());

    final state = await done;

    // The one that went is cleared; the one that did not stays put, so the
    // merchant is not hunting for them in the list again.
    expect(state.selected, {2});
    expect(state.result?.sent, 1);

    await bloc.close();
  });

  test('explains a skip in terms a merchant can act on', () {
    expect(
      const SkippedLead(userId: 1, reason: 'outside_chosen_categories')
          .explanation,
      'is outside your audience',
    );

    expect(
      const SkippedLead(userId: 1, reason: 'already_connected').explanation,
      'already synced with you',
    );
  });

  test('turns an empty balance into the reason, not a generic failure',
      () async {
    final bloc = await loaded();

    bloc.add(const LeadSelectionToggled(1));
    await Future<void>.delayed(Duration.zero);

    business.failure = InsufficientFundsException(
      available: Money.fromNaira(12),
      required_: Money.fromNaira(36),
      shortfall: Money.fromNaira(24),
      message: 'raw server text',
    );

    final done = settled(bloc);
    bloc.add(const SelectedLeadsSynced());

    final state = await done;

    expect(state.message, contains('₦12'));
    expect(state.message, contains('top up'));
    // Nothing was sent, so nothing may be cleared from the selection.
    expect(state.selected, {1});

    await bloc.close();
  });

  test('does nothing at all when nobody is selected', () async {
    final bloc = await loaded();

    bloc.add(const SelectedLeadsSynced());
    await Future<void>.delayed(Duration.zero);

    expect(business.asked, isNull);

    await bloc.close();
  });

  test('a failed first search shows the error', () async {
    business.failure = const NetworkException();

    final bloc = build();
    final done = settled(bloc);

    bloc.add(const LeadsRequested());

    expect((await done).status, LeadsStatus.failed);

    await bloc.close();
  });
}

Lead _lead(int id, String name) => Lead(
      id: id,
      name: name,
      city: 'Enugu North',
      state: 'Enugu',
      interests: const ['Fashion'],
    );

class _StubBusiness implements BusinessRepository {
  List<Lead> results = const [];
  BulkSyncResult result = const BulkSyncResult(sent: 0, skipped: []);
  ApiException? failure;

  List<int>? asked;

  @override
  Future<List<Lead>> leads({
    String? search,
    String? state,
    String? lga,
    List<String>? interests,
    int? activeWithinDays,
    int page = 1,
  }) async {
    _maybeThrow();

    return results;
  }

  @override
  Future<BulkSyncResult> syncLeads(List<int> userIds) async {
    _maybeThrow();

    asked = userIds;

    return result;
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
