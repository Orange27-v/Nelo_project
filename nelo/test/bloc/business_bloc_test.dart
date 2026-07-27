import 'package:flutter_test/flutter_test.dart';
import 'package:nelo/logic/blocs/business/business_bloc.dart';
import 'package:nelo/logic/blocs/business/business_event.dart';
import 'package:nelo/models/insights.dart';

/// The insights screen reads everything off this bloc, so the figures have to
/// exist after a load and actually move when the window changes.
void main() {
  test('starts with nothing to show', () {
    final bloc = BusinessBloc();
    expect(bloc.state.hasInsights, isFalse);
    expect(bloc.state.period, InsightsPeriod.month);
    bloc.close();
  });

  test('loading fills every breakdown the screen renders', () async {
    final bloc = BusinessBloc()..add(const LoadBusinessInsights());
    await Future<void>.delayed(Duration.zero);

    final s = bloc.state;
    expect(s.hasInsights, isTrue);
    expect(s.overview.map((m) => m.label),
        containsAll(['Reach', 'Syncs', 'Accepted', 'Spent']));
    expect(s.reels, isNotEmpty);
    expect(s.syncsByLocation, isNotEmpty);
    expect(s.syncsByInterest, isNotEmpty);
    expect(s.syncsByTime, hasLength(7));
    expect(s.syncsByGender.map((g) => g.label),
        ['Female', 'Male', 'Undisclosed']);

    await bloc.close();
  });

  test('a shorter window reports proportionally fewer syncs', () async {
    final bloc = BusinessBloc()..add(const LoadBusinessInsights());
    await Future<void>.delayed(Duration.zero);
    final month = bloc.state.syncedCustomers;

    bloc.add(const InsightsPeriodChanged(InsightsPeriod.week));
    await Future<void>.delayed(Duration.zero);
    final week = bloc.state.syncedCustomers;

    expect(bloc.state.period, InsightsPeriod.week);
    expect(week, lessThan(month));
    // Nothing collapses to zero, which would divide by zero in the charts.
    expect(bloc.state.syncsByTime.every((s) => s.value > 0), isTrue);

    bloc.add(const InsightsPeriodChanged(InsightsPeriod.quarter));
    await Future<void>.delayed(Duration.zero);
    expect(bloc.state.syncedCustomers, greaterThan(month));

    await bloc.close();
  });

  test('the profile strip figures are populated too', () async {
    final bloc = BusinessBloc()..add(LoadBusinessProfile());
    await Future<void>.delayed(Duration.zero);

    expect(bloc.state.syncedCustomers, greaterThan(0));
    expect(bloc.state.acceptanceRate, greaterThan(0));
    expect(bloc.state.reach, greaterThan(0));
    expect(bloc.state.businessName, isNotEmpty);

    await bloc.close();
  });
}
