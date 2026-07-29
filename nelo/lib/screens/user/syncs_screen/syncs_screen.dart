import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:nelo/data/api_exception.dart';
import 'package:nelo/data/repositories/sync_repository.dart';
import 'package:nelo/logic/blocs/home/home_bloc.dart';
import 'package:nelo/logic/blocs/sync/sync_bloc.dart';
import 'package:nelo/models/connection.dart' as models;
import 'package:nelo/models/sync_request.dart';
import 'package:nelo/screens/headers/headers.dart';
import 'package:nelo/services/device_contacts.dart';
import 'package:nelo/widgets/contact_sync_modal.dart';

/// CUSTOMER Syncs.
///
/// Three tabs, three different commitments. A request sent costs nothing and
/// can be withdrawn; a request received is the only place a reward opens; an
/// accepted sync is money already running against a clock, which is why the
/// only destructive action on that tab asks the server what it costs before
/// it asks the person to confirm.
class SyncsScreen extends StatefulWidget {
  final VoidCallback? onBack;

  const SyncsScreen({super.key, this.onBack});

  @override
  State<SyncsScreen> createState() => _SyncsScreenState();
}

class _SyncsScreenState extends State<SyncsScreen> {
  int _currentIndex = 0;
  late PageController _pageController;

  @override
  void initState() {
    super.initState();
    _pageController = PageController(initialPage: _currentIndex);
    context.read<SyncBloc>().add(const SyncsRequested());
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _onTabPressed(int index) {
    setState(() => _currentIndex = index);
    _pageController.animateToPage(
      index,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
    );
  }

  void _refresh() {
    context.read<SyncBloc>().add(const SyncsRequested(silent: true));
    // The badge and the pending figure on Home both move when a sync does.
    context.read<HomeBloc>().add(const HomeRequested(silent: true));
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Theme.of(context).scaffoldBackgroundColor,
      child: BlocConsumer<SyncBloc, SyncState>(
        listenWhen: (previous, current) =>
            current.message != null && previous.message != current.message,
        listener: (context, state) => AppToast.show(
          context,
          message: state.message!,
          type: ToastType.info,
        ),
        builder: (context, state) => Column(
          children: [
            CustomAppBar(
              title: 'My Syncs',
              showBackButton: widget.onBack != null,
              onBackButtonPressed: widget.onBack,
              showDefaultActions: true,
            ),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              padding:
                  const EdgeInsets.symmetric(horizontal: 16.0, vertical: 16.0),
              child: Row(
                children: [
                  AnimatedTab(
                    text: 'Requests Sent',
                    isSelected: _currentIndex == 0,
                    onTap: () => _onTabPressed(0),
                    showBadge: true,
                    badgeCount: state.sent.length,
                  ),
                  AnimatedTab(
                    text: 'Requests Received',
                    isSelected: _currentIndex == 1,
                    onTap: () => _onTabPressed(1),
                    showBadge: true,
                    badgeCount: state.awaitingYou.length,
                  ),
                  AnimatedTab(
                    text: 'Accepted Syncs',
                    isSelected: _currentIndex == 2,
                    onTap: () => _onTabPressed(2),
                    showBadge: true,
                    badgeCount: state.active.length,
                  ),
                ],
              ),
            ),
            Expanded(
              child: state.status == SyncStatus.failed
                  ? _CouldNotLoad(
                      message: state.message ??
                          'Check your connection and try again.',
                      onRetry: () =>
                          context.read<SyncBloc>().add(const SyncsRequested()),
                    )
                  : PageView(
                      controller: _pageController,
                      onPageChanged: (index) =>
                          setState(() => _currentIndex = index),
                      children: [
                        _requests(
                          state.sent,
                          SyncCardVariant.sent,
                          state.isLoading,
                          empty: 'You have not asked anyone to sync yet.',
                        ),
                        _requests(
                          state.awaitingYou,
                          SyncCardVariant.received,
                          state.isLoading,
                          empty: 'No businesses are waiting on you.',
                        ),
                        _connections(state),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _requests(
    List<SyncRequest> requests,
    SyncCardVariant variant,
    bool isLoading, {
    required String empty,
  }) {
    if (requests.isEmpty) return _Empty(message: empty, isLoading: isLoading);

    return RefreshIndicator(
      onRefresh: _pullToRefresh,
      child: ListView.separated(
        padding: const EdgeInsets.all(16),
        physics: const AlwaysScrollableScrollPhysics(),
        itemCount: requests.length,
        separatorBuilder: (_, __) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          final request = requests[index];

          return SyncCard(
            sync: request.toCardData(),
            variant: variant,
            onAccept: variant == SyncCardVariant.received
                ? () => _accept(request)
                : null,
            onDismiss: () => _withdraw(request, variant),
          );
        },
      ),
    );
  }

  Widget _connections(SyncState state) {
    final connections = state.active;

    if (connections.isEmpty) {
      return _Empty(
        message: 'Nothing synced yet. Accept a request, or find a business '
            'on Discover.',
        isLoading: state.isLoading,
      );
    }

    final unwritten = state.unwritten.map((c) => c.id).toSet();

    return RefreshIndicator(
      onRefresh: _pullToRefresh,
      child: ListView.separated(
        padding: const EdgeInsets.all(16),
        physics: const AlwaysScrollableScrollPhysics(),
        itemCount: connections.length,
        separatorBuilder: (_, __) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          final connection = connections[index];

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SyncCard(
                sync: connection.toCardData(),
                variant: SyncCardVariant.accepted,
                onFlag: () => FlagReasonSheet.show(
                  context: context,
                  subjectName: connection.counterparty.name,
                  onSubmit: (reason) => _flag(connection, reason),
                ),
                onUnsync: () => _unsync(connection),
              ),
              if (unwritten.contains(connection.id))
                _NotSaved(connection: connection, onSaved: _refresh),
            ],
          );
        },
      ),
    );
  }

  Future<void> _pullToRefresh() async {
    _refresh();

    await context
        .read<SyncBloc>()
        .stream
        .firstWhere((state) => !state.isLoading);
  }

  Future<void> _accept(SyncRequest request) async {
    final changed = await ContactSyncModal.accept(
      context,
      requestId: request.id,
      businessName: request.counterparty.name,
    );

    if (changed == true && mounted) _refresh();
  }

  /// Declining somebody else's ask and withdrawing your own are the same call
  /// — the request stops being pending — but they are not the same sentence,
  /// and the confirmation should say which one is happening.
  void _withdraw(SyncRequest request, SyncCardVariant variant) {
    final isIncoming = variant == SyncCardVariant.received;
    final name = request.counterparty.name;
    final bloc = context.read<SyncBloc>();

    AppBottomSheet.show(
      context: context,
      child: ConfirmationSheet(
        title: isIncoming ? 'Decline request' : 'Withdraw request',
        message: isIncoming
            ? 'Decline the request from $name? Nothing is exchanged and you '
                'can still sync with them later.'
            : 'Withdraw your request to $name? You can ask again any time.',
        confirmButtonText: isIncoming ? 'Yes, decline' : 'Yes, withdraw',
        onConfirm: () => bloc.add(SyncDeclined(request.id)),
      ),
    );
  }

  /// Breaking a connection the customer chose to keep.
  ///
  /// R6 — the cost is stated before the tap, and it comes from the server so
  /// the warning and the consequence cannot disagree. The amount is not read
  /// off the card: a reward that cleared an hour ago is no longer at risk, and
  /// telling somebody they are about to lose money they already have would be
  /// its own kind of wrong.
  Future<void> _unsync(models.Connection connection) async {
    final bloc = context.read<SyncBloc>();
    final name = connection.counterparty.name;

    models.UnsyncPreview preview;

    try {
      preview = await context.read<SyncRepository>().unsyncPreview(
            connection.id,
          );
    } on ApiException catch (error) {
      if (!mounted) return;

      AppToast.show(context, message: error.message, type: ToastType.error);

      return;
    }

    if (!mounted) return;

    final message = preview.forfeitsReward
        ? 'Unsyncing $name removes them from your contacts. Your '
            '${preview.amount.formatGrouped()} for this connection has not cleared '
            'yet, so you will lose it.'
        : 'Unsync from $name? They will be removed from your contacts.';

    AppBottomSheet.show(
      context: context,
      child: ConfirmationSheet(
        title: 'Unsync',
        message: message,
        confirmButtonText: 'Yes, unsync',
        onConfirm: () {
          bloc.add(ConnectionUnsynced(connection.id));
          _refresh();
        },
      ),
    );
  }

  void _flag(models.Connection connection, String reason) {
    context.read<SyncBloc>().add(ConnectionFlagged(
          connectionId: connection.id,
          reason: reason,
        ));
  }
}

/// A connection with no contact on this device.
///
/// Happens when the merchant accepted while the app was closed, or when the
/// contacts permission was refused at the time. The reward is running and the
/// merchant has been charged, so this is worth saying out loud rather than
/// fixing quietly behind somebody's back.
class _NotSaved extends StatelessWidget {
  const _NotSaved({required this.connection, required this.onSaved});

  final models.Connection connection;
  final VoidCallback onSaved;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Row(
        children: [
          Icon(
            Icons.contact_page_outlined,
            size: 18,
            color: theme.colorScheme.error,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Not saved to your contacts yet.',
              style: theme.textTheme.labelSmall?.copyWith(
                color: theme.colorScheme.error,
              ),
            ),
          ),
          TextButton(
            onPressed: () => _save(context),
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  Future<void> _save(BuildContext context) async {
    final contacts = context.read<DeviceContacts>();

    try {
      await contacts.write(connection);

      if (context.mounted) {
        AppToast.show(
          context,
          message: '${connection.counterparty.name} saved to your contacts.',
          type: ToastType.success,
        );
      }

      onSaved();
    } on ContactWriteException catch (error) {
      if (context.mounted) {
        AppToast.show(
          context,
          message: error.message,
          type: ToastType.error,
        );
      }
    }
  }
}

class _Empty extends StatelessWidget {
  const _Empty({required this.message, required this.isLoading});

  final String message;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: NotFoundWidget(title: 'Nothing here', message: message),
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
