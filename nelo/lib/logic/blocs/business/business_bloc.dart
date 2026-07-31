import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:nelo/data/api_exception.dart';
import 'package:nelo/data/friendly_error.dart';
import 'package:nelo/data/repositories/business_repository.dart';
import 'package:nelo/data/repositories/session_repository.dart';

import 'business_event.dart';
import 'business_state.dart';

export 'business_event.dart';
export 'business_state.dart';

/// The merchant's profile and insights.
///
/// The insights used to be generated here — 12,400 reach, 72% accepted, three
/// named reels, all scaled off a hardcoded monthly baseline. They are now
/// counted from tables on the server, and where the data does not exist the
/// answer is empty rather than plausible. A merchant deciding how much to
/// spend on the strength of invented figures is the worst possible use of a
/// made-up number.
class BusinessBloc extends Bloc<BusinessEvent, BusinessState> {
  BusinessBloc({
    required BusinessRepository business,
    required SessionRepository sessions,
  })  : _business = business,
        _sessions = sessions,
        super(const BusinessState()) {
    on<BusinessProfileRequested>(_onRequested);
    on<InsightsPeriodChanged>(_onPeriodChanged);
    on<BusinessProfileSubmitted>(_onProfileSubmitted);
    on<BusinessAudienceSubmitted>(_onAudienceSubmitted);
    on<BusinessMessageCleared>((_, emit) => emit(state.copyWith()));
  }

  final BusinessRepository _business;
  final SessionRepository _sessions;

  Future<void> _onRequested(
    BusinessProfileRequested event,
    Emitter<BusinessState> emit,
  ) async {
    if (!event.silent) emit(state.copyWith(status: BusinessStatus.loading));

    // The profile itself is already in hand from the session restore, so the
    // screen can draw immediately and fill in the figures when they land.
    final session = _sessions.current;

    try {
      final insights =
          await _business.insights(periodDays: state.period.days);

      emit(state.copyWith(
        status: BusinessStatus.ready,
        business: session?.business,
        insights: insights,
      ));
    } on ApiException catch (error) {
      emit(state.copyWith(
        status: state.hasLoaded ? BusinessStatus.ready : BusinessStatus.failed,
        business: session?.business,
        message: friendlyError(error),
      ));
    }
  }

  Future<void> _onPeriodChanged(
    InsightsPeriodChanged event,
    Emitter<BusinessState> emit,
  ) async {
    if (event.period == state.period) return;

    // The window changes immediately so the selector responds, and the
    // figures follow. Showing last month's numbers under a "7 days" label,
    // even for a moment, is worse than a spinner.
    emit(state.copyWith(period: event.period, status: BusinessStatus.loading));

    try {
      emit(state.copyWith(
        status: BusinessStatus.ready,
        insights: await _business.insights(periodDays: event.period.days),
      ));
    } on ApiException catch (error) {
      emit(state.copyWith(
        status: BusinessStatus.failed,
        message: friendlyError(error),
      ));
    }
  }

  Future<void> _onProfileSubmitted(
    BusinessProfileSubmitted event,
    Emitter<BusinessState> emit,
  ) async {
    emit(state.copyWith(isSubmitting: true));

    try {
      final session = await _business.updateProfile(
        name: event.name,
        category: event.category,
        tagline: event.tagline,
        description: event.description,
        email: event.email,
        phone: event.phone,
        address: event.address,
        state: event.state,
        lga: event.lga,
        workingHours: event.workingHours,
      );

      _sessions.remember(session);

      emit(state.copyWith(
        business: session.business,
        isSubmitting: false,
      ));
    } on ApiException catch (error) {
      emit(state.copyWith(isSubmitting: false, message: friendlyError(error)));
    }
  }

  Future<void> _onAudienceSubmitted(
    BusinessAudienceSubmitted event,
    Emitter<BusinessState> emit,
  ) async {
    emit(state.copyWith(isSubmitting: true));

    try {
      final session = await _business.setAudience(event.slugs);

      _sessions.remember(session);

      emit(state.copyWith(business: session.business, isSubmitting: false));
    } on ApiException catch (error) {
      emit(state.copyWith(isSubmitting: false, message: friendlyError(error)));
    }
  }
}
