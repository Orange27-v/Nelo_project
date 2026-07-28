import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:nelo/logic/blocs/wallet/wallet_bloc.dart';
import 'package:nelo/logic/blocs/wallet/wallet_state.dart';
import 'package:nelo/models/money.dart';
import 'package:nelo/screens/headers/headers.dart';
import 'package:nelo/screens/user/wallet_screen/all_transactions_sheet.dart';
import 'package:nelo/screens/business/widgets/business_app_bar_actions.dart';
import 'package:nelo/screens/user/wallet_screen/transaction_detail.dart';
import 'package:nelo/widgets/balance_card.dart';

class BusinessWalletScreen extends StatefulWidget {
  const BusinessWalletScreen({super.key});

  @override
  State<BusinessWalletScreen> createState() => _BusinessWalletScreenState();
}

class _BusinessWalletScreenState extends State<BusinessWalletScreen> {
  int _currentIndex = 0;
  late PageController _pageController;

  @override
  void initState() {
    super.initState();
    _pageController = PageController(initialPage: _currentIndex);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _onTabPressed(int index) {
    setState(() {
      _currentIndex = index;
    });
    _pageController.animateToPage(
      index,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
    );
  }

  Map<String, List<Map<String, dynamic>>> _groupTransactionsByMonth(
      List<Map<String, dynamic>> transactions) {
    Map<String, List<Map<String, dynamic>>> grouped = {};
    for (var transaction in transactions) {
      final date = DateTime.parse(transaction['date'] as String);
      final month = DateFormat('MMMM yyyy').format(date);
      if (grouped[month] == null) {
        grouped[month] = [];
      }
      grouped[month]!.add(transaction);
    }
    return grouped;
  }

  void _handleDeposit() {
    // TODO: Implement top-up
  }

  Widget _buildTransactionList(String tab, List<Map<String, dynamic>> transactions) {
    List<Map<String, dynamic>> filteredTransactions;
    if (tab == 'Deposits') {
      filteredTransactions =
          transactions.where((t) => t['isCredit'] == true).toList();
    } else if (tab == 'Spend') {
      filteredTransactions =
          transactions.where((t) => t['isCredit'] == false).toList();
    } else {
      filteredTransactions = transactions;
    }

    final theme = Theme.of(context);

    if (filteredTransactions.isEmpty) {
      return Center(
        child: Text(
          'No transactions found.',
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
          ),
        ),
      );
    }

    final groupedTransactions = _groupTransactionsByMonth(filteredTransactions);
    final months = groupedTransactions.keys.toList();

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0),
      child: ContentCard(
        title: 'Transaction History',
        onViewAll: () {
          AllTransactionsSheet.show(
            context,
            title: tab,
            transactions: filteredTransactions,
          );
        },
        expandChild: true,
        child: ListView.builder(
          padding: EdgeInsets.zero,
          itemCount: months.length,
          itemBuilder: (context, index) {
            final month = months[index];
            final monthTransactions = groupedTransactions[month]!;

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 16, bottom: 8),
                  child: Text(
                    month,
                    style: theme.textTheme.labelLarge?.copyWith(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                    ),
                  ),
                ),
                const Divider(height: 1),
                ...monthTransactions
                    .map((transaction) => _buildTransactionItem(transaction))
                    .toList(),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildTransactionItem(Map<String, dynamic> transaction) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isCredit = transaction['isCredit'] as bool;
    final color = isCredit ? kPrimaryColor : colorScheme.error;

    return InkWell(
      onTap: () {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (context) =>
                TransactionDetailScreen(transaction: transaction),
          ),
        );
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12.0),
        child: Row(
          children: [
            CircleAvatar(
              radius: 22,
              backgroundColor: color.withValues(alpha: 0.1),
              child: Icon(
                transaction['icon'] as IconData,
                color: color,
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    transaction['title'] as String,
                    style: theme.textTheme.bodyLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    transaction['description'] as String,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                      fontSize: 12,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '${isCredit ? '+' : '-'}₦${NumberFormat('#,###').format(transaction['amount'])}',
                  style: theme.textTheme.bodyLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                    color: color,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  formatTransactionTimeOrDate(transaction),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
                    fontSize: 10,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<WalletBloc, WalletState>(
      builder: (context, state) {
        return Material(
          color: Theme.of(context).scaffoldBackgroundColor,
          child: Column(
            children: [
              const CustomAppBar(
                title: 'Business Wallet',
                showBackButton: false,
                actions: [BusinessAppBarActions()],
              ),
              Expanded(
                child: state.status == WalletStatus.loading
                    ? const Center(child: CircularProgressIndicator())
                    : Stack(
                        children: [
                          Column(
                            children: [
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 16.0, vertical: 8.0),
                                // TODO(phase-9): this screen currently binds
                                // the CUSTOMER wallet. It gets its own bloc
                                // against /business/wallet.
                                child: BalanceCard(
                                  available: Money.fromKobo(
                                      (state.availableBalance * 100).round()),
                                  label: 'Available balance',
                                  showPending: false,
                                ),
                              ),
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 16.0, vertical: 8.0),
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
                                child: PageView(
                                  controller: _pageController,
                                  onPageChanged: (index) {
                                    setState(() {
                                      _currentIndex = index;
                                    });
                                  },
                                  children: [
                                    _buildTransactionList('All', state.transactions),
                                    _buildTransactionList('Deposits', state.transactions),
                                    _buildTransactionList('Spend', state.transactions),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          // Deposit is the only wallet action a business
                          // has: funds go in and are spent on syncs, they
                          // are never paid back out.
                          Positioned(
                            bottom: 16,
                            right: 16,
                            child: FloatingActionButton(
                              onPressed: _handleDeposit,
                              backgroundColor: kPrimaryColor,
                              foregroundColor: Colors.white,
                              heroTag: 'business_wallet_fab',
                              // The label is gone from the face of the
                              // button, so the icon needs one for
                              // screen readers and long-press.
                              tooltip: 'Deposit',
                              child: const Icon(Icons.add),
                            ),
                          ),
                        ],
                      ),
              ),
            ],
          ),
        );
      },
    );
  }
}
