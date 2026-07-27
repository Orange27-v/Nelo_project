import 'package:flutter_test/flutter_test.dart';
import 'package:nelo/logic/blocs/user/user_bloc.dart';
import 'package:nelo/logic/blocs/user/user_event.dart';
import 'package:nelo/logic/blocs/user/user_state.dart';

/// The customer profile and settings screens read their rows off this bloc.
void main() {
  test('loading fills the profile rows and the stats strip', () async {
    final bloc = UserBloc()..add(LoadUserProfile());
    await Future<void>.delayed(Duration.zero);

    final s = bloc.state;
    expect(s.name, isNotEmpty);
    expect(s.phone, isNotEmpty);
    expect(s.location, isNotEmpty);
    expect(s.interests, isNotEmpty);
    expect(s.consentAcceptedAt, isNotNull);
    expect(s.totalSyncs, greaterThan(0));
    expect(s.totalEarned, greaterThan(0));

    await bloc.close();
  });

  test('the interest summary stays short enough for a settings row', () async {
    final bloc = UserBloc()..add(LoadUserProfile());
    await Future<void>.delayed(Duration.zero);

    // Four interests, so two are named and the rest are a count.
    expect(bloc.state.interestSummary, 'Fashion & Apparel, Shoes +2');

    await bloc.close();
  });

  test('no interests means an empty value, not a stray separator', () {
    expect(const UserState().interestSummary, isEmpty);
  });
}
