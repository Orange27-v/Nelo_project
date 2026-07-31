import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:nelo/data/api_exception.dart';
import 'package:nelo/data/friendly_error.dart';
import 'package:nelo/data/repositories/sync_repository.dart';
import 'package:nelo/services/device_contacts.dart';

import 'contact_sync_event.dart';
import 'contact_sync_state.dart';

export 'contact_sync_event.dart';
export 'contact_sync_state.dart';

/// The sync mechanic.
///
/// Two paths through here, and they are not the same thing:
///
/// * [SyncRequested] — the customer asks a business. Nothing is charged, no
///   number moves, and it ends at "request sent".
/// * [SyncAccepted] — the customer accepts a merchant's ask. The server opens
///   the connection, holds the merchant's ₦36 and reserves the ₦25 reward in
///   one transaction, and returns the merchant's number. Only then is there a
///   contact to write.
///
/// The order matters and is not negotiable: **accept first, write second**. A
/// contact written before the server agreed would be a number disclosed
/// without a recorded disclosure, and a reward opened before a write would let
/// a customer earn without the merchant getting the one thing they paid for.
///
/// A failed write is reported as a failed write. The connection is real by
/// then and the reward is running, so this cannot roll back — but calling it
/// success would leave somebody paying ₦36 for a contact that is not on the
/// phone, which is the failure this product cannot have.
class ContactSyncBloc extends Bloc<ContactSyncEvent, ContactSyncState> {
  ContactSyncBloc({
    required SyncRepository syncs,
    required DeviceContacts contacts,
  })  : _syncs = syncs,
        _contacts = contacts,
        super(const ContactSyncState()) {
    on<SyncRequested>(_onRequested);
    on<SyncAccepted>(_onAccepted);
    on<ContactWriteRetried>(_onRetried);
    on<ContactSyncReset>((_, emit) => emit(const ContactSyncState()));
  }

  final SyncRepository _syncs;
  final DeviceContacts _contacts;

  Future<void> _onRequested(
    SyncRequested event,
    Emitter<ContactSyncState> emit,
  ) async {
    emit(ContactSyncState(
      stage: ContactSyncStage.submitting,
      businessName: event.businessName,
    ));

    try {
      await _syncs.requestSync(event.businessId);

      emit(state.copyWith(stage: ContactSyncStage.requested));
    } on ApiException catch (error) {
      emit(state.copyWith(
        stage: ContactSyncStage.failed,
        message: _readable(error),
      ));
    }
  }

  Future<void> _onAccepted(
    SyncAccepted event,
    Emitter<ContactSyncState> emit,
  ) async {
    emit(ContactSyncState(
      stage: ContactSyncStage.submitting,
      businessName: event.businessName,
    ));

    try {
      final connection = await _syncs.accept(event.requestId);

      emit(state.copyWith(
        stage: ContactSyncStage.writing,
        connection: connection,
      ));

      await _write(emit, connection.id);
    } on ApiException catch (error) {
      emit(state.copyWith(
        stage: ContactSyncStage.failed,
        message: _readable(error),
      ));
    }
  }

  /// The write, on its own.
  ///
  /// Reached after a refused permission, and after a merchant accepted while
  /// the app was closed. The connection already exists either way, so there is
  /// nothing to ask the server for — only the address book is outstanding.
  Future<void> _onRetried(
    ContactWriteRetried event,
    Emitter<ContactSyncState> emit,
  ) async {
    final connection = state.connection;

    if (connection == null) {
      emit(state.copyWith(
        stage: ContactSyncStage.failed,
        message: 'There is nothing left to save. Pull to refresh.',
      ));

      return;
    }

    emit(state.copyWith(stage: ContactSyncStage.writing));

    await _write(emit, connection.id);
  }

  Future<void> _write(Emitter<ContactSyncState> emit, int connectionId) async {
    final connection = state.connection;

    if (connection == null) return;

    try {
      await _contacts.write(connection);

      emit(state.copyWith(stage: ContactSyncStage.synced));
    } on ContactWriteException catch (error) {
      emit(state.copyWith(
        stage: ContactSyncStage.writeFailed,
        // The address book's own reason, which says whether it was refused
        // permission or the phone simply would not save it.
        message: error.message,
      ));
    }
  }

  /// The server's own message, because it is the one that knows why.
  ///
  /// `already_connected` and `already_answered` are the ordinary races — two
  /// taps, or a merchant who accepted a second before the customer did — and
  /// they read as information rather than as errors.
  String _readable(ApiException error) => switch (error) {
        ConflictException(:final code, :final message) => switch (code) {
            'already_connected' => 'You are already synced with this business.',
            'already_answered' => 'This request has already been answered.',
            'outside_chosen_categories' =>
              'This business is outside the categories you chose.',
            'business_suspended' =>
              'This business is not accepting syncs right now.',
            _ => message,
          },
        NetworkException() =>
          'No connection. Check your network and try again.',
        _ => friendlyError(error),
      };
}
