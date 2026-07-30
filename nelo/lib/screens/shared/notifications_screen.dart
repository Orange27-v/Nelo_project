import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:nelo/logic/blocs/notifications/notification_bloc.dart';
import 'package:nelo/logic/notification_router.dart';
import 'package:nelo/models/app_notification.dart';
import 'package:nelo/screens/headers/headers.dart';

/// The inbox.
///
/// Shared by both sides of the app. The server decides what belongs here based
/// on the profile the current token was minted for, so a merchant never opens
/// this to "your reward cleared" — the filtering is not done here and could
/// not be talked into leaking by a crafted response.
class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({
    super.key,
    this.accent = kPrimaryColor,
    this.isBusiness = false,
  });

  final Color accent;

  /// Which dashboard is underneath, so a tap moves the right set of tabs.
  final bool isBusiness;

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  @override
  void initState() {
    super.initState();
    context.read<NotificationBloc>().add(const NotificationsRequested());
  }

  Future<void> _refresh() async {
    context
        .read<NotificationBloc>()
        .add(const NotificationsRequested(silent: true));

    await context
        .read<NotificationBloc>()
        .stream
        .firstWhere((state) => !state.isLoading);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return BlocConsumer<NotificationBloc, NotificationState>(
      listenWhen: (previous, current) =>
          current.message != null && previous.message != current.message,
      listener: (context, state) => AppToast.show(
        context,
        message: state.message!,
        type: ToastType.error,
      ),
      builder: (context, state) => Scaffold(
        backgroundColor: theme.scaffoldBackgroundColor,
        appBar: CustomAppBar(
          title: 'Notifications',
          showBackButton: true,
          onBackButtonPressed: () => Navigator.of(context).pop(),
          actions: [
            if (state.hasUnread)
              TextButton(
                onPressed: () => context
                    .read<NotificationBloc>()
                    .add(const AllNotificationsRead()),
                child: const Text('Mark all read'),
              ),
          ],
        ),
        body: switch (state.status) {
          NotificationStatus.initial || NotificationStatus.loading =>
            const Center(child: CircularProgressIndicator()),
          NotificationStatus.failed => _CouldNotLoad(
              message: state.message ?? 'Check your connection and try again.',
              onRetry: () => context
                  .read<NotificationBloc>()
                  .add(const NotificationsRequested()),
            ),
          NotificationStatus.ready => state.notifications.isEmpty
              ? RefreshIndicator(
                  onRefresh: _refresh,
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    children: const [
                      SizedBox(height: 100),
                      Padding(
                        padding: EdgeInsets.symmetric(horizontal: 32),
                        child: NotFoundWidget(
                          title: 'Nothing yet',
                          message: 'Syncs, rewards and withdrawals will show '
                              'up here.',
                        ),
                      ),
                    ],
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _refresh,
                  child: ListView.separated(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    physics: const AlwaysScrollableScrollPhysics(),
                    itemCount: state.notifications.length,
                    separatorBuilder: (_, __) => Divider(
                      height: 1,
                      color: theme.dividerColor.withValues(alpha: 0.4),
                    ),
                    itemBuilder: (context, index) => _Row(
                      notification: state.notifications[index],
                      accent: widget.accent,
                      isBusiness: widget.isBusiness,
                    ),
                  ),
                ),
        },
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({
    required this.notification,
    required this.accent,
    required this.isBusiness,
  });

  final AppNotification notification;
  final Color accent;

  /// Which set of tabs a tap should move. The server has already scoped the
  /// notification to one profile; this is only about which navigator to use.
  final bool isBusiness;

  /// Roughly when, in the fewest words that are still true.
  static String _ago(DateTime at) {
    final elapsed = DateTime.now().difference(at);

    if (elapsed.inMinutes < 1) return 'Just now';
    if (elapsed.inMinutes < 60) return '${elapsed.inMinutes}m ago';
    if (elapsed.inHours < 24) return '${elapsed.inHours}h ago';
    if (elapsed.inDays < 7) return '${elapsed.inDays}d ago';

    return DateFormat('d MMM').format(at);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isUnread = notification.isUnread;

    return InkWell(
      onTap: () {
        context.read<NotificationBloc>().add(NotificationRead(notification.id));

        final route = notification.route;

        if (route == null || route.isEmpty) return;

        // Leave the inbox first, then move the tab underneath it — otherwise
        // the destination changes behind a screen still covering it.
        Navigator.of(context).pop();

        NotificationRouter.go(
          context,
          route: route,
          isBusiness: isBusiness,
        );
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        color: isUnread ? accent.withValues(alpha: 0.04) : null,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // A dot rather than bold-only: unread has to survive somebody
            // having the system font weight turned up.
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: isUnread ? accent : Colors.transparent,
                  shape: BoxShape.circle,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    notification.title,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight:
                          isUnread ? FontWeight.bold : FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    notification.body,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color:
                          theme.colorScheme.onSurface.withValues(alpha: 0.65),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Text(
              _ago(notification.createdAt),
              style: theme.textTheme.labelSmall?.copyWith(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.45),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CouldNotLoad extends StatelessWidget {
  const _CouldNotLoad({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.cloud_off_rounded,
              size: 48,
              color: theme.colorScheme.onSurface.withValues(alpha: 0.3),
            ),
            const SizedBox(height: 16),
            Text(
              message,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyLarge?.copyWith(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
              ),
            ),
            const SizedBox(height: 20),
            CustomButton.primary(text: 'Try again', onPressed: onRetry),
          ],
        ),
      ),
    );
  }
}
