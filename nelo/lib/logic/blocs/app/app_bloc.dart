import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:nelo/data/api_exception.dart';
import 'package:nelo/data/repositories/session_repository.dart';
import 'package:nelo/logic/blocs/app/app_event.dart';
import 'package:nelo/logic/blocs/app/app_state.dart';
import 'package:nelo/models/session.dart';

/// Root router state machine.
///
/// Owns only the question "which surface is showing?". The customer and
/// business signup/login funnels are separate state machines
/// (UserAuthBloc, BusinessAuthBloc) so neither can leak steps into the other.
///
/// Launch is no longer a fixed walk to the onboarding carousel. If there is a
/// token, the server is asked who it belongs to and what is still missing, and
/// the answer decides where the app opens — so a funnel abandoned on one
/// device resumes at the same step on another, and a signed-in customer never
/// sees the intro again.
class AppBloc extends Bloc<AppEvent, AppState> {
  /// The minimum time the splash screen is shown for.
  ///
  /// A floor, not a delay: the session call usually finishes inside it, and a
  /// splash that flashes past faster than the eye can settle reads as a bug.
  static const Duration splashDuration = Duration(milliseconds: 1200);

  AppBloc({required SessionRepository sessions})
      : _sessions = sessions,
        super(const AppState()) {
    on<AppStarted>(_onAppStarted);
    on<BootstrapRetried>(_onBootstrapRetried);
    on<OnboardingFinished>(_onOnboardingFinished);
    on<OnboardingRestarted>(_onOnboardingRestarted);
    on<RoleChosen>(_onRoleChosen);
    on<RoleFlowExited>(_onRoleFlowExited);
    on<AuthenticationSucceeded>(_onAuthenticationSucceeded);
    on<SessionRefreshed>(_onSessionRefreshed);
    on<SessionExpired>(_onSessionExpired);
    on<SignedOut>(_onSignedOut);
  }

  final SessionRepository _sessions;

  Future<void> _onAppStarted(AppStarted event, Emitter<AppState> emit) async {
    emit(state.copyWith(stage: AppStage.splash, clearMessage: true));

    // The floor runs alongside the session call rather than before it, so a
    // fast network is not made to wait on an animation.
    final floor = Future<void>.delayed(splashDuration);

    if (!await _sessions.hasToken()) {
      await floor;

      return emit(
        state.copyWith(stage: AppStage.onboarding, clearSession: true),
      );
    }

    await _bootstrap(emit, floor: floor);
  }

  Future<void> _onBootstrapRetried(
    BootstrapRetried event,
    Emitter<AppState> emit,
  ) async {
    emit(state.copyWith(stage: AppStage.splash, clearMessage: true));

    await _bootstrap(emit);
  }

  /// Ask the server who this token belongs to, and route on the answer.
  Future<void> _bootstrap(Emitter<AppState> emit, {Future<void>? floor}) async {
    try {
      final session = await _sessions.restore();
      await floor;

      emit(state.copyWith(session: session, stage: _stageFor(session)));
    } on SessionExpiredException {
      // The client cleared the token on the 401 already. Back to the door.
      await floor;

      emit(state.copyWith(stage: AppStage.onboarding, clearSession: true));
    } on ApiException catch (e) {
      await floor;

      // Anything else — no network, a timeout, a 500 — keeps the session and
      // offers a retry. Signing someone out because the server hiccuped would
      // make them verify a phone number again for no reason, and every OTP
      // costs money.
      emit(state.copyWith(
        stage: AppStage.bootstrapError,
        bootstrapMessage: e.message,
      ));
    }
  }

  /// Where a restored session belongs.
  ///
  /// An unfinished funnel goes back into its own auth flow, which resumes at
  /// `next_step`. Only a finished one reaches a dashboard.
  AppStage _stageFor(Session session) {
    if (!session.isOnboarded) {
      return session.isBusiness ? AppStage.businessAuth : AppStage.customerAuth;
    }

    return session.isBusiness
        ? AppStage.businessDashboard
        : AppStage.customerDashboard;
  }

  void _onOnboardingFinished(OnboardingFinished event, Emitter<AppState> emit) {
    emit(state.copyWith(stage: AppStage.roleSelection));
  }

  void _onOnboardingRestarted(
    OnboardingRestarted event,
    Emitter<AppState> emit,
  ) {
    emit(state.copyWith(stage: AppStage.onboarding));
  }

  void _onRoleChosen(RoleChosen event, Emitter<AppState> emit) {
    emit(state.copyWith(
      stage: event.role == AppRole.business
          ? AppStage.businessAuth
          : AppStage.customerAuth,
    ));
  }

  void _onRoleFlowExited(RoleFlowExited event, Emitter<AppState> emit) {
    emit(state.copyWith(stage: AppStage.roleSelection));
  }

  void _onAuthenticationSucceeded(
    AuthenticationSucceeded event,
    Emitter<AppState> emit,
  ) {
    emit(state.copyWith(
      session: _sessions.current,
      stage: event.role == AppRole.business
          ? AppStage.businessDashboard
          : AppStage.customerDashboard,
    ));
  }

  /// A funnel step wrote, and the server answered with a fresh session.
  ///
  /// Routing is re-derived rather than assumed: finishing the last step is how
  /// the app reaches a dashboard, and it is the server that decides when that
  /// has happened.
  void _onSessionRefreshed(SessionRefreshed event, Emitter<AppState> emit) {
    _sessions.remember(event.session);

    emit(state.copyWith(
      session: event.session,
      stage: _stageFor(event.session),
    ));
  }

  /// The token was rejected mid-session.
  Future<void> _onSessionExpired(
    SessionExpired event,
    Emitter<AppState> emit,
  ) async {
    await _sessions.forget();

    emit(state.copyWith(stage: AppStage.roleSelection, clearSession: true));
  }

  Future<void> _onSignedOut(SignedOut event, Emitter<AppState> emit) async {
    // Cleared locally even if the call fails: a device somebody has asked to
    // sign out of must not keep a usable token because the network was down.
    await _sessions.signOut();

    emit(state.copyWith(stage: AppStage.roleSelection, clearSession: true));
  }
}
