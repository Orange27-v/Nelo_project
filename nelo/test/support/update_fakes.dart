import 'package:nelo/data/repositories/app_repository.dart';
import 'package:nelo/logic/blocs/app_update/app_update_bloc.dart';
import 'package:nelo/models/app_update.dart';

/// A build that is current, which is what most tests want.
///
/// The gate wraps the whole app, so any test that pumps a dashboard needs an
/// AppUpdateBloc above it — and needs the answer to be "nothing to do", or the
/// screen under test is replaced by the update gate.
class FakeAppRepository implements AppRepository {
  FakeAppRepository({this.update = AppUpdate.none, this.build = 1});

  final AppUpdate update;
  final int build;

  @override
  Future<int> currentBuild() async => build;

  @override
  Future<String> currentVersion() async => '1.0.0';

  @override
  Future<AppUpdate> requirement() async => update;

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName} is not stubbed');
}

/// An AppUpdateBloc that will not block, and whose re-check timer is pushed
/// far enough out that it cannot fire inside a test.
AppUpdateBloc currentBuildBloc() => AppUpdateBloc(
      app: FakeAppRepository(),
      interval: const Duration(days: 1),
    );
