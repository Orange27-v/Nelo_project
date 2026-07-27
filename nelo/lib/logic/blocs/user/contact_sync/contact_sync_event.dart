import 'package:equatable/equatable.dart';

abstract class ContactSyncEvent extends Equatable {
  const ContactSyncEvent();

  @override
  List<Object?> get props => [];
}

/// Triggers background contact synchronization for a business or contact
class StartContactSync extends ContactSyncEvent {
  final Map<String, dynamic> businessData;

  const StartContactSync(this.businessData);

  @override
  List<Object?> get props => [businessData];
}

/// Resets contact sync state back to initial
class ResetContactSync extends ContactSyncEvent {
  const ResetContactSync();
}
