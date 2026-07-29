import 'package:nelo/models/lead.dart';
import 'package:nelo/screens/headers/headers.dart';

/// What actually happened when a merchant asked several people at once.
///
/// The skipped list is shown by name with a reason rather than reduced to
/// "40 sent, 10 skipped". Each reason has a different answer — outside your
/// audience means retarget, not accepting means try later, already synced is
/// not a problem at all — and a count leaves a merchant guessing at which.
class BulkSyncResultSheet extends StatelessWidget {
  const BulkSyncResultSheet({
    super.key,
    required this.result,
    required this.leads,
  });

  final BulkSyncResult result;

  /// The list the selection came from, so a skipped id can be named.
  final List<Lead> leads;

  static void show(
    BuildContext context, {
    required BulkSyncResult result,
    required List<Lead> leads,
  }) {
    AppBottomSheet.show(
      context: context,
      child: BulkSyncResultSheet(result: result, leads: leads),
    );
  }

  String _nameOf(int userId) =>
      leads.where((lead) => lead.id == userId).firstOrNull?.name ??
      'A customer';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final skipped = result.skipped;

    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
              ),
            ),
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              Icon(
                result.sent > 0
                    ? Icons.check_circle_outline_rounded
                    : Icons.info_outline,
                color: result.sent > 0
                    ? kBusinessAccent
                    : theme.colorScheme.onSurface.withValues(alpha: 0.5),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  result.sent == 0
                      ? 'Nothing was sent'
                      : '${result.sent} request'
                          '${result.sent == 1 ? '' : 's'} sent',
                  style: theme.textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            // Said plainly, because the charge is what a merchant will be
            // looking for on the wallet screen afterwards.
            result.sent == 0
                ? 'You have not been charged.'
                : 'You are charged when a customer accepts, not when you ask.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
            ),
          ),
          if (skipped.isNotEmpty) ...[
            const SizedBox(height: 20),
            Text(
              '${skipped.length} could not be asked',
              style: theme.textTheme.titleSmall
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 240),
              child: ListView.separated(
                shrinkWrap: true,
                itemCount: skipped.length,
                separatorBuilder: (_, __) => const Divider(height: 16),
                itemBuilder: (context, index) {
                  final entry = skipped[index];

                  return Row(
                    children: [
                      Expanded(
                        child: Text(
                          _nameOf(entry.userId),
                          style: theme.textTheme.bodyMedium,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Flexible(
                        child: Text(
                          entry.explanation,
                          textAlign: TextAlign.end,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: theme.colorScheme.onSurface
                                .withValues(alpha: 0.6),
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ],
          const SizedBox(height: 20),
          CustomButton.primary(
            text: 'Done',
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      ),
    );
  }
}
