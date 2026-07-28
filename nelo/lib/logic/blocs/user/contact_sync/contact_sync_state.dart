import 'package:equatable/equatable.dart';
import 'package:nelo/models/connection.dart';

enum ContactSyncStage {
  idle,

  /// Talking to the server — asking, or accepting.
  submitting,

  /// The permission sheet is up, or the address book is being written.
  writing,

  /// An ask went out. Nothing is exchanged and nothing is owed yet.
  requested,

  /// Accepted, and the contact is on the phone. Only this one has earned the
  /// word "synced".
  synced,

  /// The connection is open and the reward is running, but the contact did
  /// not get written. Recoverable, and it must not be dressed up as success.
  writeFailed,

  failed,
}

class ContactSyncState extends Equatable {
  const ContactSyncState({
    this.stage = ContactSyncStage.idle,
    this.businessName = '',
    this.message,
    this.connection,
  });

  final ContactSyncStage stage;
  final String businessName;

  /// The server's own words when something went wrong, or ours when the
  /// address book refused.
  final String? message;

  /// Present once accepted. Held only long enough to write the contact and
  /// refresh the list.
  final Connection? connection;

  bool get isBusy =>
      stage == ContactSyncStage.submitting || stage == ContactSyncStage.writing;

  bool get isDone =>
      stage == ContactSyncStage.synced || stage == ContactSyncStage.requested;

  ContactSyncState copyWith({
    ContactSyncStage? stage,
    String? businessName,
    String? message,
    Connection? connection,
  }) =>
      ContactSyncState(
        stage: stage ?? this.stage,
        businessName: businessName ?? this.businessName,
        message: message,
        connection: connection ?? this.connection,
      );

  @override
  List<Object?> get props => [stage, businessName, message, connection];
}
