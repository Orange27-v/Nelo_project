import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:nelo/logic/blocs/wallet/business_wallet_bloc.dart';
import 'package:nelo/models/wallet.dart';
import 'package:nelo/screens/business/wallet/top_up_sheet.dart';
import 'package:nelo/screens/business/widgets/business_app_bar_actions.dart';
import 'package:nelo/screens/headers/headers.dart';
import 'package:nelo/screens/user/wallet_screen/all_transactions_sheet.dart';
import 'package:nelo/screens/user/wallet_screen/transaction_row.dart';

/// The merchant's wallet.
///
/// Money goes in by top-up and out by sync — it is never paid back. That is
/// why there is no withdraw action here and why held is shown next to
/// available rather than folded into it: the held figure is already committed
/// to connections inside their clearance window, and a merchant planning
/// against one combined number would be planning with money that is spoken
/// for.
class BusinessWalletScreen extends StatefulWidget {
  const BusinessWalletScreen({super.key});

  @override
  State<BusinessWalletScreen> createState() => _BusinessWalletScreenState();
}

class _BusinessWalletScreenState extends State<BusinessWalletScreen>
    with WidgetsBindingObserver {
  int _currentIndex = 0;
  late PageController _pageController;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _pageController = PageController(initialPage: _currentIndex);
    context.read<BusinessWalletBloc>().add(const BusinessWalletRequested());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _pageController.dispose();
    super.dispose();
  }

  /// The balance moves when Paystack's webhook lands, not when the browser
  /// comes back — so coming back from checkout is exactly when this screen
  /// needs to ask again.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      context
          .read<BusinessWalletBloc>()
          .add(const BusinessWalletRequested(silent: true));
    }
  }

  void _onTabPressed(int index) {
    setState(() => _currentIndex = index);
    _pageController.animateToPage(
      index,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
    );
  }

  Future<void> _refresh() async {
    context
        .read<BusinessWalletBloc>()
        .add(const BusinessWalletRequested(silent: true));

    await context
        .read<BusinessWalletBloc>()
        .stream
        .firstWhere((state) => !state.isLoading);
  }

  List<LedgerTransaction> _forTab(List<LedgerTransaction> all, int tab) =>
      switch (tab) {
        1 => all.where((t) => t.isCredit).toList(growable: false),
        2 => all.where((t) => !t.isCredit).toList(growable: false),
        _ => all,
      };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return BlocConsumer<BusinessWalletBloc, BusinessWalletState>(
      listenWhen: (previous, current) =>
          current.message != null && previous.message != current.message,
      listener: (context, state) => AppToast.show(
        context,
        message: state.message!,
        type: ToastType.error,
      ),
      builder: (context, state) => Scaffold(
        backgroundColor: theme.scaffoldBackgroundColor,
        appBar: const CustomAppBar(
          title: 'Wallet',
          showBackButton: false,
          actions: [BusinessAppBarActions()],
        ),
        floatingActionButton: FloatingActionButton(
          heroTag: 'business_wallet_fab',
          onPressed: () => TopUpSheet.show(context),
          backgroundColor: kPrimaryColor,
          foregroundColor: Colors.white,
          tooltip: 'Add funds',
          child: const Icon(Icons.add),
        ),
        body: switch (state.status) {
          BusinessWalletStatus.initial || BusinessWalletStatus.loading =>
            const Center(child: CircularProgressIndicator()),
          BusinessWalletStatus.failed => _CouldNotLoad(
              message: state.message ?? 'Check your connection and try again.',
              onRetry: () => context
                  .read<BusinessWalletBloc>()
                  .add(const BusinessWalletRequested()),
            ),
          BusinessWalletStatus.ready => Column(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16.0,
                    vertical: 8.0,
                  ),
                  child: _BusinessBalance(wallet: state.wallet),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16.0,
                    vertical: 8.0,
                  ),
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    physics: const BouncingScrollPhysics(),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        AnimatedTab(
                          text: 'All',
                          isSelected: _currentIndex == 0,
                          onTap: () => _onTabPressed(0),
                        ),
                        AnimatedTab(
                          text: 'Deposits',
                          isSelected: _currentIndex == 1,
                          onTap: () => _onTabPressed(1),
                        ),
                        AnimatedTab(
                          text: 'Spend',
                          isSelected: _currentIndex == 2,
                          onTap: () => _onTabPressed(2),
                        ),
                      ],
                    ),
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
                              0 => 'All',
                              1 => 'Deposits',
                              _ => 'Spend',
                            },
                            transactions: _forTab(state.transactions, tab),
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

/// Available, held, and the number a merchant actually plans with.
class _BusinessBalance extends StatelessWidget {
  const _BusinessBalance({required this.wallet});

  final BusinessWallet wallet;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final onPrimary = theme.colorScheme.onPrimary;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: kPrimaryColor,
        borderRadius: BorderRadius.circular(kDefaultBorderRadius),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Available',
            style: theme.textTheme.bodySmall
                ?.copyWith(color: onPrimary.withValues(alpha: 0.7)),
          ),
          const SizedBox(height: 4),
          Text(
            wallet.available.formatGrouped(),
            style: theme.textTheme.headlineMedium?.copyWith(
              color: onPrimary,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _Figure(
                  label: 'Held for open syncs',
                  value: wallet.held.formatGrouped(),
                ),
              ),
              Expanded(
                child: _Figure(
                  label: 'Syncs you can afford',
                  value: '${wallet.syncsAffordable}',
                ),
              ),
            ],
          ),
          if (wallet.syncsAffordable == 0) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                Icon(
                  Icons.info_outline,
                  size: 15,
                  color: onPrimary.withValues(alpha: 0.8),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Add funds to keep syncing — each sync costs '
                    '${wallet.syncPrice.formatGrouped()}.',
                    style: theme.textTheme.labelSmall
                        ?.copyWith(color: onPrimary.withValues(alpha: 0.85)),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _Figure extends StatelessWidget {
  const _Figure({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final onPrimary = theme.colorScheme.onPrimary;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: theme.textTheme.labelSmall
              ?.copyWith(color: onPrimary.withValues(alpha: 0.7)),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: theme.textTheme.titleSmall
              ?.copyWith(color: onPrimary, fontWeight: FontWeight.bold),
        ),
      ],
    );
  }
}

class _Statement extends StatelessWidget {
  const _Statement({required this.title, required this.transactions});

  final String title;
  final List<LedgerTransaction> transactions;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    if (transactions.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          const SizedBox(height: 80),
          Center(
            child: Text(
              'Nothing here yet.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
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
