import 'package:equatable/equatable.dart';

abstract class ContactSyncEvent extends Equatable {
  const ContactSyncEvent();

  @override
  List<Object?> get props => [];
}

/// The customer reaching out to a business from Discover or a story.
///
/// Ends at "request sent", not at "synced": nothing is exchanged until the
/// merchant accepts.
class SyncRequested extends ContactSyncEvent {
  const SyncRequested({required this.businessId, required this.businessName});

  final int businessId;
  final String businessName;

  @override
  List<Object?> get props => [businessId, businessName];
}

/// The customer accepting a merchant's request.
///
/// This is the one that ends in a contact on the phone.
class SyncAccepted extends ContactSyncEvent {
  const SyncAccepted({required this.requestId, required this.businessName});

  final int requestId;
  final String businessName;

  @override
  List<Object?> get props => [requestId, businessName];
}

/// Write the contact for a connection that already exists on the server.
///
/// Used when the merchant accepted while the app was closed, and by the retry
/// on a failed write — the connection and the reward are already open, so the
/// only outstanding work is the address book.
class ContactWriteRetried extends ContactSyncEvent {
  const ContactWriteRetried();
}

class ContactSyncReset extends ContactSyncEvent {
  const ContactSyncReset();
}
