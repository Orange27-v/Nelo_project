import 'package:nelo/screens/headers/headers.dart';

class TransactionDetailScreen extends StatelessWidget {
  final Map<String, dynamic> transaction;

  const TransactionDetailScreen({super.key, required this.transaction});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isCredit = transaction['isCredit'] as bool;
    final color = isCredit ? colorScheme.primary : colorScheme.error;
    final amount = transaction['amount'] as double;
    final title = transaction['title'] as String;
    final description = transaction['description'] as String;
    final date = transaction['date'] as String;
    final time = transaction['time'] as String;
    final icon = transaction['icon'] as IconData;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: CustomAppBar(
        title: 'Transaction Details',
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
              // Header with icon and amount
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircleAvatar(
                    radius: 32,
                    backgroundColor: color.withValues(alpha: 0.1),
                    child: Icon(icon, color: color, size: 32),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Center(
                child: Text(
                  '${isCredit ? '+' : '-'}₦${amount.toStringAsFixed(2)}',
                  style: theme.textTheme.headlineLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: color,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Center(
                child: Text(
                  title,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              const SizedBox(height: 32),
              const Divider(),
              const SizedBox(height: 16),

              // Transaction details
              _buildDetailRow('Description', description, context),
              const SizedBox(height: 16),
              _buildDetailRow('Date', date, context),
              const SizedBox(height: 16),
              _buildDetailRow('Time', time, context),
              const SizedBox(height: 16),
              _buildDetailRow(
                  'Status', 'Completed', context), // Assuming all are completed
              const SizedBox(height: 16),
              _buildDetailRow(
                  'Transaction ID',
                  'TXN${DateTime.now().millisecondsSinceEpoch}',
                  context), // Dummy ID
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDetailRow(String label, String value, BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: colorScheme.onSurface.withValues(alpha: 0.6),
          ),
        ),
        Text(
          value,
          style: theme.textTheme.bodyMedium?.copyWith(
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}
