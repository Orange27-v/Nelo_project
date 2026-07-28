import 'package:flutter_contacts/flutter_contacts.dart';
import 'package:nelo/models/connection.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Why a contact could not be written.
enum ContactWriteFailure {
  /// The person said no this time. Asking again later is fine.
  denied,

  /// The address book itself refused — storage, a managed profile, an OEM
  /// permission model that reports granted and then does nothing.
  failed,
}

/// A contact write that did not happen.
///
/// Thrown rather than returned as a flag, so a caller cannot carry on by
/// accident: a sync that reports success without a contact on the device is
/// the one failure mode this product cannot have.
class ContactWriteException implements Exception {
  const ContactWriteException(this.reason, this.message);

  final ContactWriteFailure reason;
  final String message;

  @override
  String toString() => 'ContactWriteException($reason)';
}

/// The device address book.
///
/// This is what a business is actually paying ₦36 for. A connection that
/// exists only in our database is worth nothing to either side — the merchant
/// wanted to be in the customer's phone, and the customer agreed to be in the
/// merchant's. Everything else in the app is bookkeeping around this write.
///
/// Nothing here uploads an address book. The permission is asked for in order
/// to add one entry, and the app has no feature that would justify reading the
/// rest — so it does not.
abstract interface class DeviceContacts {
  /// Ask for the permission, if it is not already held.
  ///
  /// Returns whether the app may now write. Does not throw: refusing is an
  /// ordinary answer, and the caller decides what refusing costs.
  Future<bool> requestPermission();

  /// Write the counterparty into the address book.
  ///
  /// Throws [ContactWriteException] if it does not land. Idempotent by
  /// [Connection.id]: a retry, or a reconciliation pass over the connections
  /// list, updates the entry we already created rather than duplicating it.
  Future<void> write(Connection connection);

  /// Which connection ids this device has already written.
  ///
  /// Reconciliation reads this to find connections the merchant accepted while
  /// the app was closed — there is no moment in that flow when the customer is
  /// looking at a modal, so the write has to be caught up later.
  Future<Set<int>> writtenConnectionIds();
}

class FlutterDeviceContacts implements DeviceContacts {
  const FlutterDeviceContacts();

  /// Maps our connection id to the address book's own id.
  ///
  /// Kept locally rather than rediscovered by scanning: matching on the phone
  /// number would rewrite an entry the person already had under their own
  /// name, and matching on a note is not portable — iOS gates contact notes
  /// behind an Apple-granted entitlement. This also keeps the write O(1)
  /// instead of a channel round trip per contact.
  static const _prefix = 'nelo.contact.';

  @override
  Future<bool> requestPermission() async {
    try {
      return await FlutterContacts.requestPermission(readonly: false);
    } on Exception {
      return false;
    }
  }

  @override
  Future<Set<int>> writtenConnectionIds() async {
    final prefs = await SharedPreferences.getInstance();

    return prefs
        .getKeys()
        .where((key) => key.startsWith(_prefix))
        .map((key) => int.tryParse(key.substring(_prefix.length)))
        .whereType<int>()
        .toSet();
  }

  @override
  Future<void> write(Connection connection) async {
    final counterparty = connection.counterparty;

    if (counterparty.phone.isEmpty) {
      throw const ContactWriteException(
        ContactWriteFailure.failed,
        'No number came back for this connection. Pull to refresh and try '
        'again.',
      );
    }

    if (!await requestPermission()) {
      throw const ContactWriteException(
        ContactWriteFailure.denied,
        'Nelo needs permission to save this contact to your phone.',
      );
    }

    try {
      final prefs = await SharedPreferences.getInstance();
      final key = '$_prefix${connection.id}';

      final existingId = prefs.getString(key);

      final existing = existingId == null
          ? null
          : await FlutterContacts.getContact(existingId, withPhoto: false);

      final contact = existing ?? Contact();

      contact.name.first = counterparty.name;
      contact.phones = [Phone(counterparty.phone, label: PhoneLabel.mobile)];

      if (counterparty.category != null && counterparty.category!.isNotEmpty) {
        contact.organizations = [
          Organization(company: counterparty.category!),
        ];
      }

      // The entry the person deleted from their phone is theirs to delete.
      // Re-inserting is the right answer only because they just asked for it
      // again by re-syncing; a background pass would not do this.
      final saved = existing == null
          ? await contact.insert()
          : await contact.update();

      await prefs.setString(key, saved.id);
    } on Exception catch (error) {
      throw ContactWriteException(
        ContactWriteFailure.failed,
        'Your phone would not save the contact ($error).',
      );
    }
  }
}
