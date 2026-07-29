import 'package:equatable/equatable.dart';
import 'package:nelo/models/money.dart';

/// An unanswered ask.
///
/// There is deliberately no phone number on this model, because there is none
/// in the payload: numbers move when a request is accepted, not when it is
/// made. That is the difference between an ask and a connection.
///
/// One model serves both sides. The server sends the same shape with the
/// counterparty swapped — a business card to the customer, a lead to the
/// merchant — because the ask is symmetrical even though the money is not.
class SyncRequest extends Equatable {
  const SyncRequest({
    required this.id,
    required this.status,
    required this.initiator,
    required this.awaitingYou,
    required this.requestedAt,
    required this.counterparty,
    this.expiresAt,
    this.reward,
  });

  final int id;

  /// pending | accepted | declined | expired
  final String status;

  /// business | customer — who reached out first.
  final String initiator;

  /// Whether the ball is in this user's court.
  final bool awaitingYou;

  final DateTime requestedAt;
  final DateTime? expiresAt;

  /// The other side, whichever side is asking.
  final SyncParty counterparty;

  /// What accepting would open, or null when this sync earns nothing. Only
  /// ever the customer's — a merchant pays, so this is never their number.
  final Money? reward;

  bool get isPending => status == 'pending';

  bool get fromBusiness => initiator == 'business';

  /// Requests lapse at 14 days. Showing the countdown is what stops a screen
  /// full of asks nobody remembers receiving.
  int? get daysLeft {
    final expires = expiresAt;
    if (expires == null) return null;

    final days = expires.difference(DateTime.now()).inDays;

    return days < 0 ? 0 : days;
  }

  factory SyncRequest.fromJson(Map<String, dynamic> json) {
    final reward = json['reward_kobo'];

    return SyncRequest(
      id: json['id'] as int,
      status: json['status'] as String? ?? 'pending',
      initiator: json['initiator'] as String? ?? 'business',
      awaitingYou: json['awaiting_you'] as bool? ?? false,
      requestedAt: DateTime.parse(json['requested_at'].toString()),
      expiresAt: json['expires_at'] == null
          ? null
          : DateTime.tryParse(json['expires_at'].toString()),
      counterparty: SyncParty.fromJson(
        (json['counterparty'] as Map?)?.cast<String, dynamic>() ?? const {},
      ),
      reward: reward == null ? null : Money.fromKobo(reward as int),
    );
  }

  /// The untyped shape [SyncCard] still reads.
  Map<String, dynamic> toCardData() => {
        ...counterparty.toCardData(),
        'requestId': id,
        'initiator': initiator,
        if (reward != null) 'rewardKobo': reward!.kobo,
      };

  @override
  List<Object?> get props => [id, status, awaitingYou];
}

/// Whoever is on the other end of an ask.
///
/// A business card and a lead differ in what they mean but not in what a
/// request card renders, and neither carries a phone number — so one type
/// covers both without weakening either.
class SyncParty extends Equatable {
  const SyncParty({
    required this.id,
    required this.name,
    this.category,
    this.city,
    this.state,
    this.isVerified = false,
    this.interests = const [],
  });

  final int id;
  final String name;

  /// The merchant's own category. Null for a customer, who has interests
  /// rather than a trade.
  final String? category;

  final String? city;
  final String? state;

  /// Merchant-only. A customer is never "verified" — there is nothing to
  /// verify and implying otherwise would rank people.
  final bool isVerified;

  /// Customer-only: the categories they chose, which is the consent boundary
  /// a merchant had to be inside to reach them.
  final List<String> interests;

  String get location => [city, state].whereType<String>().join(', ');

  /// What to show under the name. A merchant's trade, or a customer's first
  /// chosen category.
  String get subtitle =>
      category ?? (interests.isEmpty ? 'N/A' : interests.first);

  factory SyncParty.fromJson(Map<String, dynamic> json) => SyncParty(
        id: json['id'] as int? ?? 0,
        name: json['name'] as String? ?? '',
        category: json['category'] as String?,
        city: json['city'] as String?,
        state: json['state'] as String?,
        isVerified: json['is_verified'] as bool? ?? false,
        interests: (json['interests'] as List?)
                ?.map((interest) => interest.toString())
                .toList(growable: false) ??
            const [],
      );

  Map<String, dynamic> toCardData() => {
        'id': id,
        'name': name,
        'category': subtitle,
        'location': location,
        'isVerified': isVerified,
      };

  @override
  List<Object?> get props => [id, name, category, isVerified];
}
