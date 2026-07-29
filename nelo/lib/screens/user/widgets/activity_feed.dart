import 'package:nelo/models/customer_home.dart';
import 'package:nelo/screens/headers/headers.dart';

/// Recent activity on the customer home screen.
///
/// Reads as a story about connections rather than a ledger: "Emeka Fashions —
/// 3 days left", "Anna's Bakery — cleared". The money's own record lives on
/// the wallet screen, where a running balance is what somebody is looking for.
///
/// A forfeited entry is shown, not hidden. Losing a reward is the rule working
/// as designed, and a customer who unsynced should be able to see what it
/// cost — quietly discovering a gap later is worse.
class ActivityFeed extends StatelessWidget {
  const ActivityFeed({super.key, required this.entries, this.limit = 5});

  final List<ActivityEntry> entries;

  /// How many to preview.
  final int limit;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final preview = entries.take(limit).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Recent activity',
              style: theme.textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
            if (entries.length > limit)
              Text(
                '${entries.length} total',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
                ),
              ),
          ],
        ),
        const SizedBox(height: 12),
        if (preview.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 32.0),
            child: NotFoundWidget(
              title: 'Nothing yet',
              message: 'Sync with a business you like to start earning.',
            ),
          )
        else
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            padding: EdgeInsets.zero,
            itemCount: preview.length,
            separatorBuilder: (_, __) => const SizedBox(height: 8),
            itemBuilder: (context, index) => _Entry(entry: preview[index]),
          ),
      ],
    );
  }
}

class _Entry extends StatelessWidget {
  const _Entry({required this.entry});

  final ActivityEntry entry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    final (icon, colour, caption) = switch (entry.status) {
      'cleared' => (
          Icons.check_circle_rounded,
          kPrimaryColor,
          'Cleared — it is yours',
        ),
      'forfeited' => (
          Icons.remove_circle_outline_rounded,
          theme.colorScheme.error,
          'Forfeited — the connection ended early',
        ),
      _ => (
          Icons.hourglass_bottom_rounded,
          theme.colorScheme.onSurface.withValues(alpha: 0.5),
          entry.daysRemaining == 0
              ? 'Clearing today'
              : entry.daysRemaining == 1
                  ? 'Clears tomorrow'
                  : 'Clears in ${entry.daysRemaining} days',
        ),
    };

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(kDefaultBorderRadius),
        border: Border.all(color: theme.dividerColor.withValues(alpha: 0.4)),
      ),
      child: Row(
        children: [
          Icon(icon, color: colour, size: 22),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  entry.business,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodyMedium
                      ?.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 2),
                Text(
                  caption,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                  ),
                ),
              ],
            ),
          ),
          Text(
            entry.amount.formatGrouped(),
            style: theme.textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.bold,
              // Struck through rather than removed: it is what the rule cost,
              // and it should stay legible.
              decoration: entry.isForfeited ? TextDecoration.lineThrough : null,
              color: entry.isCleared
                  ? kPrimaryColor
                  : theme.colorScheme.onSurface.withValues(alpha: 0.6),
            ),
          ),
        ],
      ),
    );
  }
}
