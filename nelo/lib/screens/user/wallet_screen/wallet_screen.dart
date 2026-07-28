import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:nelo/logic/blocs/wallet/wallet_bloc.dart';
import 'package:nelo/logic/blocs/wallet/wallet_state.dart';
import 'package:nelo/models/money.dart';
import 'package:nelo/screens/headers/headers.dart';
import 'package:nelo/screens/user/wallet_screen/all_transactions_sheet.dart';
import 'package:nelo/screens/user/wallet_screen/transaction_detail.dart';
import 'package:nelo/screens/user/withdrawal/withdraw_screen.dart';
import 'package:nelo/widgets/balance_card.dart';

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

  Future<void> _selectDate(BuildContext context) async {
    final initialDate = _selectedDate ?? DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
    );

    if (picked != null && picked != _selectedDate) {
      setState(() {
        _selectedDate = picked;
      });
    }
  }

  Map<String, List<Map<String, dynamic>>> _groupTransactionsByMonth(
      List<Map<String, dynamic>> transactions) {
    final Map<String, List<Map<String, dynamic>>> grouped = {};
    for (final transaction in transactions) {
      final dateStr = transaction['date'] as String?;
      if (dateStr == null || dateStr.isEmpty) continue;
      final date = DateTime.tryParse(dateStr) ?? DateTime.now();
      final month = DateFormat('MMMM yyyy').format(date);
      grouped.putIfAbsent(month, () => []).add(transaction);
    }
    return grouped;
  }

  Widget _buildTransactionList(
      String tab, List<Map<String, dynamic>> transactions) {
    List<Map<String, dynamic>> filteredTransactions;
    if (tab == 'Earnings') {
      filteredTransactions =
          transactions.where((t) => t['isCredit'] == true).toList();
    } else if (tab == 'Withdrawals') {
      filteredTransactions =
          transactions.where((t) => t['title'] == 'Withdrawal').toList();
    } else {
      filteredTransactions = transactions
          .where((t) => t['title'] != 'Withdrawal' && t['isCredit'] == false)
          .toList();
    }

    if (_selectedDate != null) {
      filteredTransactions = filteredTransactions.where((t) {
        final dateStr = t['date'] as String?;
        if (dateStr == null) return false;
        final date = DateTime.tryParse(dateStr);
        if (date == null) return false;
        return date.year == _selectedDate!.year &&
            date.month == _selectedDate!.month &&
            date.day == _selectedDate!.day;
      }).toList();
    }

    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    if (filteredTransactions.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Text(
            _selectedDate != null
                ? 'No transactions on ${DateFormat('dd MMM yyyy').format(_selectedDate!)}.'
                : 'No transactions in this category.',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: colorScheme.onSurface.withValues(alpha: 0.5),
            ),
          ),
        ),
      );
    }

    final groupedTransactions =
        _groupTransactionsByMonth(filteredTransactions);
    final months = groupedTransactions.keys.toList();

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0),
      child: ContentCard(
        title: 'Recent Transactions',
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
            final theme = Theme.of(context);
            final colorScheme = theme.colorScheme;

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 16, bottom: 8),
                  child: Text(
                    month,
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: colorScheme.onSurface.withValues(alpha: 0.6),
                    ),
                  ),
                ),
                Divider(height: 1, color: theme.dividerColor),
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
    final color = isCredit ? colorScheme.primary : colorScheme.error;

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
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    transaction['description'] as String,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: colorScheme.onSurface.withValues(alpha: 0.6),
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
                  '${isCredit ? '+' : '-'}₦${(transaction['amount'] as double).toStringAsFixed(2)}',
                  style: theme.textTheme.bodyLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: color,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  formatTransactionTimeOrDate(transaction),
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: colorScheme.onSurface.withValues(alpha: 0.5),
                  ),
                ),
              ],
            ),
            const SizedBox(width: 8),
            Icon(Icons.chevron_right,
                color: colorScheme.onSurface.withValues(alpha: 0.3)),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return BlocBuilder<WalletBloc, WalletState>(
      builder: (context, state) {
        return Scaffold(
          backgroundColor: theme.scaffoldBackgroundColor,
          appBar: CustomAppBar(
            title: 'Wallet',
            showBackButton: true,
            onBackButtonPressed: widget.onBack,
            showDefaultActions: true,
          ),
          floatingActionButton: FloatingActionButton(
            heroTag: 'wallet_withdraw_fab',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => const WithdrawScreen(),
                ),
              );
            },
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
          body: state.status == WalletStatus.loading
              ? const Center(child: CircularProgressIndicator())
              : Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16.0, vertical: 8.0),
                      // TODO(phase-6): read the server's kobo directly. This
                      // screen still runs on WalletBloc's naira doubles.
                      child: BalanceCard(
                        available: Money.fromKobo(
                            (state.availableBalance * 100).round()),
                        pending:
                            Money.fromKobo((state.pendingBalance * 100).round()),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16.0, vertical: 8.0),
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
                          const SizedBox(width: 8),
                          // Calendar date picker with small top-right 'x' clear badge
                          Stack(
                            clipBehavior: Clip.none,
                            children: [
                              InkWell(
                                onTap: () => _selectDate(context),
                                borderRadius: BorderRadius.circular(8),
                                child: Container(
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    color: _selectedDate != null
                                        ? colorScheme.primary
                                            .withValues(alpha: 0.15)
                                        : colorScheme.surfaceContainerHighest
                                            .withValues(alpha: 0.5),
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(
                                      color: _selectedDate != null
                                          ? colorScheme.primary
                                          : colorScheme.onSurface
                                              .withValues(alpha: 0.15),
                                    ),
                                  ),
                                  child: Icon(
                                    Icons.calendar_today_rounded,
                                    size: 16,
                                    color: _selectedDate != null
                                        ? colorScheme.primary
                                        : colorScheme.onSurface
                                            .withValues(alpha: 0.7),
                                  ),
                                ),
                              ),
                              if (_selectedDate != null)
                                Positioned(
                                  top: -4,
                                  right: -4,
                                  child: GestureDetector(
                                    onTap: () {
                                      setState(() {
                                        _selectedDate = null;
                                      });
                                    },
                                    child: Container(
                                      padding: const EdgeInsets.all(2),
                                      decoration: BoxDecoration(
                                        color: colorScheme.error,
                                        shape: BoxShape.circle,
                                      ),
                                      child: const Icon(
                                        Icons.close_rounded,
                                        size: 10,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ],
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
                          _buildTransactionList('Earnings', state.transactions),
                          _buildTransactionList(
                              'Withdrawals', state.transactions),
                          _buildTransactionList('Others', state.transactions),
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
