import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:nelo/logic/blocs/app/app_event.dart';
import 'package:nelo/logic/blocs/app/app_state.dart';

/// Root router state machine.
///
/// Owns only the question "which surface is showing?". The customer and
/// business signup/login funnels are separate state machines
/// (UserAuthBloc, BusinessAuthBloc) so neither can leak steps into the other.
///
/// No persistence: every launch starts at the splash screen and walks the
/// full flow. Nothing is written to disk.
class AppBloc extends Bloc<AppEvent, AppState> {
  /// How long the splash screen holds before the first real screen.
  static const Duration splashDuration = Duration(milliseconds: 1800);

  AppBloc() : super(const AppState()) {
    on<AppStarted>(_onAppStarted);
    on<OnboardingFinished>(_onOnboardingFinished);
    on<OnboardingRestarted>(_onOnboardingRestarted);
    on<RoleChosen>(_onRoleChosen);
    on<RoleFlowExited>(_onRoleFlowExited);
    on<AuthenticationSucceeded>(_onAuthenticationSucceeded);
    on<SignedOut>(_onSignedOut);
  }

  Future<void> _onAppStarted(AppStarted event, Emitter<AppState> emit) async {
    emit(state.copyWith(stage: AppStage.splash));
    await Future<void>.delayed(splashDuration);
    emit(state.copyWith(stage: AppStage.onboarding));
  }

  void _onOnboardingFinished(OnboardingFinished event, Emitter<AppState> emit) {
    emit(state.copyWith(stage: AppStage.roleSelection));
  }

  void _onOnboardingRestarted(OnboardingRestarted event, Emitter<AppState> emit) {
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
      stage: event.role == AppRole.business
          ? AppStage.businessDashboard
          : AppStage.customerDashboard,
    ));
  }

  void _onSignedOut(SignedOut event, Emitter<AppState> emit) {
    emit(state.copyWith(stage: AppStage.roleSelection));
  }
}
