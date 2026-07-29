import 'package:nelo/models/wallet.dart';
import 'package:nelo/screens/headers/headers.dart';
import 'package:nelo/screens/user/wallet_screen/transaction_detail.dart';

/// One line of the statement.
///
/// Reads a [LedgerTransaction] rather than an untyped map, so a field the API
/// stops sending fails at parse time instead of rendering as a blank amount on
/// somebody's money screen.
class TransactionRow extends StatelessWidget {
  const TransactionRow({super.key, required this.transaction});

  final LedgerTransaction transaction;

  static IconData iconFor(LedgerTransaction transaction) =>
      switch (transaction.type) {
        'reward_cleared' => Icons.check_circle_outline_rounded,
        'reward_opened' => Icons.hourglass_bottom_rounded,
        'reward_forfeited' => Icons.remove_circle_outline_rounded,
        'payout' => Icons.account_balance_outlined,
        'payout_reversed' => Icons.undo_rounded,
        _ => transaction.isCredit
            ? Icons.arrow_downward_rounded
            : Icons.arrow_upward_rounded,
      };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final color = transaction.isCredit ? colorScheme.primary : colorScheme.error;

    return InkWell(
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => TransactionDetailScreen(transaction: transaction),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12.0),
        child: Row(
          children: [
            CircleAvatar(
              radius: 22,
              backgroundColor: color.withValues(alpha: 0.1),
              child: Icon(iconFor(transaction), color: color, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    transaction.label,
                    style: theme.textTheme.bodyLarge
                        ?.copyWith(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Balance ${transaction.balanceAfter.formatGrouped()}',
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
                  '${transaction.isCredit ? '+' : '-'}'
                  '${transaction.amount.formatGrouped()}',
                  style: theme.textTheme.bodyLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: color,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _timeOrDate(transaction.occurredAt),
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: colorScheme.onSurface.withValues(alpha: 0.5),
                  ),
                ),
              ],
            ),
            const SizedBox(width: 8),
            Icon(
              Icons.chevron_right,
              color: colorScheme.onSurface.withValues(alpha: 0.3),
            ),
          ],
        ),
      ),
    );
  }

  /// Today gets a time; anything older gets a date. A list of times with no
  /// days is unreadable, and a list of dates all reading "today" says nothing.
  static String _timeOrDate(DateTime at) {
    final now = DateTime.now();
    final isToday =
        at.year == now.year && at.month == now.month && at.day == now.day;

    return isToday ? DateFormat.jm().format(at) : DateFormat('dd MMM').format(at);
  }
}

/// The statement, grouped by month.
///
/// Grouping is done here rather than in each screen so the wallet screen and
/// the full sheet cannot drift into two different orderings of the same money.
class TransactionList extends StatelessWidget {
  const TransactionList({
    super.key,
    required this.transactions,
    this.shrinkWrap = false,
    this.padding = EdgeInsets.zero,
  });

  final List<LedgerTransaction> transactions;
  final bool shrinkWrap;
  final EdgeInsets padding;

  static Map<String, List<LedgerTransaction>> groupByMonth(
    List<LedgerTransaction> transactions,
  ) {
    final grouped = <String, List<LedgerTransaction>>{};

    for (final transaction in transactions) {
      final month = DateFormat('MMMM yyyy').format(transaction.occurredAt);

      grouped.putIfAbsent(month, () => []).add(transaction);
    }

    return grouped;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final grouped = groupByMonth(transactions);
    final months = grouped.keys.toList(growable: false);

    return ListView.builder(
      padding: padding,
      shrinkWrap: shrinkWrap,
      physics: shrinkWrap ? const NeverScrollableScrollPhysics() : null,
      itemCount: months.length,
      itemBuilder: (context, index) {
        final month = months[index];

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 16, bottom: 8),
              child: Text(
                month,
                style: theme.textTheme.labelLarge?.copyWith(
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                ),
              ),
            ),
            Divider(height: 1, color: theme.dividerColor),
            for (final transaction in grouped[month]!)
              TransactionRow(transaction: transaction),
          ],
        );
      },
    );
  }
}
