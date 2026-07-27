import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:nelo/logic/blocs/navigation/navigation_event.dart';
import 'package:nelo/logic/blocs/navigation/navigation_state.dart';

class NavigationBloc extends Bloc<NavigationEvent, NavigationState> {
  NavigationBloc() : super(const NavigationState()) {
    on<UserTabChanged>(_onUserTabChanged);
    on<BusinessTabChanged>(_onBusinessTabChanged);
  }

  void _onUserTabChanged(UserTabChanged event, Emitter<NavigationState> emit) {
    emit(state.copyWith(userIndex: event.index));
  }

  void _onBusinessTabChanged(BusinessTabChanged event, Emitter<NavigationState> emit) {
    emit(state.copyWith(businessIndex: event.index));
  }
}
