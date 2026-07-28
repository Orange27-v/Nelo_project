import 'package:equatable/equatable.dart';
import 'package:nelo/models/money.dart';

/// An established connection, and the only payload in the API that carries a
/// phone number.
///
/// The number is here because the app has to write it into the device address
/// book — that write is the product. It arrives once, at acceptance, and the
/// server has already recorded the disclosure. It is therefore never persisted
/// by the app beyond the write itself, and never logged.
class Connection extends Equatable {
  const Connection({
    required this.id,
    required this.status,
    required this.syncedAt,
    required this.counterparty,
    this.brokenAt,
    this.breakReason,
    this.reward,
  });

  final int id;

  /// active | broken
  final String status;

  final DateTime syncedAt;
  final DateTime? brokenAt;

  /// customer_unsynced | business_removed | flagged | account_closed
  final String? breakReason;

  final Counterparty counterparty;

  /// Null on a broken connection, or on one that never opened a reward.
  final ConnectionReward? reward;

  bool get isActive => status == 'active';

  factory Connection.fromJson(Map<String, dynamic> json) {
    final reward = json['reward'];

    return Connection(
      id: json['id'] as int,
      status: json['status'] as String? ?? 'active',
      syncedAt: DateTime.parse(json['synced_at'].toString()),
      brokenAt: json['broken_at'] == null
          ? null
          : DateTime.tryParse(json['broken_at'].toString()),
      breakReason: json['break_reason'] as String?,
      counterparty: Counterparty.fromJson(
        (json['counterparty'] as Map).cast<String, dynamic>(),
      ),
      reward: reward is Map
          ? ConnectionReward.fromJson(reward.cast<String, dynamic>())
          : null,
    );
  }

  /// The untyped shape [SyncCard] still reads. Note the absence of `phone`:
  /// a number that has been written to the address book has no business
  /// travelling on to a widget that only renders a name.
  Map<String, dynamic> toCardData() => {
        'id': counterparty.id,
        'connectionId': id,
        'name': counterparty.name,
        'category': counterparty.category ?? 'N/A',
        'location': counterparty.city ?? '',
        'isVerified': counterparty.isVerified,
        'isFlagged': false,
        if (reward != null) 'rewardKobo': reward!.amount.kobo,
        if (reward != null) 'rewardStatus': reward!.status,
      };

  @override
  List<Object?> get props => [id, status, brokenAt];
}

/// The other party. A business on the customer's screens, a customer on the
/// merchant's — the shape is shared because the disclosure is symmetrical.
class Counterparty extends Equatable {
  const Counterparty({
    required this.kind,
    required this.id,
    required this.name,
    required this.phone,
    this.category,
    this.city,
    this.isVerified = false,
  });

  /// business | customer
  final String kind;

  final int id;
  final String name;

  /// Disclosed once, at acceptance. Write it and let it go.
  final String phone;

  final String? category;
  final String? city;
  final bool isVerified;

  factory Counterparty.fromJson(Map<String, dynamic> json) => Counterparty(
        kind: json['kind'] as String? ?? 'business',
        id: json['id'] as int,
        name: json['name'] as String? ?? '',
        phone: json['phone'] as String? ?? '',
        category: json['category'] as String?,
        city: json['city'] as String?,
        isVerified: json['is_verified'] as bool? ?? false,
      );

  @override
  List<Object?> get props => [kind, id, name];

  /// Never let a number reach a log line or a crash report.
  @override
  String toString() => 'Counterparty($kind:$id, $name)';
}

class ConnectionReward extends Equatable {
  const ConnectionReward({
    required this.status,
    required this.amount,
    required this.clearsAt,
    required this.daysRemaining,
  });

  /// pending | cleared | forfeited
  final String status;
  final Money amount;
  final DateTime clearsAt;
  final int daysRemaining;

  bool get isPending => status == 'pending';

  factory ConnectionReward.fromJson(Map<String, dynamic> json) =>
      ConnectionReward(
        status: json['status'] as String? ?? 'pending',
        amount: Money.fromKobo(json['amount_kobo'] as int? ?? 0),
        clearsAt: DateTime.parse(json['clears_at'].toString()),
        daysRemaining: json['days_remaining'] as int? ?? 0,
      );

  @override
  List<Object?> get props => [status, amount, clearsAt];
}

/// What unsyncing would cost, straight from the server, so the warning and
/// the consequence cannot disagree (R6).
class UnsyncPreview extends Equatable {
  const UnsyncPreview({
    required this.forfeitsReward,
    required this.amount,
    required this.daysRemaining,
  });

  final bool forfeitsReward;
  final Money amount;
  final int daysRemaining;

  factory UnsyncPreview.fromJson(Map<String, dynamic> json) => UnsyncPreview(
        forfeitsReward: json['forfeits_reward'] as bool? ?? false,
        amount: Money.fromKobo(json['amount_kobo'] as int? ?? 0),
        daysRemaining: json['days_remaining'] as int? ?? 0,
      );

  @override
  List<Object?> get props => [forfeitsReward, amount, daysRemaining];
}
