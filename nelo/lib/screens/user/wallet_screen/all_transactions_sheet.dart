import 'package:nelo/models/wallet.dart';
import 'package:nelo/screens/headers/headers.dart';
import 'package:nelo/screens/user/wallet_screen/transaction_row.dart';

/// The full statement for one tab, grouped by month and searchable.
///
/// Search runs over what the wallet screen already loaded rather than hitting
/// the server per keystroke: this is somebody's own history, it is already in
/// hand, and a spinner between letters on a money screen reads as instability.
class AllTransactionsSheet extends StatefulWidget {
  const AllTransactionsSheet({
    super.key,
    required this.title,
    required this.transactions,
  });

  final String title;
  final List<LedgerTransaction> transactions;

  static Future<void> show(
    BuildContext context, {
    required String title,
    required List<LedgerTransaction> transactions,
  }) =>
      showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (_) => AllTransactionsSheet(
          title: title,
          transactions: transactions,
        ),
      );

  @override
  State<AllTransactionsSheet> createState() => _AllTransactionsSheetState();
}

class _AllTransactionsSheetState extends State<AllTransactionsSheet> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<LedgerTransaction> get _filtered {
    if (_query.isEmpty) return widget.transactions;

    final query = _query.toLowerCase();

    return widget.transactions
        .where((transaction) =>
            transaction.label.toLowerCase().contains(query) ||
            transaction.amount.formatGrouped().contains(query))
        .toList(growable: false);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final filtered = _filtered;

    return DraggableScrollableSheet(
      initialChildSize: 0.9,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      expand: false,
      builder: (context, scrollController) => Container(
        decoration: BoxDecoration(
          color: theme.scaffoldBackgroundColor,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: Column(
          children: [
            Container(
              margin: const EdgeInsets.symmetric(vertical: 12),
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: theme.dividerColor,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      widget.title,
                      style: theme.textTheme.titleMedium
                          ?.copyWith(fontWeight: FontWeight.bold),
                    ),
                  ),
                  Text(
                    '${filtered.length}',
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: TextField(
                controller: _searchController,
                onChanged: (value) => setState(() => _query = value),
                decoration: InputDecoration(
                  hintText: 'Search transactions',
                  prefixIcon: const Icon(Icons.search, size: 20),
                  isDense: true,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(kDefaultBorderRadius),
                  ),
                ),
              ),
            ),
            Expanded(
              child: filtered.isEmpty
                  ? Center(
                      child: Text(
                        'Nothing matches that.',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.onSurface
                              .withValues(alpha: 0.5),
                        ),
                      ),
                    )
                  : ListView(
                      controller: scrollController,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      children: [
                        TransactionList(
                          transactions: filtered,
                          shrinkWrap: true,
                        ),
                        const SizedBox(height: 24),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
