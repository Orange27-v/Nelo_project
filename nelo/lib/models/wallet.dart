import 'package:equatable/equatable.dart';
import 'package:nelo/models/money.dart';

/// The balance card.
///
/// [available] and [pending] are two different kinds of number and the app
/// must never add them for display. Available is money that is the customer's;
/// pending is money that will be theirs if the connection is still standing
/// when the window closes. Presenting a total invites somebody to plan around
/// money they can still lose.
class WalletSummary extends Equatable {
  const WalletSummary({
    required this.available,
    required this.pending,
    required this.lifetimeEarned,
    required this.minWithdrawal,
    required this.maxWithdrawal,
    required this.canWithdraw,
  });

  final Money available;
  final Money pending;
  final Money lifetimeEarned;

  final Money minWithdrawal;
  final Money maxWithdrawal;

  /// The server's own answer, not a comparison done here. Bounds move with
  /// config, and a button enabled by a stale constant is a rejected payout.
  final bool canWithdraw;

  factory WalletSummary.fromJson(Map<String, dynamic> json) {
    final withdrawal =
        (json['withdrawal'] as Map?)?.cast<String, dynamic>() ?? const {};

    return WalletSummary(
      available: Money.fromKobo(json['available_kobo'] as int? ?? 0),
      pending: Money.fromKobo(json['pending_kobo'] as int? ?? 0),
      lifetimeEarned: Money.fromKobo(json['lifetime_earned_kobo'] as int? ?? 0),
      minWithdrawal: Money.fromKobo(withdrawal['min_kobo'] as int? ?? 0),
      maxWithdrawal: Money.fromKobo(withdrawal['max_kobo'] as int? ?? 0),
      canWithdraw: withdrawal['can_withdraw'] as bool? ?? false,
    );
  }

  static const empty = WalletSummary(
    available: Money.zero,
    pending: Money.zero,
    lifetimeEarned: Money.zero,
    minWithdrawal: Money.zero,
    maxWithdrawal: Money.zero,
    canWithdraw: false,
  );

  @override
  List<Object?> get props => [available, pending, lifetimeEarned, canWithdraw];
}

/// A reward inside its clearance window.
///
/// Not a payment delay: the window is the condition. The reward is for a
/// connection that holds, so unsyncing before [clearsAt] forfeits it — which
/// is why [daysRemaining] comes from the server rather than being computed
/// against a device clock somebody can move.
class PendingReward extends Equatable {
  const PendingReward({
    required this.id,
    required this.business,
    required this.amount,
    required this.syncedAt,
    required this.clearsAt,
    required this.daysRemaining,
  });

  final int id;
  final String business;
  final Money amount;
  final DateTime syncedAt;
  final DateTime clearsAt;
  final int daysRemaining;

  factory PendingReward.fromJson(Map<String, dynamic> json) => PendingReward(
        id: json['id'] as int,
        business: json['business'] as String? ?? '',
        amount: Money.fromKobo(json['amount_kobo'] as int? ?? 0),
        syncedAt: DateTime.parse(json['synced_at'].toString()),
        clearsAt: DateTime.parse(json['clears_at'].toString()),
        daysRemaining: json['days_remaining'] as int? ?? 0,
      );

  @override
  List<Object?> get props => [id, business, amount, clearsAt];
}

/// One line of the statement, straight off the double-entry ledger.
///
/// [balanceAfter] is the ledger's own running total rather than something the
/// app accumulates, so a page of history cannot disagree with the balance card
/// above it.
class LedgerTransaction extends Equatable {
  const LedgerTransaction({
    required this.id,
    required this.type,
    required this.isCredit,
    required this.amount,
    required this.balanceAfter,
    required this.occurredAt,
  });

  final int id;

  /// reward_cleared | payout | payout_reversed | …
  final String type;

  final bool isCredit;
  final Money amount;
  final Money balanceAfter;
  final DateTime occurredAt;

  /// What the customer should read. The ledger's own vocabulary is for the
  /// ledger; "Reward cleared" is what happened to them.
  String get label => switch (type) {
        'reward_cleared' => 'Reward cleared',
        'reward_opened' => 'Reward reserved',
        'reward_forfeited' => 'Reward forfeited',
        'payout' => 'Withdrawal',
        'payout_reversed' => 'Withdrawal returned',
        'sync_charge' => 'Sync',
        'top_up' => 'Top-up',
        _ => type.replaceAll('_', ' '),
      };

  factory LedgerTransaction.fromJson(Map<String, dynamic> json) =>
      LedgerTransaction(
        id: json['id'] as int,
        type: json['type'] as String? ?? '',
        isCredit: json['is_credit'] as bool? ?? false,
        amount: Money.fromKobo(json['amount_kobo'] as int? ?? 0),
        balanceAfter: Money.fromKobo(json['balance_after_kobo'] as int? ?? 0),
        occurredAt: DateTime.parse(json['occurred_at'].toString()),
      );

  @override
  List<Object?> get props => [id, type, isCredit, amount, occurredAt];
}

/// A saved payout destination.
///
/// The account number is never held in full on the device: the server sends a
/// masked one, and the name came from the bank rather than from anything the
/// customer typed.
class PayoutAccount extends Equatable {
  const PayoutAccount({
    required this.id,
    required this.bankName,
    required this.maskedNumber,
    required this.accountName,
    required this.isPayable,
  });

  final int id;
  final String bankName;
  final String maskedNumber;

  /// Resolved with the bank. A typed name that does not match the number is
  /// how a payout reaches a stranger, so this is never user input.
  final String accountName;

  /// Whether a transfer recipient exists for it yet.
  final bool isPayable;

