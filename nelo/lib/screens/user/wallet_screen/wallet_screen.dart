import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:nelo/logic/blocs/wallet/wallet_bloc.dart';
import 'package:nelo/models/wallet.dart';
import 'package:nelo/screens/headers/headers.dart';
import 'package:nelo/screens/user/wallet_screen/all_transactions_sheet.dart';
import 'package:nelo/screens/user/wallet_screen/transaction_row.dart';
import 'package:nelo/screens/user/withdrawal/withdraw_screen.dart';
import 'package:nelo/widgets/balance_card.dart';

/// The customer's money.
///
/// Every figure here is the server's. The balance card, the pending list and
/// the statement all come from one load, off one double-entry ledger, so there
/// is no arithmetic on this device that could disagree with the withdrawal
/// screen about how much somebody has.
class WalletScreen extends StatefulWidget {
  final VoidCallback? onBack;

  const WalletScreen({super.key, this.onBack});

  @override
  State<WalletScreen> createState() => _WalletScreenState();
}

class _WalletScreenState extends State<WalletScreen> {
  int _currentIndex = 0;
  late PageController _pageController;
  DateTime? _selectedDate;

  @override
  void initState() {
    super.initState();
    _pageController = PageController(initialPage: _currentIndex);
    context.read<WalletBloc>().add(const WalletRequested());
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _onTabPressed(int index) {
    setState(() => _currentIndex = index);
    _pageController.animateToPage(
      index,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
    );
  }

  Future<void> _selectDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate ?? DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );

    if (picked != null && mounted) setState(() => _selectedDate = picked);
  }

  Future<void> _refresh() async {
    context.read<WalletBloc>().add(const WalletRequested(silent: true));

    await context
        .read<WalletBloc>()
        .stream
        .firstWhere((state) => !state.isLoading);
  }

  /// The three tabs, cut from the same ledger rather than fetched separately.
  ///
  /// A credit is money arriving — a cleared reward. "Withdrawals" is money
  /// leaving for a bank. Everything else is the residue, and it is shown
  /// rather than dropped: a forfeited reward belongs in somebody's history.
  List<LedgerTransaction> _forTab(List<LedgerTransaction> all, int tab) {
    final byTab = switch (tab) {
      0 => all.where((t) => t.isCredit),
      1 => all.where((t) => t.type == 'payout' || t.type == 'payout_reversed'),
      _ => all.where((t) =>
          !t.isCredit && t.type != 'payout' && t.type != 'payout_reversed'),
    };

    final date = _selectedDate;

    if (date == null) return byTab.toList(growable: false);

    return byTab
        .where((t) =>
            t.occurredAt.year == date.year &&
            t.occurredAt.month == date.month &&
            t.occurredAt.day == date.day)
        .toList(growable: false);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return BlocConsumer<WalletBloc, WalletState>(
      listenWhen: (previous, current) =>
          current.message != null && previous.message != current.message,
      listener: (context, state) => AppToast.show(
        context,
        message: state.message!,
        type: ToastType.error,
      ),
      builder: (context, state) => Scaffold(
        backgroundColor: theme.scaffoldBackgroundColor,
        appBar: CustomAppBar(
          title: 'Wallet',
          showBackButton: true,
          onBackButtonPressed: widget.onBack,
          showDefaultActions: true,
        ),
        floatingActionButton: FloatingActionButton(
          heroTag: 'wallet_withdraw_fab',
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const WithdrawScreen()),
          ),
          backgroundColor: colorScheme.primary,
          tooltip: 'Withdraw',
          child: SvgPicture.asset(
            'assets/images/icons/wallet.svg',
            width: 22,
            height: 22,
            colorFilter:
                ColorFilter.mode(colorScheme.onPrimary, BlendMode.srcIn),
          ),
        ),
        body: switch (state.status) {
          WalletStatus.initial || WalletStatus.loading =>
            const Center(child: CircularProgressIndicator()),
          WalletStatus.failed => _CouldNotLoad(
              message:
                  state.message ?? 'Check your connection and try again.',
              onRetry: () =>
                  context.read<WalletBloc>().add(const WalletRequested()),
            ),
          WalletStatus.ready => Column(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16.0,
                    vertical: 8.0,
                  ),
                  child: BalanceCard(
                    available: state.summary.available,
                    pending: state.summary.pending,
                  ),
                ),
                if (state.pending.isNotEmpty)
                  _PendingStrip(
                    count: state.pending.length,
                    soonest: state.nextClearanceAt,
                  ),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16.0,
                    vertical: 8.0,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          physics: const BouncingScrollPhysics(),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              AnimatedTab(
                                text: 'Earnings',
                                isSelected: _currentIndex == 0,
                                onTap: () => _onTabPressed(0),
                              ),
                              AnimatedTab(
                                text: 'Withdrawals',
                                isSelected: _currentIndex == 1,
                                onTap: () => _onTabPressed(1),
                              ),
                              AnimatedTab(
                                text: 'Others',
                                isSelected: _currentIndex == 2,
                                onTap: () => _onTabPressed(2),
                              ),
                            ],
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: _selectedDate == null
                            ? 'Filter by date'
                            : 'Clear date filter',
                        icon: Icon(
                          _selectedDate == null
                              ? Icons.calendar_today_outlined
                              : Icons.event_busy_outlined,
                          size: 20,
                        ),
                        onPressed: _selectedDate == null
                            ? _selectDate
                            : () => setState(() => _selectedDate = null),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: RefreshIndicator(
                    onRefresh: _refresh,
                    child: PageView(
                      controller: _pageController,
                      onPageChanged: (index) =>
                          setState(() => _currentIndex = index),
                      children: [
                        for (var tab = 0; tab < 3; tab++)
                          _Statement(
                            title: switch (tab) {
                              0 => 'Earnings',
                              1 => 'Withdrawals',
                              _ => 'Others',
                            },
                            transactions: _forTab(state.transactions, tab),
                            selectedDate: _selectedDate,
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
        },
      ),
    );
  }
}

