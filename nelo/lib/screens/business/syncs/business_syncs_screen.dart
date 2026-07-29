import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:nelo/logic/blocs/business/business_home_bloc.dart';
import 'package:nelo/logic/blocs/business/business_syncs_bloc.dart';
import 'package:nelo/models/connection.dart' as models;
import 'package:nelo/models/sync_request.dart';
import 'package:nelo/screens/business/widgets/business_app_bar_actions.dart';
import 'package:nelo/screens/headers/headers.dart';

/// BUSINESS syncs.
///
/// The customer's screen with the money reversed. Accepting here charges the
/// merchant ₦36 and hands over the customer's number, which is why the cost is
/// named on the confirmation and the contact write is treated as the point of
/// the transaction rather than a side effect of it.
class BusinessSyncsScreen extends StatefulWidget {
  const BusinessSyncsScreen({super.key});

  @override
  State<BusinessSyncsScreen> createState() => _BusinessSyncsScreenState();
}

class _BusinessSyncsScreenState extends State<BusinessSyncsScreen> {
  int _currentIndex = 0;
  late PageController _pageController;

  @override
  void initState() {
    super.initState();
    _pageController = PageController(initialPage: _currentIndex);
    context.read<BusinessSyncsBloc>().add(const BusinessSyncsRequested());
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
    context
        .read<BusinessSyncsBloc>()
        .add(const BusinessSyncsRequested(silent: true));

    // Accepting spends money and adds a customer, so both dashboard figures
    // move with it.
    context
        .read<BusinessHomeBloc>()
        .add(const BusinessHomeRequested(silent: true));
  }

