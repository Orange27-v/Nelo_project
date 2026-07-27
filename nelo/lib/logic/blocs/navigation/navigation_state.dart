import 'package:equatable/equatable.dart';

class NavigationState extends Equatable {
  final int userIndex;
  final int businessIndex;

  const NavigationState({
    this.userIndex = 0,
    this.businessIndex = 0,
  });

  @override
  List<Object?> get props => [userIndex, businessIndex];

  NavigationState copyWith({
    int? userIndex,
    int? businessIndex,
  }) {
    return NavigationState(
      userIndex: userIndex ?? this.userIndex,
      businessIndex: businessIndex ?? this.businessIndex,
    );
  }
}
