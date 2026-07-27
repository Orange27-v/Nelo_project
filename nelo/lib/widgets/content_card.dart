import 'package:nelo/screens/headers/headers.dart';

class ContentCard extends StatelessWidget {
  final String? title; // Made optional
  final Widget child;
  final VoidCallback? onViewAll;
  final bool expandChild;
  final List<Widget>? headerActions;

  const ContentCard({
    super.key,
    this.title, // No longer required
    required this.child,
    this.onViewAll,
    this.expandChild = false,
    this.badgeCount,
    this.headerActions,
  });

  final int? badgeCount;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).cardTheme.color,
        borderRadius:
            Theme.of(context).cardTheme.shape is RoundedRectangleBorder
                ? (Theme.of(context).cardTheme.shape as RoundedRectangleBorder)
                    .borderRadius
                : BorderRadius.circular(8),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (title != null) ...[
            // Conditionally display title and related widgets
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  // Wrap Text and Badge in a Row
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      title!, // Use null-assertion operator as we check for null above
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    if (badgeCount != null && badgeCount! > 0) ...[
                      const SizedBox(width: 4),
                      NotificationBadge(
                        count: badgeCount!,
                        color: Colors.red, // Example color, adjust as needed
                        textColor: Colors.white,
                      ),
                    ],
                  ],
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (headerActions != null) ...headerActions!,
                    if (onViewAll != null)
                      TextButton(
                        onPressed: onViewAll,
                        child: Row(
                          // Removed const
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'More',
                              style: Theme.of(context)
                                  .textTheme
                                  .bodyMedium
                                  ?.copyWith(
                                    color: Colors.grey,
                                    fontWeight: FontWeight.w700,
                                  ),
                            ),
                            const SizedBox(width: 4),
                            const Icon(Icons.arrow_forward_ios, size: 12),
                          ],
                        ),
                      ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 10),
            const Divider(height: 1, thickness: 0.5), // Added Divider
            const SizedBox(height: 16),
          ],
          if (expandChild) Expanded(child: child) else child,
        ],
      ),
    );
  }
}