  Future<void> _pullToRefresh() async {
    _refresh();

    await context
        .read<BusinessSyncsBloc>()
        .stream
        .firstWhere((state) => !state.isLoading);
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<BusinessSyncsBloc, BusinessSyncsState>(
      listenWhen: (previous, current) =>
          (current.message != null && previous.message != current.message) ||
          (current.writeFailure != null &&
              previous.writeFailure != current.writeFailure),
      listener: (context, state) {
        final writeFailure = state.writeFailure;

        AppToast.show(
          context,
          message: writeFailure ?? state.message!,
          type: writeFailure != null ? ToastType.error : ToastType.info,
        );
      },
      builder: (context, state) => Material(
        color: Theme.of(context).scaffoldBackgroundColor,
        child: Column(
          children: [
            const CustomAppBar(
              title: 'Syncs',
              showBackButton: false,
              actions: [BusinessAppBarActions()],
            ),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              padding:
                  const EdgeInsets.symmetric(horizontal: 16.0, vertical: 16.0),
              child: Row(
                children: [
                  AnimatedTab(
                    text: 'Requests sent',
                    isSelected: _currentIndex == 0,
                    onTap: () => _onTabPressed(0),
                    showBadge: true,
                    badgeCount: state.sent.length,
                  ),
                  AnimatedTab(
                    text: 'Requests received',
                    isSelected: _currentIndex == 1,
                    onTap: () => _onTabPressed(1),
                    showBadge: true,
                    badgeCount: state.awaitingYou.length,
                  ),
                  AnimatedTab(
                    text: 'Synced customers',
                    isSelected: _currentIndex == 2,
                    onTap: () => _onTabPressed(2),
                    showBadge: true,
                    badgeCount: state.active.length,
                  ),
                ],
              ),
            ),
            Expanded(
              child: state.status == BusinessSyncsStatus.failed
                  ? _CouldNotLoad(
                      message: state.message ??
                          'Check your connection and try again.',
                      onRetry: () => context
                          .read<BusinessSyncsBloc>()
                          .add(const BusinessSyncsRequested()),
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
                          empty: 'You have not asked anyone yet. Find '
                              'customers in your categories to get started.',
                        ),
                        _requests(
                          state.awaitingYou,
                          SyncCardVariant.received,
                          state.isLoading,
                          empty: 'No customers are waiting on you.',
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
            accent: kBusinessAccent,
            onAccept: variant == SyncCardVariant.received
                ? () => _accept(request)
                : null,
            onDismiss: () => _withdraw(request, variant),
          );
        },
      ),
    );
  }

  Widget _connections(BusinessSyncsState state) {
    final connections = state.active;

    if (connections.isEmpty) {
      return _Empty(
        message: 'No customers synced yet.',
        isLoading: state.isLoading,
      );
    }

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
                accent: kBusinessAccent,
                onFlag: () => FlagReasonSheet.show(
                  context: context,
                  subjectName: connection.counterparty.name,
                  onSubmit: (reason) => context
                      .read<BusinessSyncsBloc>()
                      .add(BusinessConnectionFlagged(
                        connectionId: connection.id,
                        reason: reason,
                      )),
                ),
                onUnsync: () => _remove(connection),
              ),
              if (state.unwritten.contains(connection.id))
                _NotSaved(connectionId: connection.id),
            ],
          );
        },
      ),
    );
  }

  /// Accepting is the charge.
  ///
  /// R2 — the price is named before the tap, not discovered on the wallet
  /// screen afterwards. The figure comes from the dashboard payload so the
  /// confirmation and the ledger cannot disagree about what a sync costs.
  void _accept(SyncRequest request) {
    final bloc = context.read<BusinessSyncsBloc>();
    final price = context.read<BusinessHomeBloc>().state.wallet.syncPrice;

    AppBottomSheet.show(
      context: context,
      child: ConfirmationSheet(
        title: 'Accept sync',
        message: 'Accepting costs ${price.formatGrouped()} and saves '
            '${request.counterparty.name} to your contacts. They receive your '
            'number too.',
        confirmButtonText: 'Yes, accept',
        onConfirm: () {
          bloc.add(BusinessSyncAccepted(request.id));
          _refresh();
        },
      ),
    );
  }

  void _withdraw(SyncRequest request, SyncCardVariant variant) {
    final isIncoming = variant == SyncCardVariant.received;
    final name = request.counterparty.name;
    final bloc = context.read<BusinessSyncsBloc>();

    AppBottomSheet.show(
      context: context,
      child: ConfirmationSheet(
        title: isIncoming ? 'Decline request' : 'Withdraw request',
        message: isIncoming
            ? 'Decline $name? Nothing is charged and you can sync with them '
                'later.'
            : 'Withdraw your request to $name? You can ask again any time.',
        confirmButtonText: isIncoming ? 'Yes, decline' : 'Yes, withdraw',
        onConfirm: () => bloc.add(BusinessSyncDeclined(request.id)),
      ),
    );
  }

  /// Removing does not refund.
  ///
  /// A business that could take a connection, drop it inside the clearance
  /// window and get its money back would be paying nothing for the contact it
  /// already saved — so the customer keeps their reward, and the confirmation
  /// says so rather than letting it be a surprise.
  void _remove(models.Connection connection) {
    final bloc = context.read<BusinessSyncsBloc>();

    AppBottomSheet.show(
      context: context,
      child: ConfirmationSheet(
        title: 'Remove customer',
        message: 'Remove ${connection.counterparty.name}? You will not be '
            'refunded, and their reward for this connection still stands.',
        confirmButtonText: 'Yes, remove',
        onConfirm: () => bloc.add(BusinessConnectionRemoved(connection.id)),
      ),
    );
  }
}

/// A connection whose contact never reached this device.
class _NotSaved extends StatelessWidget {
  const _NotSaved({required this.connectionId});

  final int connectionId;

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
              style: theme.textTheme.labelSmall
                  ?.copyWith(color: theme.colorScheme.error),
            ),
          ),
          TextButton(
            onPressed: () => context
                .read<BusinessSyncsBloc>()
                .add(BusinessContactWriteRetried(connectionId)),
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty({required this.message, required this.isLoading});

  final String message;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    if (isLoading) return const Center(child: CircularProgressIndicator());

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
