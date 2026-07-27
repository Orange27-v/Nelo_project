import 'package:nelo/screens/headers/headers.dart';
import 'package:nelo/widgets/contact_sync_modal.dart';

/// CUSTOMER Syncs.
///
/// Same three-tab layout and the same [SyncCard] as the business Syncs
/// screen — only the data and what the actions mean differ. A customer sends
/// requests to businesses, receives requests from businesses, and manages
/// completed mutual syncs.
class SyncsScreen extends StatefulWidget {
  final VoidCallback? onBack;

  const SyncsScreen({super.key, this.onBack});

  @override
  State<SyncsScreen> createState() => _SyncsScreenState();
}

class _SyncsScreenState extends State<SyncsScreen> {
  int _currentIndex = 0;
  late PageController _pageController;

  /// Businesses this customer has asked to sync with.
  final List<Map<String, dynamic>> _sentRequests = [
    {
      'name': 'Emeka Fashion',
      'location': 'Lagos Island',
      'category': 'Clothing',
      'mutualSyncs': 150,
      'date': '2026-02-02',
      'status': 'Pending',
      'image': 'https://images.unsplash.com/photo-1507003211169-0a1dd7228f2d?w=400&auto=format&fit=crop&q=80',
      'isVerified': true,
    },
    {
      'name': 'Gadget World',
      'location': 'Ikeja, Lagos',
      'category': 'Electronics',
      'mutualSyncs': 150,
      'date': '2026-02-01',
      'status': 'Pending',
      'image': 'https://images.unsplash.com/photo-1544005313-94ddf0286df2?w=400&auto=format&fit=crop&q=80',
      'isVerified': true,
    },
    {
      'name': 'The Book Nook',
      'location': 'Akoka, Lagos',
      'category': 'Books',
      'mutualSyncs': 150,
      'date': '2026-01-30',
      'status': 'Pending',
      'image': 'https://images.unsplash.com/photo-1586528116311-ad8dd3c8310d?w=400&auto=format&fit=crop&q=80',
      'isVerified': false,
    },
    {
      'name': 'Solar Tech',
      'location': 'Enugu, Nigeria',
      'category': 'Energy',
      'mutualSyncs': 150,
      'date': '2026-01-29',
      'status': 'Pending',
      'image': 'https://images.unsplash.com/photo-1531427186611-ecfd6d936c79?w=400&auto=format&fit=crop&q=80',
      'isVerified': true,
    },
  ];

  /// Businesses asking to sync with this customer.
  final List<Map<String, dynamic>> _receivedRequests = [
    {
      'name': 'Pet Haven',
      'location': 'Victoria Island',
      'category': 'Pets',
      'mutualSyncs': 150,
      'date': '2026-02-02',
      'status': 'Requested',
      'image': 'https://images.unsplash.com/photo-1534528741775-53994a69daeb?w=400&auto=format&fit=crop&q=80',
      'isVerified': true,
    },
    {
      'name': 'Home Decor Inc.',
      'location': 'Ikoyi, Lagos',
      'category': 'Home',
      'mutualSyncs': 150,
      'date': '2026-02-01',
      'status': 'Requested',
      'image': 'https://images.unsplash.com/photo-1517838277536-f5f99be501cd?w=400&auto=format&fit=crop&q=80',
      'isVerified': true,
    },
    {
      'name': 'Wellness Pharma',
      'location': 'Ibadan, Nigeria',
      'category': 'Health',
      'mutualSyncs': 150,
      'date': '2026-01-31',
      'status': 'Requested',
      'image': 'https://images.unsplash.com/photo-1501339847302-ac426a4a7cbb?w=400&auto=format&fit=crop&q=80',
      'isVerified': false,
    },
  ];

