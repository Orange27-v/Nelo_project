import 'package:flutter_test/flutter_test.dart';
import 'package:nelo/data/repositories/app_repository.dart';
import 'package:nelo/logic/blocs/app_update/app_update_bloc.dart';
import 'package:nelo/models/app_update.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// When the app is allowed to start.
///
/// The gate holds the splash until the first check has finished, so a blocked
/// build cannot slip through the gap between the session resolving and the
/// floor arriving. The other half of that bargain is that a check which never
/// answers has to let go — otherwise a launch with no signal is a logo
/// forever.
void main() {
  setUp(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
  });

  AppUpdateBloc blocFor(AppRepository app, {Duration? grace}) => AppUpdateBloc(
        app: app,
        interval: const Duration(days: 1),
        grace: grace ?? const Duration(seconds: 4),
      );

  test('has not checked before it is asked', () async {
    final bloc = blocFor(_Repo(const AppUpdate()));

    expect(bloc.state.hasChecked, isFalse);

    await bloc.close();
  });

  test('blocks a build below the floor once it has checked', () async {
    final bloc = blocFor(_Repo(const AppUpdate(minBuild: 9), build: 4))
      ..add(const UpdateCheckRequested());

    await bloc.stream.firstWhere((s) => s.hasChecked);

    expect(bloc.state.isBlocked, isTrue);

    await bloc.close();
  });

  test('lets go when the answer never comes', () async {
    // A check that hangs must not hold somebody on the splash. The resume
    // check and the timer catch up later; locking people out because their
    // train went into a tunnel is the failure this design exists to avoid.
    final bloc = blocFor(
      _Repo(const AppUpdate(minBuild: 99), build: 1, hang: true),
      grace: const Duration(milliseconds: 150),
    )..add(const UpdateCheckRequested());

    await bloc.stream.firstWhere((s) => s.hasChecked);

    expect(bloc.state.hasChecked, isTrue);
    expect(bloc.state.isBlocked, isFalse,
        reason: 'a check that timed out says nothing about the build');

    await bloc.close();
  });

  test('remembers a dismissed nudge for that build only', () async {
    final bloc = blocFor(
      _Repo(const AppUpdate(minBuild: 1, latestBuild: 9), build: 3),
    )..add(const UpdateCheckRequested());

    await bloc.stream.firstWhere((s) => s.hasChecked);
    expect(bloc.state.showsNudge, isTrue);

    bloc.add(const UpdateNudgeDismissed());
    await bloc.stream.firstWhere((s) => s.nudgeDismissed);
    expect(bloc.state.showsNudge, isFalse);

    await bloc.close();

    // A newer build has its own key, so the nudge comes back for it.
    final next = blocFor(
      _Repo(const AppUpdate(minBuild: 1, latestBuild: 9), build: 4),
    )..add(const UpdateCheckRequested());

    await next.stream.firstWhere((s) => s.hasChecked);

    expect(next.state.showsNudge, isTrue);

    await next.close();
  });
}

class _Repo implements AppRepository {
  _Repo(this.update, {this.build = 1, this.hang = false});

  final AppUpdate update;
  final int build;
  final bool hang;

  @override
  Future<int> currentBuild() async => build;

  @override
  Future<String> currentVersion() async => '1.0.0';

  @override
  Future<AppUpdate> requirement() async {
    if (hang) return Future.any([]);

    return update;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName} is not stubbed');
}
