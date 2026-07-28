import 'package:nelo/data/repositories/wallet_repository.dart';
import 'package:nelo/models/money.dart';
import 'package:nelo/models/wallet.dart';

/// A wallet the tests can steer.
///
/// Implements the repository rather than the bloc, so what is under test is
/// the same code that runs in production — the only thing swapped out is the
/// network.
class FakeWalletRepository implements WalletRepository {
  FakeWalletRepository({
    Money? available,
    Money? pending,
    Money? min,
    Money? max,
  })  : available = available ?? Money.fromNaira(50000),
        pendingAmount = pending ?? Money.zero,
        min = min ?? Money.fromNaira(500),
        max = max ?? Money.fromNaira(50000);

  Money available;
  Money pendingAmount;
  Money min;
  Money max;

  List<PendingReward> pendingRewards = const [];
  List<LedgerTransaction> ledger = const [];
  List<PayoutAccount> savedAccounts = const [];
  List<Bank> bankList = const [Bank(name: 'Zenith Bank', code: '057')];

  Object? failure;

  /// What withdraw() will answer with, so a test can exercise the
  /// under-review branch without a real payout threshold.
  bool underReview = false;

  Money? withdrawn;

  @override
  Future<WalletSummary> summary() async {
    _maybeThrow();

    return WalletSummary(
      available: available,
      pending: pendingAmount,
      lifetimeEarned: Money.zero,
      minWithdrawal: min,
      maxWithdrawal: max,
      canWithdraw: available >= min,
    );
  }

  @override
  Future<List<PendingReward>> pending() async {
    _maybeThrow();

    return pendingRewards;
  }

  @override
  Future<List<LedgerTransaction>> transactions({int page = 1}) async {
    _maybeThrow();

    return page == 1 ? ledger : const [];
  }

  @override
  Future<List<PayoutAccount>> bankAccounts() async {
    _maybeThrow();

    return savedAccounts;
  }

  @override
  Future<List<Bank>> banks({bool refresh = false}) async => bankList;

  @override
  Future<PayoutAccount> addBankAccount({
    required String accountNumber,
    required Bank bank,
  }) async {
    _maybeThrow();

    final account = PayoutAccount(
      id: 1,
      bankName: bank.name,
      maskedNumber: '••••${accountNumber.substring(accountNumber.length - 4)}',
      accountName: 'Chinedu Okeke',
      isPayable: true,
    );

    savedAccounts = [account];

    return account;
  }

  @override
  Future<PayoutRequest> withdraw({
    required Money amount,
    required PayoutAccount account,
  }) async {
    _maybeThrow();

    withdrawn = amount;
    available = available - amount;

    return PayoutRequest(
      id: 9,
      status: underReview ? 'pending_approval' : 'queued',
      amount: amount,
      reference: 'NLO-TEST-9',
      underReview: underReview,
    );
  }

  @override
  Future<List<Payout>> payouts({int page = 1}) async => const [];

  void _maybeThrow() {
    final error = failure;

    if (error != null) {
      failure = null;
      throw error;
    }
  }
}

PayoutAccount fakeAccount({bool isPayable = true}) => PayoutAccount(
      id: 1,
      bankName: 'Zenith Bank',
      maskedNumber: '••••6789',
      accountName: 'Chinedu Okeke',
      isPayable: isPayable,
    );

LedgerTransaction fakeEntry({
  int id = 1,
  String type = 'reward_cleared',
  bool isCredit = true,
  int kobo = 2500,
  DateTime? at,
}) =>
    LedgerTransaction(
      id: id,
      type: type,
      isCredit: isCredit,
      amount: Money.fromKobo(kobo),
      balanceAfter: Money.fromKobo(kobo),
      occurredAt: at ?? DateTime(2026, 2, 1, 10),
    );
