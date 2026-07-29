import 'package:equatable/equatable.dart';

sealed class UserEvent extends Equatable {
  const UserEvent();

  @override
  List<Object?> get props => [];
}

/// Load the profile screen: the session's own details plus the activity
/// totals, consent record and disclosure count the server holds.
class UserProfileRequested extends UserEvent {
  const UserProfileRequested({this.silent = false});

  final bool silent;

  @override
  List<Object?> get props => [silent];
}

/// Whether businesses may ask to sync at all.
///
/// Consent, not a preference: with this off the account disappears from every
/// lead search at once.
class SyncingToggled extends UserEvent {
  const SyncingToggled(this.enabled);

  final bool enabled;

  @override
  List<Object?> get props => [enabled];
}

/// Stop new rewards opening without unsyncing anybody.
class EarningsPauseToggled extends UserEvent {
  const EarningsPauseToggled(this.paused);

  final bool paused;

  @override
  List<Object?> get props => [paused];
}

/// Edit the name, gender, date of birth or bio.
class UserDetailsSubmitted extends UserEvent {
  const UserDetailsSubmitted({this.name, this.gender, this.dob, this.bio});

  final String? name;
  final String? gender;
  final DateTime? dob;
  final String? bio;

  @override
  List<Object?> get props => [name, gender, dob, bio];
}

/// Replace the categories a customer will hear from.
///
/// A replacement, not an addition: removing a category has to actually remove
/// the reach it granted.
class UserInterestsSubmitted extends UserEvent {
  const UserInterestsSubmitted(this.slugs);

  final List<String> slugs;

  @override
  List<Object?> get props => [slugs];
}

class UserLocationSubmitted extends UserEvent {
  const UserLocationSubmitted({required this.state, required this.lga});

  final String state;
  final String lga;

  @override
  List<Object?> get props => [state, lga];
}

/// Erase the account. The server anonymises rather than deletes.
class AccountDeletionRequested extends UserEvent {
  const AccountDeletionRequested();
}

class UserMessageCleared extends UserEvent {
  const UserMessageCleared();
}
