import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:nelo/logic/blocs/user/user_event.dart';
import 'package:nelo/logic/blocs/user/user_state.dart';

class UserBloc extends Bloc<UserEvent, UserState> {
  UserBloc() : super(const UserState()) {
    on<ToggleSyncing>(_onToggleSyncing);
    on<TogglePauseEarnings>(_onTogglePauseEarnings);
    on<LoadUserProfile>(_onLoadUserProfile);
  }

  void _onToggleSyncing(ToggleSyncing event, Emitter<UserState> emit) {
    emit(state.copyWith(allowSyncing: event.enabled));
  }

  void _onTogglePauseEarnings(TogglePauseEarnings event, Emitter<UserState> emit) {
    emit(state.copyWith(pauseEarnings: event.paused));
  }

  void _onLoadUserProfile(LoadUserProfile event, Emitter<UserState> emit) {
    // Generated locally for now, but the screens read it from here rather
    // than hardcoding their own copies. Replace with the profile endpoint.
    emit(state.copyWith(
      name: 'Chinedu Okeke',
      phone: '+234 812 345 6789',
      location: 'Enugu, Nigeria',
      interests: const [
        'Fashion & Apparel',
        'Shoes',
        'Electronics',
        'Groceries',
      ],
      consentAcceptedAt: DateTime(2026, 7, 12),
      totalSyncs: 42,
      // 42 syncs x ₦25, less the 8 still clearing.
      totalEarned: 850,
      pendingSyncs: 8,
    ));
  }
}
