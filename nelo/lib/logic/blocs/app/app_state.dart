import 'package:equatable/equatable.dart';
import 'package:nelo/models/session.dart';

/// The two account types. Kept as an enum rather than a string so a typo
/// like 'user' vs 'customer' can't silently route someone to the wrong app.
enum AppRole {
  customer,
  business;

  static AppRole fromProfile(SessionProfile profile) =>
      profile == SessionProfile.business ? AppRole.business : AppRole.customer;
}

/// Which top-level surface is showing. Each role flow owns its own
/// internal steps — the root only knows which flow is active.
enum AppStage {
  splash,
  onboarding,
  roleSelection,
  customerAuth,
  businessAuth,
  customerDashboard,
  businessDashboard,

  /// A token exists but the server could not be reached to check it.
  ///
  /// Deliberately not "signed out". Dropping someone to the onboarding
  /// carousel because their train went into a tunnel would throw away a
  /// session that is almost certainly still valid.
  bootstrapError,
}

class AppState extends Equatable {
  const AppState({
    this.stage = AppStage.splash,
    this.session,
    this.bootstrapMessage,
  });

  final AppStage stage;

  /// The signed-in session, once restored. Null before sign-in.
  final Session? session;

  /// Why the bootstrap failed, in words a customer can act on.
  final String? bootstrapMessage;

  bool get isAuthenticated => session != null;

  @override
  List<Object?> get props => [stage, session, bootstrapMessage];

  AppState copyWith({
    AppStage? stage,
    Session? session,
    String? bootstrapMessage,
    bool clearSession = false,
    bool clearMessage = false,
  }) {
    return AppState(
      stage: stage ?? this.stage,
      session: clearSession ? null : (session ?? this.session),
      bootstrapMessage:
          clearMessage ? null : (bootstrapMessage ?? this.bootstrapMessage),
    );
  }
}
