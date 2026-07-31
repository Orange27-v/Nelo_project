import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:nelo/data/api_exception.dart';
import 'package:nelo/data/friendly_error.dart';
import 'package:nelo/data/repositories/business_repository.dart';
import 'package:nelo/models/lead.dart';
import 'package:nelo/models/wallet.dart';

sealed class BusinessHomeEvent extends Equatable {
  const BusinessHomeEvent();

  @override
  List<Object?> get props => [];
}

class BusinessHomeRequested extends BusinessHomeEvent {
  const BusinessHomeRequested({this.silent = false});

  final bool silent;

  @override
  List<Object?> get props => [silent];
}

enum BusinessHomeStatus { initial, loading, ready, failed }

class BusinessHomeState extends Equatable {
  const BusinessHomeState({
    this.status = BusinessHomeStatus.initial,
    this.home = BusinessHome.empty,
    this.wallet = BusinessWallet.empty,
    this.message,
  });

  final BusinessHomeStatus status;
  final BusinessHome home;

  /// Carried on the same payload rather than fetched separately: "can I
  /// afford to reach more people?" is the question the dashboard exists to
  /// answer, and a balance that arrives after the rest reads as a glitch.
  final BusinessWallet wallet;

  final String? message;

  bool get isLoading => status == BusinessHomeStatus.loading;

  bool get hasLoaded => status == BusinessHomeStatus.ready;

  /// A merchant with nothing left cannot sync, and the leads screen has to say
  /// so before they select fifty people.
  bool get canSync => wallet.syncsAffordable > 0;

  BusinessHomeState copyWith({
    BusinessHomeStatus? status,
    BusinessHome? home,
    BusinessWallet? wallet,
    String? message,
  }) =>
      BusinessHomeState(
        status: status ?? this.status,
        home: home ?? this.home,
        wallet: wallet ?? this.wallet,
        message: message,
      );

  @override
  List<Object?> get props => [status, home, wallet, message];
}

/// The merchant dashboard.
///
/// One call fills the whole screen — the balance, the counts and the recent
/// syncs — because four sequential round trips on a Nigerian mobile network
/// is several seconds of blank screen before a merchant sees anything.
class BusinessHomeBloc extends Bloc<BusinessHomeEvent, BusinessHomeState> {
  BusinessHomeBloc({required BusinessRepository business})
      : _business = business,
        super(const BusinessHomeState()) {
    on<BusinessHomeRequested>(_onRequested);
  }

  final BusinessRepository _business;

  Future<void> _onRequested(
    BusinessHomeRequested event,
    Emitter<BusinessHomeState> emit,
  ) async {
    if (!event.silent) emit(state.copyWith(status: BusinessHomeStatus.loading));

    try {
      final body = await _business.homeRaw();

      emit(state.copyWith(
        status: BusinessHomeStatus.ready,
        home: BusinessHome.fromJson(body),
        wallet: BusinessWallet.fromJson(
          (body['wallet'] as Map?)?.cast<String, dynamic>() ?? const {},
        ),
      ));
    } on ApiException catch (error) {
      emit(state.copyWith(
        // A failed refresh keeps what is on screen. Only a first load with
        // nothing to keep gets an error page.
        status: state.hasLoaded
            ? BusinessHomeStatus.ready
            : BusinessHomeStatus.failed,
        message: friendlyError(error),
      ));
    }
  }
}
