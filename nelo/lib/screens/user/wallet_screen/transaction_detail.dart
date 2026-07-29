import 'package:nelo/models/wallet.dart';
import 'package:nelo/screens/headers/headers.dart';

/// One ledger entry, in full.
///
/// The reference shown here is the ledger's own entry id. It used to be
/// generated from the current timestamp, which meant somebody reading it out
/// to support quoted a different number every time they reopened the screen —
/// a reference that identifies nothing is worse than none.
class TransactionDetailScreen extends StatelessWidget {
  const TransactionDetailScreen({super.key, required this.transaction});

  final LedgerTransaction transaction;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final color = transaction.isCredit ? colorScheme.primary : colorScheme.error;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: CustomAppBar(
        title: 'Transaction details',
        showBackButton: true,
        onBackButtonPressed: () => Navigator.of(context).pop(),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: ContentCard(
          expandChild: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: CircleAvatar(
                  radius: 32,
                  backgroundColor: color.withValues(alpha: 0.1),
                  child: Icon(
                    _icon(transaction),
                    color: color,
                    size: 32,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Center(
                child: Text(
                  '${transaction.isCredit ? '+' : '-'}'
                  '${transaction.amount.formatGrouped()}',
                  style: theme.textTheme.headlineLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: color,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Center(
                child: Text(
                  transaction.label,
                  style: theme.textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w500),
                ),
              ),
              const SizedBox(height: 32),
              const Divider(),
              const SizedBox(height: 16),
              _Row(
                label: 'Date',
                value: DateFormat('dd MMM yyyy')
                    .format(transaction.occurredAt.toLocal()),
              ),
              const SizedBox(height: 16),
              _Row(
                label: 'Time',
                value:
                    DateFormat.jm().format(transaction.occurredAt.toLocal()),
              ),
              const SizedBox(height: 16),
              // The ledger's running total after this entry. It comes from the
              // server, so this page and the balance card cannot disagree.
              _Row(
                label: 'Balance after',
                value: transaction.balanceAfter.formatGrouped(),
              ),
              const SizedBox(height: 16),
              _Row(label: 'Reference', value: 'NEL-${transaction.id}'),
            ],
          ),
        ),
      ),
    );
  }

  static IconData _icon(LedgerTransaction transaction) =>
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
}

class _Row extends StatelessWidget {
  const _Row({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
          ),
        ),
        Text(
          value,
          style:
              theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w500),
        ),
      ],
    );
  }
}
