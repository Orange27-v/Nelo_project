import 'package:flutter_contacts/flutter_contacts.dart';
import 'package:nelo/models/connection.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Why a contact could not be written.
enum ContactWriteFailure {
  /// The person said no this time. Asking again is fine.
  denied,

  /// The person said never, or the device forbids it. Only Settings can undo
  /// that, so the app has to send them there rather than re-prompt into a wall.
  deniedForever,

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

  bool get needsSettings => reason == ContactWriteFailure.deniedForever;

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
/// Nothing here reads an address book, and nothing uploads one. The permission
/// is asked for in order to add one entry; the app has no feature that would
/// justify enumerating the rest, so it does not — which is also why the
/// permission requested is [PermissionType.readWrite] only where a platform
/// needs read to update its own row, and never to browse.
abstract interface class DeviceContacts {
  /// Ask for the permission, if it is not already held.
  ///
  /// Returns whether the app may now write. Does not throw: refusing is an
  /// ordinary answer, and the caller decides what refusing costs.
  Future<bool> requestPermission();

  /// Send the person to the OS settings page, for when they refused for good.
  Future<void> openSettings();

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
  /// behind an Apple-granted entitlement. It also keeps the write O(1) rather
  /// than a channel round trip per contact in the book.
  static const _prefix = 'nelo.contact.';

  /// Enough to find and update our own entry, and nothing more.
  static const _ourFields = {
    ContactProperty.name,
    ContactProperty.phone,
    ContactProperty.organization,
  };

  @override
  Future<bool> requestPermission() async {
    try {
      return _granted(
        await FlutterContacts.permissions.request(PermissionType.readWrite),
      );
    } on Exception {
      return false;
    }
  }

  @override
  Future<void> openSettings() => FlutterContacts.permissions.openSettings();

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

    await _assertPermitted();

    try {
      final prefs = await SharedPreferences.getInstance();
      final key = '$_prefix${connection.id}';

      final existing = await _existing(prefs.getString(key));

      final phones = [Phone(number: counterparty.phone)];
      final organizations = counterparty.category?.isNotEmpty ?? false
          ? [Organization(name: counterparty.category)]
          : const <Organization>[];

      if (existing == null) {
        final id = await FlutterContacts.create(
          Contact(
            name: Name(first: counterparty.name),
            phones: phones,
            organizations: organizations,
          ),
        );

        await prefs.setString(key, id);
      } else {
        await FlutterContacts.update(
          existing.copyWith(
            name: Name(first: counterparty.name),
            phones: phones,
            organizations: organizations,
          ),
        );
      }
    } on ContactWriteException {
      rethrow;
    } on Exception catch (error) {
      throw ContactWriteException(
        ContactWriteFailure.failed,
        'Your phone would not save the contact ($error).',
      );
    }
  }

  /// The entry we created last time, if it is still there.
  ///
  /// A null result means the person deleted it, and re-creating is the right
  /// answer only because they have just asked for this contact again. Nothing
  /// here runs unprompted.
  Future<Contact?> _existing(String? id) async {
    if (id == null) return null;

    try {
      return await FlutterContacts.get(id, properties: _ourFields);
    } on Exception {
      return null;
    }
  }

  Future<void> _assertPermitted() async {
    final PermissionStatus status;

    try {
      status = await FlutterContacts.permissions.request(
        PermissionType.readWrite,
      );
    } on Exception catch (error) {
      throw ContactWriteException(
        ContactWriteFailure.failed,
        'Your phone would not answer the permission request ($error).',
      );
    }

    if (_granted(status)) return;

    throw switch (status) {
      PermissionStatus.permanentlyDenied || PermissionStatus.restricted =>
        const ContactWriteException(
          ContactWriteFailure.deniedForever,
          'Contacts access is turned off for Nelo. Turn it on in Settings to '
          'save this contact.',
        ),
      _ => const ContactWriteException(
          ContactWriteFailure.denied,
          'Nelo needs permission to save this contact to your phone.',
        ),
    };
  }

  /// Limited access — iOS 18's "selected contacts" — is enough. We only ever
  /// add our own entry, so a restricted view of theirs costs us nothing.
  static bool _granted(PermissionStatus status) =>
      status == PermissionStatus.granted ||
      status == PermissionStatus.limited;
}
