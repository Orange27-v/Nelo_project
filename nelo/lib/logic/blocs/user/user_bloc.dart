import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:nelo/data/api_exception.dart';
import 'package:nelo/data/friendly_error.dart';
import 'package:nelo/data/repositories/onboarding_repository.dart';
import 'package:nelo/data/repositories/session_repository.dart';
import 'package:nelo/models/customer_profile.dart';
import 'package:nelo/models/session.dart';

import 'user_event.dart';
import 'user_state.dart';

export 'user_event.dart';
export 'user_state.dart';

/// The customer's own account: profile, settings and erasure.
///
/// The two switches here are consent rather than preferences, and they are
/// written optimistically with a rollback on failure. That direction matters:
/// a switch that looks off while the server still says on would tell somebody
/// they had withdrawn consent when they had not, so a failed write puts the
/// switch back and says why.
class UserBloc extends Bloc<UserEvent, UserState> {
  UserBloc({
    required OnboardingRepository onboarding,
    required SessionRepository sessions,
  })  : _onboarding = onboarding,
        _sessions = sessions,
        super(const UserState()) {
    on<UserProfileRequested>(_onRequested);
    on<SyncingToggled>(_onSyncingToggled);
    on<EarningsPauseToggled>(_onPauseToggled);
    on<UserDetailsSubmitted>(_onDetails);
    on<UserInterestsSubmitted>(_onInterests);
    on<UserLocationSubmitted>(_onLocation);
    on<AccountDeletionRequested>(_onDelete);
    on<UserMessageCleared>((_, emit) => emit(state.copyWith()));
  }

  final OnboardingRepository _onboarding;
  final SessionRepository _sessions;

  Future<void> _onRequested(
    UserProfileRequested event,
    Emitter<UserState> emit,
  ) async {
    if (!event.silent) emit(state.copyWith(status: UserStatus.loading));

    // The account details are already in hand from the session restore, so
    // the screen can draw immediately and fill in the figures when they land.
    final session = _sessions.current;

    try {
      final profile = await _onboarding.profile();

      emit(state.copyWith(
        status: UserStatus.ready,
        user: session?.user,
        profile: profile,
      ));
    } on ApiException catch (error) {
      emit(state.copyWith(
        status: state.hasLoaded ? UserStatus.ready : UserStatus.failed,
        user: session?.user,
        message: friendlyError(error),
      ));
    }
  }

  Future<void> _onSyncingToggled(
    SyncingToggled event,
    Emitter<UserState> emit,
  ) =>
      _writeSetting(
        emit,
        optimistic: (user) => _withFlags(user, allowSyncing: event.enabled),
        write: () => _onboarding.setSettings(allowSyncing: event.enabled),
      );

  Future<void> _onPauseToggled(
    EarningsPauseToggled event,
    Emitter<UserState> emit,
  ) =>
      _writeSetting(
        emit,
        optimistic: (user) => _withFlags(user, pauseEarnings: event.paused),
        write: () => _onboarding.setSettings(pauseEarnings: event.paused),
      );

  /// A switch flip, applied on screen first and rolled back if it did not
  /// land.
  ///
  /// The rollback is the part that matters. Leaving a switch showing the new
  /// position after a failed write would tell somebody they had withdrawn
  /// consent when the server still has them reachable.
  Future<void> _writeSetting(
    Emitter<UserState> emit, {
    required SessionUser Function(SessionUser) optimistic,
    required Future<Session> Function() write,
  }) async {
    final before = state.user;

    if (before == null) return;

    emit(state.copyWith(user: optimistic(before), isSubmitting: true));

    try {
      final session = await write();

      _sessions.remember(session);

      emit(state.copyWith(user: session.user, isSubmitting: false));
    } on ApiException catch (error) {
      emit(state.copyWith(
        user: before,
        isSubmitting: false,
        message: switch (error) {
          NetworkException() =>
            'No connection — that setting has not been saved.',
          _ => friendlyError(error),
        },
      ));
    }
  }

  Future<void> _onDetails(
    UserDetailsSubmitted event,
    Emitter<UserState> emit,
  ) async {
    emit(state.copyWith(isSubmitting: true));

    try {
      final name = event.name ?? state.name;

      final session = await _onboarding.setProfile(
        name: name,
        gender: event.gender,
        dateOfBirth: event.dob,
        bio: event.bio,
      );

      _sessions.remember(session);

      emit(state.copyWith(user: session.user, isSubmitting: false));
    } on ApiException catch (error) {
      emit(state.copyWith(isSubmitting: false, message: friendlyError(error)));
    }
  }

  Future<void> _onInterests(
    UserInterestsSubmitted event,
    Emitter<UserState> emit,
  ) async {
    emit(state.copyWith(isSubmitting: true));

    try {
      final session = await _onboarding.setInterests(event.slugs);

      _sessions.remember(session);

      emit(state.copyWith(user: session.user, isSubmitting: false));
    } on ApiException catch (error) {
      emit(state.copyWith(isSubmitting: false, message: friendlyError(error)));
    }
  }

  Future<void> _onLocation(
    UserLocationSubmitted event,
    Emitter<UserState> emit,
  ) async {
    emit(state.copyWith(isSubmitting: true));

    try {
      final session = await _onboarding.setLocation(
        state: event.state,
        lga: event.lga,
      );

      _sessions.remember(session);

      emit(state.copyWith(user: session.user, isSubmitting: false));
    } on ApiException catch (error) {
      emit(state.copyWith(isSubmitting: false, message: friendlyError(error)));
    }
  }

  /// Erasure.
  ///
  /// The server refuses while there is money to lose, and those refusals are
  /// shown rather than swallowed — somebody who deletes their account with a
  /// balance still on it has lost real money, so being stopped is the correct
  /// outcome and they need to know what to do about it.
  Future<void> _onDelete(
    AccountDeletionRequested event,
    Emitter<UserState> emit,
  ) async {
    emit(state.copyWith(isSubmitting: true));

    try {
      await _onboarding.deleteAccount();
      await _sessions.forget();

      emit(state.copyWith(isSubmitting: false, isDeleted: true));
    } on ApiException catch (error) {
      emit(state.copyWith(
        isSubmitting: false,
        message: switch (error) {
          ConflictException(:final code, :final message) => switch (code) {
              'balance_remaining' =>
                'Withdraw your balance first — we cannot pay it out once the '
                    'account is gone.',
              'payout_in_flight' =>
                'A withdrawal is still on its way. Try again once it has '
                    'arrived.',
              _ => message,
            },
          _ => friendlyError(error),
        },
      ));
    }
  }

  /// [SessionUser] has no copyWith, and adding one for two booleans would put
  /// a mutable-looking API on a payload the server owns. This is the whole of
  /// the exception, kept in one place.
  static SessionUser _withFlags(
    SessionUser user, {
    bool? allowSyncing,
    bool? pauseEarnings,
  }) =>
      SessionUser(
        id: user.id,
        phone: user.phone,
        name: user.name,
        gender: user.gender,
        dateOfBirth: user.dateOfBirth,
        bio: user.bio,
        state: user.state,
        lga: user.lga,
        interests: user.interests,
        allowSyncing: allowSyncing ?? user.allowSyncing,
        pauseEarnings: pauseEarnings ?? user.pauseEarnings,
        contactPermission: user.contactPermission,
        notificationPermission: user.notificationPermission,
        hasBusinessProfile: user.hasBusinessProfile,
      );
}

/// Re-exported so screens can read the consent record without importing the
/// model directly alongside the bloc.
typedef UserConsent = ConsentRecord;
