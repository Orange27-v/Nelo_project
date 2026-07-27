import 'package:equatable/equatable.dart';

/// The two account types. Kept as an enum rather than a string so a typo
/// like 'user' vs 'customer' can't silently route someone to the wrong app.
enum AppRole { customer, business }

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
}

class AppState extends Equatable {
  final AppStage stage;

  const AppState({this.stage = AppStage.splash});

  @override
  List<Object?> get props => [stage];

  AppState copyWith({AppStage? stage}) {
    return AppState(stage: stage ?? this.stage);
  }
}
