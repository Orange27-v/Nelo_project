import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:nelo/data/repositories/app_repository.dart';
import 'package:nelo/models/app_update.dart';
import 'package:shared_preferences/shared_preferences.dart';

sealed class AppUpdateEvent extends Equatable {
  const AppUpdateEvent();

  @override
  List<Object?> get props => [];
}

/// Ask the server where the floor is. Runs at launch, on resume, and on a
/// timer while the app is open.
class UpdateCheckRequested extends AppUpdateEvent {
  const UpdateCheckRequested();
}

/// Somebody closed the optional card. Only ever reaches the optional band —
/// there is no event that dismisses a required update, by design.
class UpdateNudgeDismissed extends AppUpdateEvent {
  const UpdateNudgeDismissed();
}

class AppUpdateState extends Equatable {
  const AppUpdateState({
    this.update = AppUpdate.none,
    this.build = 0,
    this.version = '',
    this.nudgeDismissed = false,
    this.hasChecked = false,
  });

  final AppUpdate update;

  /// The running build. Zero before the first check, which cannot block
  /// anything because the floor starts at zero too.
  final int build;

  final String version;

  /// Whether the optional card has been closed for this build.
  final bool nudgeDismissed;

  /// Whether the first check has finished — answered, failed, or run out of
  /// patience.
  ///
  /// The app is held on the splash until this is true, so a blocked build
  /// never gets a window between the session resolving and the floor arriving
  /// in which it is briefly usable.
  final bool hasChecked;

  UpdateRequirement get requirement => update.requirementFor(build);

  /// The whole app is replaced when this is true.
  bool get isBlocked => requirement == UpdateRequirement.required;

  /// A card worth showing: behind, but not blocked, and not already waved away.
  bool get showsNudge =>
      requirement == UpdateRequirement.optional && !nudgeDismissed;

  AppUpdateState copyWith({
    AppUpdate? update,
    int? build,
    String? version,
    bool? nudgeDismissed,
    bool? hasChecked,
  }) =>
      AppUpdateState(
        update: update ?? this.update,
        build: build ?? this.build,
        version: version ?? this.version,
        nudgeDismissed: nudgeDismissed ?? this.nudgeDismissed,
        hasChecked: hasChecked ?? this.hasChecked,
      );

  @override
  List<Object?> get props =>
      [update, build, version, nudgeDismissed, hasChecked];
}

/// Whether this build may still run.
///
/// Two things about it are load-bearing. It never blocks on a failed check —
/// [AppRepository.requirement] answers "nothing to do" rather than throwing, so
/// an outage cannot lock anybody out. And it re-checks on a timer as well as on
/// resume, because an administrator publishing a block is doing it about
/// something that is wrong now, and a phone sitting open on a desk would
/// otherwise never hear about it.
class AppUpdateBloc extends Bloc<AppUpdateEvent, AppUpdateState> {
  AppUpdateBloc({
    required AppRepository app,
    Duration? interval,
    Duration? grace,
  })  : _app = app,
        _grace = grace ?? const Duration(seconds: 4),
        super(const AppUpdateState()) {
    on<UpdateCheckRequested>(_onCheck);
    on<UpdateNudgeDismissed>(_onDismissed);

    _timer = Timer.periodic(
      interval ?? const Duration(minutes: 15),
      (_) => add(const UpdateCheckRequested()),
    );
  }

  final AppRepository _app;

  /// How long the splash waits for the first answer.
  ///
  /// Long enough that a normal network always lands inside it, short enough
  /// that somebody opening the app on no signal is not held on a logo. When it
  /// expires the app is let through — the resume check and the timer will
  /// catch up, and holding somebody out because their train went into a tunnel
  /// is the failure this whole design exists to avoid.
  final Duration _grace;

  late final Timer _timer;

  /// Keyed on the build so a nudge waved away for 1.3 comes back for 1.4.
  static String _dismissalKey(int build) => 'update_nudge_dismissed.$build';

  Future<void> _onCheck(
    UpdateCheckRequested event,
    Emitter<AppUpdateState> emit,
  ) async {
    final build = await _app.currentBuild();

    final update = await _app.requirement().timeout(
          _grace,
          // Not a block. A check that has not answered says nothing about
          // whether this build is allowed to run.
          onTimeout: () => AppUpdate.unknown,
        );

    emit(state.copyWith(
      update: update,
      build: build,
      version: await _app.currentVersion(),
      nudgeDismissed: await _wasDismissed(build),
      hasChecked: true,
    ));
  }

  Future<void> _onDismissed(
    UpdateNudgeDismissed event,
    Emitter<AppUpdateState> emit,
  ) async {
    emit(state.copyWith(nudgeDismissed: true));

    try {
      final prefs = await SharedPreferences.getInstance();

      await prefs.setBool(_dismissalKey(state.build), true);
    } on Exception {
      // It stays dismissed for this session either way. Nagging somebody again
      // next launch is a small cost; failing here is not worth surfacing.
    }
  }

  Future<bool> _wasDismissed(int build) async {
    try {
      final prefs = await SharedPreferences.getInstance();

      return prefs.getBool(_dismissalKey(build)) ?? false;
    } on Exception {
      return false;
    }
  }

  @override
  Future<void> close() {
    _timer.cancel();

    return super.close();
  }
}
