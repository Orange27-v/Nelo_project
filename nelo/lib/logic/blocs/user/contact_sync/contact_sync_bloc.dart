import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:permission_handler/permission_handler.dart';
import 'contact_sync_event.dart';
import 'contact_sync_state.dart';

export 'contact_sync_event.dart';
export 'contact_sync_state.dart';

/// BLoC that manages background contact sync and OS permissions under the hood.
class ContactSyncBloc extends Bloc<ContactSyncEvent, ContactSyncState> {
  ContactSyncBloc() : super(const ContactSyncInitial()) {
    on<StartContactSync>(_onStartContactSync);
    on<ResetContactSync>(_onResetContactSync);
  }

  Future<void> _onStartContactSync(
    StartContactSync event,
    Emitter<ContactSyncState> emit,
  ) async {
    final businessName = event.businessData['name']?.toString() ?? 'Business';

    try {
      emit(const ContactSyncPermissionRequesting());

      // Check contact runtime permissions
      PermissionStatus status = await Permission.contacts.status;
      if (!status.isGranted) {
        status = await Permission.contacts.request();
      }

      if (status.isPermanentlyDenied) {
        emit(const ContactSyncFailure(
          message: 'Contact permission is permanently denied. Please enable it in Settings.',
        ));
        return;
      }

      if (!status.isGranted) {
        emit(const ContactSyncFailure(
          message: 'Contact permission is required to sync.',
        ));
        return;
      }

      // Permission granted: perform under-the-hood device sync
      emit(ContactSyncInProgress(businessName: businessName));

      // Simulate under-the-hood contact sync processing
      await Future.delayed(const Duration(seconds: 2));

      emit(ContactSyncSuccess(businessName: businessName));
    } catch (e) {
      emit(ContactSyncFailure(
        message: 'Failed to sync contacts: ${e.toString()}',
      ));
    }
  }

  void _onResetContactSync(
    ResetContactSync event,
    Emitter<ContactSyncState> emit,
  ) {
    emit(const ContactSyncInitial());
  }
}