  factory PayoutAccount.fromJson(Map<String, dynamic> json) => PayoutAccount(
        id: json['id'] as int,
        bankName: json['bank_name'] as String? ?? '',
        maskedNumber: json['masked_number'] as String? ?? '',
        accountName: json['account_name'] as String? ?? '',
        isPayable: json['is_payable'] as bool? ?? false,
      );

  @override
  List<Object?> get props => [id, bankName, maskedNumber, isPayable];
}

/// A bank, with the code a transfer recipient actually needs.
class Bank extends Equatable {
  const Bank({required this.name, required this.code});

  final String name;
  final String code;

  factory Bank.fromJson(Map<String, dynamic> json) => Bank(
        name: json['name'] as String? ?? '',
        code: json['code'] as String? ?? '',
      );

  @override
  List<Object?> get props => [name, code];
}

/// A withdrawal, in whatever state it reached.
class Payout extends Equatable {
  const Payout({
    required this.id,
    required this.amount,
    required this.status,
    required this.bank,
    required this.maskedNumber,
    required this.requestedAt,
    this.completedAt,
    this.failureReason,
  });

  final int id;
  final Money amount;

  /// pending_approval | queued | processing | paid | failed | reversed
  final String status;

  final String bank;
  final String maskedNumber;
  final DateTime requestedAt;
  final DateTime? completedAt;
  final String? failureReason;

  /// Held for a human to look at. Above the auto-approve threshold this is
  /// the honest state, and the app says so rather than showing "processing"
  /// for something nobody has started.
  bool get isUnderReview => status == 'pending_approval';

  bool get isSettled => status == 'paid';

  bool get hasFailed => status == 'failed' || status == 'reversed';

  bool get isInFlight => !isSettled && !hasFailed;

  factory Payout.fromJson(Map<String, dynamic> json) => Payout(
        id: json['id'] as int,
        amount: Money.fromKobo(json['amount_kobo'] as int? ?? 0),
        status: json['status'] as String? ?? 'queued',
        bank: json['bank'] as String? ?? '',
        maskedNumber: json['masked_number'] as String? ?? '',
        requestedAt: DateTime.parse(json['requested_at'].toString()),
        completedAt: json['completed_at'] == null
            ? null
            : DateTime.tryParse(json['completed_at'].toString()),
        failureReason: json['failure_reason'] as String?,
      );

  @override
  List<Object?> get props => [id, amount, status, completedAt];
}

/// The server's answer to a withdrawal request.
///
/// Accepted, not settled. The money leaves when the provider says so, which
/// is why the result screen tracks the payout rather than declaring success.
class PayoutRequest {
  const PayoutRequest({
    required this.id,
    required this.status,
    required this.amount,
    required this.reference,
    required this.underReview,
  });

  final int id;
  final String status;
  final Money amount;
  final String reference;

  /// Above the auto-approve threshold. A human looks at it before it moves,
  /// and telling somebody it is "processing" would be untrue.
  final bool underReview;

  factory PayoutRequest.fromJson(Map<String, dynamic> json) => PayoutRequest(
        id: json['id'] as int,
        status: json['status'] as String? ?? 'queued',
        amount: Money.fromKobo(json['amount_kobo'] as int? ?? 0),
        reference: json['reference'] as String? ?? '',
        underReview: json['under_review'] as bool? ?? false,
      );
}

/// The merchant's wallet.
///
/// Available and held are shown separately and never summed. Held money is
/// already committed to connections inside their clearance window — a merchant
/// budgeting against a combined figure would be planning with money that is
/// spoken for.
class BusinessWallet extends Equatable {
  const BusinessWallet({
    required this.available,
    required this.held,
    required this.syncPrice,
    required this.syncsAffordable,
  });

  final Money available;
  final Money held;
  final Money syncPrice;

  /// The number a merchant actually plans with. Computed on the server from
  /// the same two figures above, so the count and the balance cannot disagree.
  final int syncsAffordable;

  factory BusinessWallet.fromJson(Map<String, dynamic> json) => BusinessWallet(
        available: Money.fromKobo(json['available_kobo'] as int? ?? 0),
        held: Money.fromKobo(json['held_kobo'] as int? ?? 0),
        syncPrice: Money.fromKobo(json['sync_price_kobo'] as int? ?? 0),
        syncsAffordable: json['syncs_affordable'] as int? ?? 0,
      );

  static const empty = BusinessWallet(
    available: Money.zero,
    held: Money.zero,
    syncPrice: Money.zero,
    syncsAffordable: 0,
  );

  @override
  List<Object?> get props => [available, held, syncPrice, syncsAffordable];
}

/// A wallet top-up.
///
/// Created when checkout starts and settled only when Paystack's webhook
/// confirms the money. A merchant returning from the browser proves nothing —
/// they may have abandoned the page, and the balance must not move on the
/// strength of a redirect.
class TopUp extends Equatable {
  const TopUp({
    required this.id,
    required this.reference,
    required this.amount,
    required this.status,
    this.paidAt,
    this.authorizationUrl,
  });

  final int id;
  final String reference;
  final Money amount;

  /// pending | paid | failed | abandoned
  final String status;

  final DateTime? paidAt;

  /// Present only on the response that starts a checkout.
  final String? authorizationUrl;

  bool get isPaid => status == 'paid';

  factory TopUp.fromJson(Map<String, dynamic> json) => TopUp(
        id: json['id'] as int,
        reference: json['reference'] as String? ?? '',
        amount: Money.fromKobo(json['amount_kobo'] as int? ?? 0),
        status: json['status'] as String? ?? 'pending',
        paidAt: json['paid_at'] == null
            ? null
            : DateTime.tryParse(json['paid_at'].toString()),
        authorizationUrl: json['authorization_url'] as String?,
      );

  @override
  List<Object?> get props => [id, reference, amount, status, paidAt];
}
