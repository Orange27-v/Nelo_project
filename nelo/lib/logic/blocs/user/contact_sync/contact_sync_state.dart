import 'package:equatable/equatable.dart';

abstract class ContactSyncState extends Equatable {
  const ContactSyncState();

  @override
  List<Object?> get props => [];
}

/// Initial idle state
class ContactSyncInitial extends ContactSyncState {
  const ContactSyncInitial();
}

/// Requesting system contact permission
class ContactSyncPermissionRequesting extends ContactSyncState {
  const ContactSyncPermissionRequesting();
}

/// Performing under-the-hood contact sync
class ContactSyncInProgress extends ContactSyncState {
  final String businessName;

  const ContactSyncInProgress({required this.businessName});

  @override
  List<Object?> get props => [businessName];
}

/// Contact sync completed successfully
class ContactSyncSuccess extends ContactSyncState {
  final String businessName;

  const ContactSyncSuccess({required this.businessName});

  @override
  List<Object?> get props => [businessName];
}

/// Contact sync failed or permission denied
class ContactSyncFailure extends ContactSyncState {
  final String message;

  const ContactSyncFailure({required this.message});

  @override
  List<Object?> get props => [message];
}
