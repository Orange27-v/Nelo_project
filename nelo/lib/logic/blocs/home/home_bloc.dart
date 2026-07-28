import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:nelo/data/api_exception.dart';
import 'package:nelo/data/repositories/discovery_repository.dart';
import 'package:nelo/models/business_card.dart';
import 'package:nelo/models/customer_home.dart';
import 'package:nelo/models/story.dart';

sealed class HomeEvent extends Equatable {
  const HomeEvent();

  @override
  List<Object?> get props => [];
}

/// First load, and pull-to-refresh.
class HomeRequested extends HomeEvent {
  /// True for a refresh: keeps what is on screen while the call runs, so a
  /// pull-to-refresh does not blank the balance the customer was reading.
  final bool silent;

  const HomeRequested({this.silent = false});

  @override
  List<Object?> get props => [silent];
}

enum HomeStatus { initial, loading, ready, failure }

class HomeState extends Equatable {
  const HomeState({
    this.status = HomeStatus.initial,
    this.home,
    this.discover = const [],
    this.stories = const [],
    this.errorMessage,
  });

  final HomeStatus status;
  final CustomerHome? home;
  final List<BusinessCard> discover;
  final List<Story> stories;
  final String? errorMessage;

  bool get isLoading => status == HomeStatus.loading;

  bool get hasError => status == HomeStatus.failure;

  HomeState copyWith({
    HomeStatus? status,
    CustomerHome? home,
    List<BusinessCard>? discover,
    List<Story>? stories,
    String? errorMessage,
    bool clearError = false,
  }) =>
      HomeState(
        status: status ?? this.status,
        home: home ?? this.home,
        discover: discover ?? this.discover,
        stories: stories ?? this.stories,
        errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      );

  @override
  List<Object?> get props => [status, home, discover, stories, errorMessage];
}

/// The customer dashboard's home screen.
///
/// Three calls, run together rather than in sequence: the summary is one
/// endpoint by design, and Discover and the story rail paginate separately.
/// Waiting for them one after another would be three round trips on a mobile
/// network before the balance appears.
class HomeBloc extends Bloc<HomeEvent, HomeState> {
  HomeBloc({required DiscoveryRepository discovery})
      : _discovery = discovery,
        super(const HomeState()) {
    on<HomeRequested>(_onRequested);
  }

  final DiscoveryRepository _discovery;

  Future<void> _onRequested(HomeRequested event, Emitter<HomeState> emit) async {
    if (!event.silent) {
      emit(state.copyWith(status: HomeStatus.loading, clearError: true));
    }

    try {
      final results = await Future.wait([
        _discovery.home(),
        _discovery.discover(),
        _discovery.stories(),
      ]);

      emit(state.copyWith(
        status: HomeStatus.ready,
        home: results[0] as CustomerHome,
        discover: results[1] as List<BusinessCard>,
        stories: results[2] as List<Story>,
        clearError: true,
      ));
    } on ApiException catch (e) {
      // Keeps whatever was already on screen. A failed refresh should not
      // replace a balance somebody was reading with an error page.
      emit(state.copyWith(
        status: state.home == null ? HomeStatus.failure : HomeStatus.ready,
        errorMessage: e.message,
      ));
    }
  }
}
