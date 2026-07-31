import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:nelo/data/api_exception.dart';
import 'package:nelo/data/friendly_error.dart';
import 'package:nelo/data/repositories/business_repository.dart';
import 'package:nelo/models/lead.dart';

sealed class LeadsEvent extends Equatable {
  const LeadsEvent();

  @override
  List<Object?> get props => [];
}

/// Search for customers this business may ask.
class LeadsRequested extends LeadsEvent {
  const LeadsRequested({
    this.search,
    this.state,
    this.lga,
    this.interests,
    this.activeWithinDays,
  });

  final String? search;
  final String? state;
  final String? lga;
  final List<String>? interests;
  final int? activeWithinDays;

  @override
  List<Object?> get props => [search, state, lga, interests, activeWithinDays];
}

class LeadSelectionToggled extends LeadsEvent {
  const LeadSelectionToggled(this.leadId);

  final int leadId;

  @override
  List<Object?> get props => [leadId];
}

class LeadSelectionCleared extends LeadsEvent {
  const LeadSelectionCleared();
}

/// Ask everybody currently selected.
class SelectedLeadsSynced extends LeadsEvent {
  const SelectedLeadsSynced();
}

class LeadsResultCleared extends LeadsEvent {
  const LeadsResultCleared();
}

enum LeadsStatus { initial, loading, ready, failed }

class LeadsState extends Equatable {
  const LeadsState({
    this.status = LeadsStatus.initial,
    this.leads = const [],
    this.selected = const {},
    this.isSubmitting = false,
    this.result,
    this.message,
  });

  final LeadsStatus status;
  final List<Lead> leads;

  /// Ids rather than objects, so a refreshed list does not silently drop a
  /// selection or, worse, keep a stale copy of somebody who has since paused
  /// their earnings.
  final Set<int> selected;

  final bool isSubmitting;

  /// The outcome of the last bulk ask, for the sheet that explains it.
  final BulkSyncResult? result;

  final String? message;

  bool get isLoading => status == LeadsStatus.loading;

  bool get hasLoaded => status == LeadsStatus.ready;

  bool get hasSelection => selected.isNotEmpty;

  LeadsState copyWith({
    LeadsStatus? status,
    List<Lead>? leads,
    Set<int>? selected,
    bool? isSubmitting,
    BulkSyncResult? result,
    String? message,
  }) =>
      LeadsState(
        status: status ?? this.status,
        leads: leads ?? this.leads,
        selected: selected ?? this.selected,
        isSubmitting: isSubmitting ?? this.isSubmitting,
        // Both cleared rather than carried: a result re-shown on the next
        // state change would reopen a sheet somebody already dismissed.
        result: result,
        message: message,
      );

  @override
  List<Object?> get props =>
      [status, leads, selected, isSubmitting, result, message];
}

/// Lead search and bulk syncing.
///
/// Every lead here has already been filtered by the consent boundary — the
/// server only returns customers whose chosen categories overlap this
/// merchant's audience — so the filters below narrow that set and can never
/// widen it. No lead carries a phone number, and the merchant does not get one
/// until a customer accepts.
class LeadsBloc extends Bloc<LeadsEvent, LeadsState> {
  LeadsBloc({required BusinessRepository business})
      : _business = business,
        super(const LeadsState()) {
    on<LeadsRequested>(_onRequested);
    on<LeadSelectionToggled>(_onToggled);
    on<LeadSelectionCleared>(
      (_, emit) => emit(state.copyWith(selected: const {})),
    );
    on<SelectedLeadsSynced>(_onSynced);
    on<LeadsResultCleared>((_, emit) => emit(state.copyWith()));
  }

  final BusinessRepository _business;

  Future<void> _onRequested(
    LeadsRequested event,
    Emitter<LeadsState> emit,
  ) async {
    emit(state.copyWith(status: LeadsStatus.loading));

    try {
      final leads = await _business.leads(
        search: event.search,
        state: event.state,
        lga: event.lga,
        interests: event.interests,
        activeWithinDays: event.activeWithinDays,
      );

      final ids = leads.map((lead) => lead.id).toSet();

      emit(state.copyWith(
        status: LeadsStatus.ready,
        leads: leads,
        // Anybody who fell out of the new results is no longer selectable,
        // and keeping them selected would send a request the merchant can no
        // longer see themselves choosing.
        selected: state.selected.intersection(ids),
      ));
    } on ApiException catch (error) {
      emit(state.copyWith(
        status: state.hasLoaded ? LeadsStatus.ready : LeadsStatus.failed,
        message: friendlyError(error),
      ));
    }
  }

  void _onToggled(LeadSelectionToggled event, Emitter<LeadsState> emit) {
    final selected = Set<int>.from(state.selected);

    if (!selected.remove(event.leadId)) selected.add(event.leadId);

    emit(state.copyWith(selected: selected));
  }

  Future<void> _onSynced(
    SelectedLeadsSynced event,
    Emitter<LeadsState> emit,
  ) async {
    if (state.selected.isEmpty) return;

    emit(state.copyWith(isSubmitting: true));

    try {
      final result = await _business.syncLeads(state.selected.toList());

      emit(state.copyWith(
        isSubmitting: false,
        result: result,
        // Only the ones that went are cleared. A lead that was skipped stays
        // selected so the merchant can act on the reason rather than hunting
        // for them again in the list.
        selected: state.selected
            .where((id) => result.skipped.any((s) => s.userId == id))
            .toSet(),
      ));
    } on ApiException catch (error) {
      emit(state.copyWith(
        isSubmitting: false,
        message: switch (error) {
          InsufficientFundsException(:final available) =>
            'Your balance is ${available.formatGrouped()} — top up before '
                'syncing with more customers.',
          ValidationException() =>
            'None of those could be asked. Check your audience and try again.',
          NetworkException() => 'No connection. Nothing has been sent.',
          _ => friendlyError(error),
        },
      ));
    }
  }
}
