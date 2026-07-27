import 'package:equatable/equatable.dart';

abstract class UserEvent extends Equatable {
  const UserEvent();

  @override
  List<Object?> get props => [];
}

class ToggleSyncing extends UserEvent {
  final bool enabled;
  const ToggleSyncing(this.enabled);

  @override
  List<Object?> get props => [enabled];
}

class TogglePauseEarnings extends UserEvent {
  final bool paused;
  const TogglePauseEarnings(this.paused);

  @override
  List<Object?> get props => [paused];
}

class LoadUserProfile extends UserEvent {}
