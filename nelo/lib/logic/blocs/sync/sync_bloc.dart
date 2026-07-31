import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:nelo/data/api_exception.dart';
import 'package:nelo/data/friendly_error.dart';
import 'package:nelo/data/repositories/sync_repository.dart';
import 'package:nelo/models/connection.dart';
import 'package:nelo/models/sync_request.dart';
import 'package:nelo/services/device_contacts.dart';

sealed class SyncEvent extends Equatable {
  const SyncEvent();

  @override
  List<Object?> get props => [];
}

class SyncsRequested extends SyncEvent {
  const SyncsRequested({this.silent = false});

  /// Keep what is on screen while refetching, for pull-to-refresh and resume.
  final bool silent;

  @override
  List<Object?> get props => [silent];
}

/// Turn down a merchant's ask. Nothing is charged and nothing is disclosed.
class SyncDeclined extends SyncEvent {
  const SyncDeclined(this.requestId);

  final int requestId;

  @override
  List<Object?> get props => [requestId];
}

/// Break a connection. Forfeits a pending reward — the preview said so.
class ConnectionUnsynced extends SyncEvent {
  const ConnectionUnsynced(this.connectionId);

  final int connectionId;

  @override
  List<Object?> get props => [connectionId];
}

class ConnectionFlagged extends SyncEvent {
  const ConnectionFlagged({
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

enum SyncStatus { initial, loading, ready, failed }

class SyncState extends Equatable {
  const SyncState({
    this.status = SyncStatus.initial,
    this.requests = const [],
    this.connections = const [],
    this.message,
    this.unwritten = const [],
  });

  final SyncStatus status;
  final List<SyncRequest> requests;
  final List<Connection> connections;
  final String? message;

  /// Active connections with no contact on this device.
  ///
  /// A merchant who accepted while the app was closed produces exactly this:
  /// the connection is open and the reward is running, but the address book
  /// has not caught up. Surfaced rather than fixed silently, because writing
  /// to somebody's contacts without them watching is not a thing to do
  /// quietly.
  final List<Connection> unwritten;

  /// Asks waiting on the customer. The badge counts these, not ones they sent.
  List<SyncRequest> get awaitingYou =>
      requests.where((request) => request.awaitingYou).toList(growable: false);

  List<SyncRequest> get sent =>
      requests.where((request) => !request.awaitingYou).toList(growable: false);

  List<Connection> get active =>
      connections.where((c) => c.isActive).toList(growable: false);

  bool get isLoading => status == SyncStatus.loading;

  bool get hasLoaded => status == SyncStatus.ready || connections.isNotEmpty;

  SyncState copyWith({
    SyncStatus? status,
    List<SyncRequest>? requests,
    List<Connection>? connections,
    String? message,
    List<Connection>? unwritten,
  }) =>
      SyncState(
        status: status ?? this.status,
        requests: requests ?? this.requests,
        connections: connections ?? this.connections,
        message: message,
        unwritten: unwritten ?? this.unwritten,
      );

  @override
  List<Object?> get props =>
      [status, requests, connections, message, unwritten];
}

/// The Syncs tab: what has been asked, and what is standing.
///
/// Both lists load together because the screen shows them together, and a
/// customer reading "3 requests" on one tab while the other says something
/// else would be reading two different moments in time.
class SyncBloc extends Bloc<SyncEvent, SyncState> {
  SyncBloc({required SyncRepository syncs, required DeviceContacts contacts})
      : _syncs = syncs,
        _contacts = contacts,
        super(const SyncState()) {
    on<SyncsRequested>(_onRequested);
    on<SyncDeclined>(_onDeclined);
    on<ConnectionUnsynced>(_onUnsynced);
    on<ConnectionFlagged>(_onFlagged);
  }

  final SyncRepository _syncs;
  final DeviceContacts _contacts;

  Future<void> _onRequested(
    SyncsRequested event,
    Emitter<SyncState> emit,
  ) async {
    if (!event.silent) emit(state.copyWith(status: SyncStatus.loading));

    try {
      final results = await Future.wait([
        _syncs.requests(),
        _syncs.connections(),
      ]);

      final requests = results[0] as List<SyncRequest>;
      final connections = results[1] as List<Connection>;

      emit(state.copyWith(
        status: SyncStatus.ready,
        requests: requests,
        connections: connections,
        unwritten: await _unwritten(connections),
      ));
    } on ApiException catch (error) {
      emit(state.copyWith(
        // A failed refresh keeps what is already on screen. A first load with
        // nothing to keep is the only one that gets an error page.
        status: state.hasLoaded ? SyncStatus.ready : SyncStatus.failed,
        message: friendlyError(error),
      ));
    }
  }

  /// Which active connections this device has never written a contact for.
  ///
  /// Cheap — a set of ids from local storage, no address book scan.
  Future<List<Connection>> _unwritten(List<Connection> connections) async {
    try {
      final written = await _contacts.writtenConnectionIds();

      return connections
          .where((c) => c.isActive && !written.contains(c.id))
          .toList(growable: false);
    } on Exception {
      // Not knowing is not a reason to nag. The list is a prompt, not a
      // guarantee, and the write itself is idempotent either way.
      return const [];
    }
  }

  Future<void> _onDeclined(SyncDeclined event, Emitter<SyncState> emit) async {
    try {
      await _syncs.decline(event.requestId);

      emit(state.copyWith(
        requests: state.requests
            .where((request) => request.id != event.requestId)
            .toList(growable: false),
      ));
    } on ApiException catch (error) {
      emit(state.copyWith(message: friendlyError(error)));
      add(const SyncsRequested(silent: true));
    }
  }

  Future<void> _onUnsynced(
    ConnectionUnsynced event,
    Emitter<SyncState> emit,
  ) async {
    try {
      final broken = await _syncs.unsync(event.connectionId);

      emit(state.copyWith(
        connections: [
          for (final connection in state.connections)
            if (connection.id == broken.id) broken else connection,
        ],
      ));
    } on ApiException catch (error) {
      emit(state.copyWith(message: friendlyError(error)));
      add(const SyncsRequested(silent: true));
    }
  }

  Future<void> _onFlagged(
    ConnectionFlagged event,
    Emitter<SyncState> emit,
  ) async {
    try {
      await _syncs.flag(
        event.connectionId,
        reason: event.reason,
        detail: event.detail,
      );

      // Deliberately leaves the connection standing and the reward running.
      // An administrator decides, otherwise reporting becomes a refund button.
      emit(state.copyWith(
        message: 'Reported. Our team will review it.',
      ));
    } on ApiException catch (error) {
      emit(state.copyWith(message: friendlyError(error)));
    }
  }
}
