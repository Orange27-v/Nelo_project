import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:nelo/data/api_exception.dart';
import 'package:nelo/data/friendly_error.dart';
import 'package:nelo/data/repositories/business_repository.dart';
import 'package:nelo/models/connection.dart';
import 'package:nelo/models/sync_request.dart';
import 'package:nelo/services/device_contacts.dart';

sealed class BusinessSyncsEvent extends Equatable {
  const BusinessSyncsEvent();

  @override
  List<Object?> get props => [];
}

class BusinessSyncsRequested extends BusinessSyncsEvent {
  const BusinessSyncsRequested({this.silent = false});

  final bool silent;

  @override
  List<Object?> get props => [silent];
}

/// Accept a customer's ask. Charges the merchant and discloses the number.
class BusinessSyncAccepted extends BusinessSyncsEvent {
  const BusinessSyncAccepted(this.requestId);

  final int requestId;

  @override
  List<Object?> get props => [requestId];
}

class BusinessSyncDeclined extends BusinessSyncsEvent {
  const BusinessSyncDeclined(this.requestId);

  final int requestId;

  @override
  List<Object?> get props => [requestId];
}

class BusinessConnectionRemoved extends BusinessSyncsEvent {
  const BusinessConnectionRemoved(this.connectionId);

  final int connectionId;

  @override
  List<Object?> get props => [connectionId];
}

class BusinessConnectionFlagged extends BusinessSyncsEvent {
  const BusinessConnectionFlagged({
    required this.connectionId,
    required this.reason,
    this.detail,
  });

  final int connectionId;
  final String reason;
  final String? detail;

  @override
  List<Object?> get props => [connectionId, reason, detail];
}

/// Write a customer's contact for a connection that already exists.
class BusinessContactWriteRetried extends BusinessSyncsEvent {
  const BusinessContactWriteRetried(this.connectionId);

  final int connectionId;

  @override
  List<Object?> get props => [connectionId];
}

enum BusinessSyncsStatus { initial, loading, ready, failed }

class BusinessSyncsState extends Equatable {
  const BusinessSyncsState({
    this.status = BusinessSyncsStatus.initial,
    this.requests = const [],
    this.connections = const [],
    this.unwritten = const {},
    this.isSubmitting = false,
    this.message,
    this.writeFailure,
  });

  final BusinessSyncsStatus status;
  final List<SyncRequest> requests;
  final List<Connection> connections;

  /// Active connections with no contact saved on this device.
  final Set<int> unwritten;

  final bool isSubmitting;
  final String? message;

  /// A connection that opened but whose contact did not get written. The
  /// merchant has been charged by then, so this is named rather than hidden.
  final String? writeFailure;

  List<SyncRequest> get awaitingYou =>
      requests.where((request) => request.awaitingYou).toList(growable: false);

  List<SyncRequest> get sent =>
      requests.where((request) => !request.awaitingYou).toList(growable: false);

  List<Connection> get active =>
      connections.where((c) => c.isActive).toList(growable: false);

  bool get isLoading => status == BusinessSyncsStatus.loading;

  bool get hasLoaded => status == BusinessSyncsStatus.ready;

  BusinessSyncsState copyWith({
    BusinessSyncsStatus? status,
    List<SyncRequest>? requests,
    List<Connection>? connections,
    Set<int>? unwritten,
    bool? isSubmitting,
    String? message,
    String? writeFailure,
  }) =>
      BusinessSyncsState(
        status: status ?? this.status,
        requests: requests ?? this.requests,
        connections: connections ?? this.connections,
        unwritten: unwritten ?? this.unwritten,
        isSubmitting: isSubmitting ?? this.isSubmitting,
        message: message,
        writeFailure: writeFailure,
      );

  @override
  List<Object?> get props => [
        status,
        requests,
        connections,
        unwritten,
        isSubmitting,
        message,
        writeFailure,
      ];
}

/// The merchant's side of syncing.
///
/// Mirrors the customer's flow with the money reversed, and the same order is
/// non-negotiable: **accept first, write second**. The merchant is charged
/// ₦36 at acceptance and receives the customer's number in that same response.
/// Writing it to the device is the thing they actually paid for, so a write
/// that fails is reported as a failed write rather than folded into success.
class BusinessSyncsBloc extends Bloc<BusinessSyncsEvent, BusinessSyncsState> {
  BusinessSyncsBloc({
    required BusinessRepository business,
    required DeviceContacts contacts,
  })  : _business = business,
        _contacts = contacts,
        super(const BusinessSyncsState()) {
    on<BusinessSyncsRequested>(_onRequested);
    on<BusinessSyncAccepted>(_onAccepted);
    on<BusinessSyncDeclined>(_onDeclined);
    on<BusinessConnectionRemoved>(_onRemoved);
    on<BusinessConnectionFlagged>(_onFlagged);
    on<BusinessContactWriteRetried>(_onWriteRetried);
  }

  final BusinessRepository _business;
  final DeviceContacts _contacts;