class _Statement extends StatelessWidget {
  const _Statement({
    required this.title,
    required this.transactions,
    required this.selectedDate,
  });

  final String title;
  final List<LedgerTransaction> transactions;
  final DateTime? selectedDate;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    if (transactions.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          const SizedBox(height: 80),
          Center(
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Text(
                selectedDate != null
                    ? 'Nothing on '
                        '${DateFormat('dd MMM yyyy').format(selectedDate!)}.'
                    : 'Nothing here yet.',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
                ),
              ),
            ),
          ),
        ],
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0),
      child: ContentCard(
        title: 'Recent transactions',
        onViewAll: () => AllTransactionsSheet.show(
          context,
          title: title,
          transactions: transactions,
        ),
        expandChild: true,
        child: TransactionList(transactions: transactions),
      ),
    );
  }
}

/// What is still inside its window.
///
/// Named as a condition rather than a delay, because that is what it is: the
/// reward is for a connection that holds, and unsyncing now gives it up.
class _PendingStrip extends StatelessWidget {
  const _PendingStrip({required this.count, required this.soonest});

  final int count;
  final DateTime? soonest;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final days = soonest == null
        ? null
        : soonest!.difference(DateTime.now()).inDays.clamp(0, 999);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0),
      child: Row(
        children: [
          Icon(
            Icons.hourglass_bottom_rounded,
            size: 16,
            color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              days == null
                  ? '$count reward${count == 1 ? '' : 's'} still clearing.'
                  : '$count reward${count == 1 ? '' : 's'} clearing — the next '
                      'in ${days == 0 ? 'under a day' : '$days day'
                          '${days == 1 ? '' : 's'}'}. Stay synced to keep them.',
              style: theme.textTheme.labelSmall?.copyWith(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CouldNotLoad extends StatelessWidget {
  const _CouldNotLoad({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.cloud_off_rounded,
              size: 48,
              color: theme.colorScheme.onSurface.withValues(alpha: 0.3),
            ),
            const SizedBox(height: 16),
            Text(
              message,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyLarge?.copyWith(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
              ),
            ),
            const SizedBox(height: 20),
            CustomButton.primary(text: 'Try again', onPressed: onRetry),
          ],
        ),
      ),
    );
  }
}
