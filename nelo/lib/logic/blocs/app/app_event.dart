import 'package:equatable/equatable.dart';
import 'package:nelo/logic/blocs/app/app_state.dart';
import 'package:nelo/models/session.dart';

/// Root-level events. These decide *which* flow is on screen —
/// never what happens inside a flow. Anything role-specific belongs
/// in UserAuthBloc or BusinessAuthBloc.
abstract class AppEvent extends Equatable {
  const AppEvent();

  @override
  List<Object?> get props => [];
}

/// Fired once at startup.
class AppStarted extends AppEvent {
  const AppStarted();
}

/// Intro carousel finished or skipped.
class OnboardingFinished extends AppEvent {
  const OnboardingFinished();
}

/// Back from role selection — returns to the intro carousel.
class OnboardingRestarted extends AppEvent {
  const OnboardingRestarted();
}

/// User picked Customer or Business on the role selection screen.
class RoleChosen extends AppEvent {
  final AppRole role;
  const RoleChosen(this.role);

  @override
  List<Object?> get props => [role];
}

/// Backed out of a role flow — returns to role selection.
class RoleFlowExited extends AppEvent {
  const RoleFlowExited();
}

/// A role flow reported success. The root swaps to that dashboard.
class AuthenticationSucceeded extends AppEvent {
  final AppRole role;
  const AuthenticationSucceeded(this.role);

  @override
  List<Object?> get props => [role];
}

/// Logout from either dashboard.
class SignedOut extends AppEvent {
  const SignedOut();
}

/// The bootstrap could not reach the server. Try again.
class BootstrapRetried extends AppEvent {
  const BootstrapRetried();
}

/// The server rejected the token mid-session.
///
/// Raised by the API client's 401 handler, which has already cleared the
/// token by the time this arrives.
class SessionExpired extends AppEvent {
  const SessionExpired();
}

/// A funnel step wrote something, and the server answered with a fresh
/// session. The router re-reads `next_step` from it.
class SessionRefreshed extends AppEvent {
  final Session session;

  const SessionRefreshed(this.session);

  @override
  List<Object?> get props => [session];
}
