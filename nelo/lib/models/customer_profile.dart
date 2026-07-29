import 'package:equatable/equatable.dart';
import 'package:nelo/models/money.dart';

/// What the profile screen shows beyond the session payload.
///
/// The activity figures are money arithmetic and therefore the server's. The
/// consent record and the disclosure count are the honest answer to "what did
/// I agree to, and who has my number?" — questions NDPA gives a person the
/// right to ask, and which the app must be able to answer without support
/// looking it up.
class CustomerProfile extends Equatable {
  const CustomerProfile({
    required this.totalSyncs,
    required this.activeSyncs,
    required this.totalEarned,
    required this.pendingSyncs,
    required this.pending,
    required this.disclosures,
    this.consent,
  });

  final int totalSyncs;
  final int activeSyncs;

  /// Cleared only. Pending money is not earned yet — it becomes theirs if the
  /// connection holds — and adding it here would count it twice on the day it
  /// clears.
  final Money totalEarned;

  final int pendingSyncs;
  final Money pending;

  /// How many businesses this account's number has been released to.
  final int disclosures;

  /// Null when nothing has been accepted, or when consent was withdrawn.
  final ConsentRecord? consent;

  factory CustomerProfile.fromJson(Map<String, dynamic> json) {
    final activity =
        (json['activity'] as Map?)?.cast<String, dynamic>() ?? const {};
    final consent = json['consent'];

    return CustomerProfile(
      totalSyncs: activity['total_syncs'] as int? ?? 0,
      activeSyncs: activity['active_syncs'] as int? ?? 0,
      totalEarned: Money.fromKobo(activity['total_earned_kobo'] as int? ?? 0),
      pendingSyncs: activity['pending_syncs'] as int? ?? 0,
      pending: Money.fromKobo(activity['pending_kobo'] as int? ?? 0),
      disclosures: json['disclosures'] as int? ?? 0,
      consent: consent is Map
          ? ConsentRecord.fromJson(consent.cast<String, dynamic>())
          : null,
    );
  }

  static const empty = CustomerProfile(
    totalSyncs: 0,
    activeSyncs: 0,
    totalEarned: Money.zero,
    pendingSyncs: 0,
    pending: Money.zero,
    disclosures: 0,
  );

  @override
  List<Object?> get props => [
        totalSyncs,
        activeSyncs,
        totalEarned,
        pendingSyncs,
        pending,
        disclosures,
        consent,
      ];
}

/// One recorded acceptance of the earning terms.
class ConsentRecord extends Equatable {
  const ConsentRecord({
    required this.documentId,
    required this.version,
    required this.acceptedAt,
    required this.isCurrent,
  });

  final String documentId;
  final String version;
  final DateTime acceptedAt;

  /// Whether the terms have moved since. Comes from the server rather than a
  /// comparison against a constant shipped in the app, so new terms take
  /// effect without waiting for a release.
  final bool isCurrent;

  factory ConsentRecord.fromJson(Map<String, dynamic> json) => ConsentRecord(
        documentId: json['document_id'] as String? ?? 'terms',
        version: json['version'] as String? ?? '',
        acceptedAt: DateTime.parse(json['accepted_at'].toString()),
        isCurrent: json['is_current'] as bool? ?? false,
      );

  @override
  List<Object?> get props => [documentId, version, acceptedAt, isCurrent];
}
