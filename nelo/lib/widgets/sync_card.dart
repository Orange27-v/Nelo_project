import 'package:nelo/screens/headers/headers.dart';

/// Which side of a sync relationship a card represents.
///
/// The card body is identical in all three; only the trailing actions differ.
enum SyncCardVariant {
  /// You asked them — you can cancel.
  sent,

  /// They asked you — you can accept or decline.
  received,

  /// Mutual sync completed — you can flag it.
  accepted,

  /// Browsing: no relationship yet, one action to send a request.
  discover,
}

/// The sync card, shared by the business and customer Syncs screens.
///
/// Extracted from the business screen so both sides render byte-identical
/// cards and cannot drift apart. Everything role-specific — the data, the
/// tab labels, what the actions actually do — stays with the caller.
class SyncCard extends StatelessWidget {
  /// Expects: name, image, category, location, status,
  /// isVerified, isFlagged. All except `name` are optional.
  final Map<String, dynamic> sync;

  final SyncCardVariant variant;

  /// Accept a received request, or send one from the discover variant.
  final VoidCallback? onAccept;

  /// Decline a received request, or cancel a sent one.
  final VoidCallback? onDismiss;

  /// Flag a completed sync. Accepted variant only.
  final VoidCallback? onFlag;

  /// Break a completed sync. Accepted variant only, and only rendered when
  /// provided — the business side has no equivalent action.
  final VoidCallback? onUnsync;

  /// Opens detail. Whole card is tappable when provided.
  final VoidCallback? onTap;

  final Color accent;

  const SyncCard({
    super.key,
    required this.sync,
    required this.variant,
    this.onAccept,
    this.onDismiss,
    this.onFlag,
    this.onUnsync,
    this.onTap,
    this.accent = kPrimaryColor,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final isFlagged = sync['isFlagged'] ?? false;
    final name = (sync['name'] ?? '').toString();
    final location = (sync['location'] ?? '').toString();
    final category = (sync['category'] ?? 'N/A').toString();
    // Shown only when the server actually sent one. There is no default:
    // "150 mutual syncs" under every card is social proof nobody earned, and
    // a number that decides whether somebody trusts a stranger with their
    // phone number is not one to invent.
    final mutualSyncs = sync['mutualSyncs'];

    final card = AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: isFlagged
              ? Colors.orange.withValues(alpha: 0.3)
              : accent.withValues(alpha: 0.15),
          width: isFlagged ? 1.5 : 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          _buildAvatar(context, name),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: accent.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        category.toUpperCase(),
                        style: theme.textTheme.labelSmall?.copyWith(
                          fontSize: 8,
                          color: accent,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
                if (location.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    location,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: colorScheme.onSurface.withValues(alpha: 0.5),
                    ),
                  ),
                ],
                if (mutualSyncs is int) ...[
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Icon(Icons.people_outline,
                          size: 10,
                          color: colorScheme.onSurface.withValues(alpha: 0.4)),
                      const SizedBox(width: 4),
                      Text(
                        '$mutualSyncs mutual syncs',
                        style: theme.textTheme.labelSmall?.copyWith(
                          fontSize: 9,
                          color: colorScheme.onSurface.withValues(alpha: 0.4),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          _buildActions(context, isFlagged),
        ],
      ),
    );

    if (onTap == null) return card;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: card,
    );
  }

  Widget _buildAvatar(BuildContext context, String name) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final image = sync['image'];

    return Stack(
      alignment: Alignment.center,
      children: [
        Container(
          width: 52,
          height: 52,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border:
                Border.all(color: accent.withValues(alpha: 0.2), width: 2),
          ),
          child: Padding(
            padding: const EdgeInsets.all(2.0),
            child: NeloAvatar(
              name: name,
              imageUrl: image is String ? image : null,
              size: 44,
              accent: accent,
            ),
          ),
        ),
        if (sync['isVerified'] == true)
          Positioned(
            right: 0,
            bottom: 0,
            child: Container(
              padding: const EdgeInsets.all(2),
              decoration: BoxDecoration(
                color: accent,
                shape: BoxShape.circle,
                border: Border.all(color: colorScheme.surface, width: 1.5),
              ),
              child: const Icon(Icons.check, size: 8, color: Colors.white),
            ),
          ),
      ],
    );
  }

  Widget _buildActions(BuildContext context, bool isFlagged) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        if (variant == SyncCardVariant.accepted) ...[
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (onUnsync != null) ...[
                GestureDetector(
                  onTap: onUnsync,
                  child: Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: Colors.red.withValues(alpha: 0.1),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.link_off,
                      color: Colors.red.withValues(alpha: 0.7),
                      size: 14,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
              ],
              GestureDetector(
                onTap: onFlag,
                child: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: Colors.green.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    isFlagged ? Icons.flag : Icons.flag_outlined,
                    color: isFlagged ? Colors.orange : theme.dividerColor,
                    size: 14,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          _buildStatusBadge(context, 'Synced', isPending: false),
        ] else if (variant == SyncCardVariant.discover)
          // Nothing to cancel or decline yet — one action, send the request.
          IconButton(
            icon: SvgPicture.asset(
              'assets/images/icons/sync.svg',
              height: 18,
              colorFilter: ColorFilter.mode(accent, BlendMode.srcIn),
            ),
            onPressed: onAccept,
            constraints: const BoxConstraints(),
            padding: const EdgeInsets.all(8),
            tooltip: 'Sync',
          )
        else if (variant == SyncCardVariant.received)
          Row(
            children: [
              IconButton(
                icon: SvgPicture.asset(
                  'assets/images/icons/sync.svg',
                  height: 16,
                  colorFilter: ColorFilter.mode(accent, BlendMode.srcIn),
                ),
                onPressed: onAccept,
                constraints: const BoxConstraints(),
                padding: const EdgeInsets.all(8),
              ),
              IconButton(
                icon: const Icon(Icons.close_rounded,
                    color: Colors.red, size: 20),
                onPressed: onDismiss,
                constraints: const BoxConstraints(),
                padding: const EdgeInsets.all(8),
              ),
            ],
          )
        else
          Row(
            children: [
              IconButton(
                icon: const Icon(Icons.close_rounded,
                    color: Colors.red, size: 20),
                onPressed: onDismiss,
                constraints: const BoxConstraints(),
                padding: const EdgeInsets.all(8),
              ),
              _buildStatusBadge(
                context,
                (sync['status'] ?? 'Pending').toString(),
                isPending: true,
              ),
            ],
          ),
      ],
    );
  }

  Widget _buildStatusBadge(BuildContext context, String status,
      {required bool isPending}) {
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: isPending
            ? Colors.orange.withValues(alpha: 0.1)
            : Colors.green.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        status,
        style: theme.textTheme.labelSmall?.copyWith(
          fontSize: 7,
          color: isPending ? Colors.orange : Colors.green,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}
