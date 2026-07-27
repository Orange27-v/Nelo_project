import 'package:equatable/equatable.dart';

abstract class NavigationEvent extends Equatable {
  const NavigationEvent();

  @override
  List<Object?> get props => [];
}

class UserTabChanged extends NavigationEvent {
  final int index;
  const UserTabChanged(this.index);

  @override
  List<Object?> get props => [index];
}

class BusinessTabChanged extends NavigationEvent {
  final int index;
  const BusinessTabChanged(this.index);

  @override
  List<Object?> get props => [index];
}
