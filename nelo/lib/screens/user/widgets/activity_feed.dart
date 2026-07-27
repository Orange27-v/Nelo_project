import 'package:nelo/screens/headers/headers.dart';
import 'package:nelo/screens/user/syncs_screen/syncs_screen.dart';

/// The Sync Requests list on the customer home screen.
///
/// A preview of the Requests Received tab, using the same [SyncCard] as the
/// Syncs and Discover screens. Capped at [limit] with a View All through to
/// the full screen.
class ActivityFeed extends StatelessWidget {
  /// How many requests to preview before View All.
  final int limit;

  const ActivityFeed({super.key, this.limit = 5});

  @override
  Widget build(BuildContext context) {
    const requests = kSyncRequests;
    final preview = requests.take(limit).toList();

    // No surrounding container: the sync cards are the cards. Wrapping them
    // in a ContentCard would nest a card inside a card.
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildHeader(context, requests.length),
        const SizedBox(height: 12),
        if (requests.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 32.0),
            child: NotFoundWidget(
              title: 'No Sync Requests',
              message: 'You have no new sync requests at the moment.',
            ),
          )
        else
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            padding: EdgeInsets.zero,
            itemCount: preview.length,
            separatorBuilder: (_, __) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              final request = preview[index];

              return SyncCard(
                sync: _asSyncData(request),
                variant: SyncCardVariant.received,
                onTap: () => AppBottomSheet.show(
                  context: context,
                  child: BusinessDetailsSheet(business: request),
                ),
                onAccept: () => _handleSync(context, request),
                onDismiss: () => _handleDecline(context, request),
              );
            },
          ),
      ],
    );
  }

  Widget _buildHeader(BuildContext context, int count) {
    final theme = Theme.of(context);

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Sync Requests', style: theme.textTheme.titleMedium),
            if (count > 0) ...[
              const SizedBox(width: 4),
              NotificationBadge(
                count: count,
                color: Colors.red,
                textColor: Colors.white,
              ),
            ],
          ],
        ),
        if (count > 0)
          TextButton(
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const SyncsScreen()),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'More',
                  style: theme.textTheme.bodyMedium?.copyWith(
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
    );
  }

  /// The request dataset stores a street `address`, and its `status` field is
  /// a list of stories rather than a badge label. Map one across and drop the
  /// other so the card renders correctly.
  Map<String, dynamic> _asSyncData(Map<String, dynamic> business) {
    return {
      ...business,
      'location': business['address'] ?? business['location'] ?? '',
      'status': null,
    };
  }

  Future<void> _handleSync(
      BuildContext context, Map<String, dynamic> business) async {
    final navigator = Navigator.of(context);

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const LoadingModal(
        title: 'Syncing business',
        message: 'Please wait...',
      ),
    );

    await Future.delayed(const Duration(seconds: 2));
    navigator.pop();

    if (!context.mounted) return;
    CustomSnackBar.show(
      context,
      message: '${business['name']} synced successfully',
      contentType: ContentType.success,
    );
  }

  void _handleDecline(BuildContext context, Map<String, dynamic> business) {
    AppBottomSheet.show(
      context: context,
      child: ConfirmationSheet(
        title: 'Decline Request',
        message: 'Are you sure you want to decline this sync request from '
            '${business['name']}?',
        confirmButtonText: 'Yes, Decline',
        onConfirm: () {
          CustomSnackBar.show(
            context,
            message: 'Request declined',
            contentType: ContentType.help,
          );
        },
      ),
    );
  }
}