  Future<void> _onRequested(
    BusinessSyncsRequested event,
    Emitter<BusinessSyncsState> emit,
  ) async {
    if (!event.silent) {
      emit(state.copyWith(status: BusinessSyncsStatus.loading));
    }

    try {
      final results = await Future.wait([
        _business.requests(),
        _business.connections(),
      ]);

      final requests = results[0] as List<SyncRequest>;
      final connections = results[1] as List<Connection>;

      emit(state.copyWith(
        status: BusinessSyncsStatus.ready,
        requests: requests,
        connections: connections,
        unwritten: await _unwritten(connections),
      ));
    } on ApiException catch (error) {
      emit(state.copyWith(
        status: state.hasLoaded
            ? BusinessSyncsStatus.ready
            : BusinessSyncsStatus.failed,
        message: friendlyError(error),
      ));
    }
  }

  Future<Set<int>> _unwritten(List<Connection> connections) async {
    try {
      final written = await _contacts.writtenConnectionIds();

      return connections
          .where((c) => c.isActive && !written.contains(c.id))
          .map((c) => c.id)
          .toSet();
    } on Exception {
      // Not knowing is not a reason to nag, and the write is idempotent
      // either way.
      return const {};
    }
  }

  Future<void> _onAccepted(
    BusinessSyncAccepted event,
    Emitter<BusinessSyncsState> emit,
  ) async {
    emit(state.copyWith(isSubmitting: true));

    try {
      final connection = await _business.accept(event.requestId);

      emit(state.copyWith(
        isSubmitting: false,
        requests: state.requests
            .where((request) => request.id != event.requestId)
            .toList(growable: false),
        connections: [connection, ...state.connections],
      ));

      await _write(emit, connection);
    } on ApiException catch (error) {
      emit(state.copyWith(
        isSubmitting: false,
        message: switch (error) {
          InsufficientFundsException(:final available, :final required_) =>
            'Accepting costs ${required_.formatGrouped()} and your balance is '
                '${available.formatGrouped()}. Top up to accept.',
          ConflictException(:final code, :final message) => switch (code) {
              'already_answered' =>
                'That request has already been answered.',
              'already_connected' =>
                'You are already synced with this customer.',
              _ => message,
            },
          NetworkException() => 'No connection. Nothing has been charged.',
          _ => friendlyError(error),
        },
      ));
    }
  }

  /// The contact write, on its own.
  ///
  /// Reached after a refused permission and from the Syncs list, where a
  /// connection that opened while the app was closed shows up as unwritten.
  Future<void> _onWriteRetried(
    BusinessContactWriteRetried event,
    Emitter<BusinessSyncsState> emit,
  ) async {
    final connection = state.connections
        .where((c) => c.id == event.connectionId)
        .firstOrNull;

    if (connection == null) return;

    await _write(emit, connection);
  }

  Future<void> _write(
    Emitter<BusinessSyncsState> emit,
    Connection connection,
  ) async {
    try {
      await _contacts.write(connection);

      emit(state.copyWith(
        unwritten: state.unwritten.difference({connection.id}),
      ));
    } on ContactWriteException catch (error) {
      // The connection is real and the ₦36 is spent by now, so this cannot
      // roll back — but calling it success would leave a merchant paying for
      // a contact that is not on their phone.
      emit(state.copyWith(
        unwritten: {...state.unwritten, connection.id},
        writeFailure: error.message,
      ));
    }
  }

  Future<void> _onDeclined(
    BusinessSyncDeclined event,
    Emitter<BusinessSyncsState> emit,
  ) async {
    try {
      await _business.decline(event.requestId);

      emit(state.copyWith(
        requests: state.requests
            .where((request) => request.id != event.requestId)
            .toList(growable: false),
      ));
    } on ApiException catch (error) {
      emit(state.copyWith(message: friendlyError(error)));
      add(const BusinessSyncsRequested(silent: true));
    }
  }

  Future<void> _onRemoved(
    BusinessConnectionRemoved event,
    Emitter<BusinessSyncsState> emit,
  ) async {
    try {
      final broken = await _business.remove(event.connectionId);

      emit(state.copyWith(
        connections: [
          for (final connection in state.connections)
            if (connection.id == broken.id) broken else connection,
        ],
        // Said out loud, because a merchant might reasonably expect a refund:
        // dropping a connection inside the window does not claw the money
        // back, or a business could take a contact and un-pay for it.
        message: 'Removed. The reward already opened for this customer stands.',
      ));
    } on ApiException catch (error) {
      emit(state.copyWith(message: friendlyError(error)));
      add(const BusinessSyncsRequested(silent: true));
    }
  }

  Future<void> _onFlagged(
    BusinessConnectionFlagged event,
    Emitter<BusinessSyncsState> emit,
  ) async {
    try {
      await _business.flag(
        event.connectionId,
        reason: event.reason,
        detail: event.detail,
      );

      emit(state.copyWith(message: 'Reported. Our team will review it.'));
    } on ApiException catch (error) {
      emit(state.copyWith(message: friendlyError(error)));
    }
  }
}