  /// Completed mutual syncs — the customer has been paid for these.
  final List<Map<String, dynamic>> _acceptedSyncs = [
    {
      'name': 'Anna\'s Bakery',
      'location': 'Ikeja, Lagos',
      'category': 'Food',
      'mutualSyncs': 150,
      'date': '2026-01-25',
      'status': 'Synced',
      'isFlagged': true,
      'image': 'https://images.unsplash.com/photo-1542838132-92c53300491e?w=400&auto=format&fit=crop&q=80',
      'isVerified': true,
    },
    {
      'name': 'D\'Fresh Logistics',
      'location': 'Surulere, Lagos',
      'category': 'Logistics',
      'mutualSyncs': 150,
      'date': '2026-01-22',
      'status': 'Synced',
      'isFlagged': false,
      'image': 'https://images.unsplash.com/photo-1486006920555-c77dce18193b?w=400&auto=format&fit=crop&q=80',
      'isVerified': true,
    },
    {
      'name': 'Tech Hub',
      'location': 'Yaba, Lagos',
      'category': 'Technology',
      'mutualSyncs': 150,
      'date': '2026-01-20',
      'status': 'Synced',
      'isFlagged': false,
      'image': 'https://images.unsplash.com/photo-1561181286-d3fee7d55364?w=400&auto=format&fit=crop&q=80',
      'isVerified': true,
    },
    {
      'name': 'Eco Pack',
      'location': 'Kano, Nigeria',
      'category': 'Packaging',
      'mutualSyncs': 150,
      'date': '2026-01-18',
      'status': 'Synced',
      'isFlagged': false,
      'image': 'https://images.unsplash.com/photo-1507003211169-0a1dd7228f2d?w=400&auto=format&fit=crop&q=80',
      'isVerified': false,
    },
  ];

  @override
  void initState() {
    super.initState();
    _pageController = PageController(initialPage: _currentIndex);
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

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Theme.of(context).scaffoldBackgroundColor,
      child: Column(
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
                  badgeCount: _sentRequests.length,
                ),
                AnimatedTab(
                  text: 'Requests Received',
                  isSelected: _currentIndex == 1,
                  onTap: () => _onTabPressed(1),
                  showBadge: true,
                  badgeCount: _receivedRequests.length,
                ),
                AnimatedTab(
                  text: 'Accepted Syncs',
                  isSelected: _currentIndex == 2,
                  onTap: () => _onTabPressed(2),
                  showBadge: true,
                  badgeCount: _acceptedSyncs.length,
                ),
              ],
            ),
          ),
          Expanded(
            child: PageView(
              controller: _pageController,
              onPageChanged: (index) => setState(() => _currentIndex = index),
              children: [
                _buildSyncList(_sentRequests, SyncCardVariant.sent),
                _buildSyncList(_receivedRequests, SyncCardVariant.received),
                _buildSyncList(_acceptedSyncs, SyncCardVariant.accepted),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSyncList(
      List<Map<String, dynamic>> syncs, SyncCardVariant variant) {
    final theme = Theme.of(context);

    if (syncs.isEmpty) {
      return Center(
        child: Text(
          'No syncs found.',
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
          ),
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: syncs.length,
      separatorBuilder: (context, index) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final sync = syncs[index];

        return SyncCard(
          sync: sync,
          variant: variant,
          onAccept: () => _handleAccept(sync),
          onDismiss: () => variant == SyncCardVariant.received
              ? _handleDecline(sync)
              : _handleCancel(sync),
          onFlag: () => FlagReasonSheet.show(
            context: context,
            subjectName: sync['name'],
            onSubmit: (reason) => _handleFlag(sync, reason),
          ),
        );
      },
    );
  }

  Future<void> _handleAccept(Map<String, dynamic> sync) async {
    await ContactSyncModal.show(context, sync);
  }

  void _handleDecline(Map<String, dynamic> sync) {
    AppBottomSheet.show(
      context: context,
      child: ConfirmationSheet(
        title: 'Decline Request',
        message:
            'Are you sure you want to decline this request from ${sync['name']}?',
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

  void _handleCancel(Map<String, dynamic> sync) {
    AppBottomSheet.show(
      context: context,
      child: ConfirmationSheet(
        title: 'Cancel Request',
        message:
            'Are you sure you want to cancel your request to ${sync['name']}?',
        confirmButtonText: 'Yes, Cancel',
        onConfirm: () {
          CustomSnackBar.show(
            context,
            message: 'Request cancelled',
            contentType: ContentType.help,
          );
        },
      ),
    );
  }

  Future<void> _handleFlag(Map<String, dynamic> sync, String reason) async {
    final navigator = Navigator.of(context);
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const LoadingModal(
        title: 'Submitting Flag',
        message: 'Processing your request...',
      ),
    );

    await Future.delayed(const Duration(seconds: 2));
    navigator.pop();

    if (!mounted) return;
    CustomSnackBar.show(
      context,
      message: 'Sync flagged successfully for: $reason',
      contentType: ContentType.success,
    );
  }
}
