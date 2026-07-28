import 'package:nelo/screens/headers/headers.dart';
import 'package:nelo/screens/business/widgets/business_app_bar_actions.dart';

class BusinessSyncsScreen extends StatefulWidget {
  const BusinessSyncsScreen({super.key});

  @override
  State<BusinessSyncsScreen> createState() => _BusinessSyncsScreenState();
}

class _BusinessSyncsScreenState extends State<BusinessSyncsScreen>
    with SingleTickerProviderStateMixin {
  int _currentIndex = 0;
  late PageController _pageController;

  final List<Map<String, dynamic>> _sentRequests = [
    {
      'name': 'Gadget Galaxy',
      'location': 'Ikeja, Lagos',
      'interests': ['Electronics', 'Gadgets'],
      'category': 'Retailer',
      'mutualSyncs': 150,
      'date': '2026-02-01',
      'status': 'Pending',
      'image': 'https://images.unsplash.com/photo-1507003211169-0a1dd7228f2d?w=400&auto=format&fit=crop&q=80',
      'isVerified': true,
    },
    {
      'name': 'Wellness Pharma',
      'location': 'Ibadan, Nigeria',
      'interests': ['Health', 'Medical'],
      'category': 'Supplier',
      'mutualSyncs': 150,
      'date': '2026-01-30',
      'status': 'Pending',
      'image': 'https://images.unsplash.com/photo-1544005313-94ddf0286df2?w=400&auto=format&fit=crop&q=80',
      'isVerified': true,
    },
    {
      'name': 'BuildRight',
      'location': 'Alaba, Lagos',
      'interests': ['Tools'],
      'category': 'Wholesaler',
      'mutualSyncs': 150,
      'date': '2026-01-29',
      'status': 'Pending',
      'image': 'https://images.unsplash.com/photo-1586528116311-ad8dd3c8310d?w=400&auto=format&fit=crop&q=80',
      'isVerified': false,
    },
    {
      'name': 'Solar Tech',
      'location': 'Enugu, Nigeria',
      'interests': ['Energy', 'Solar'],
      'category': 'Service',
      'mutualSyncs': 150,
      'date': '2026-01-28',
      'status': 'Pending',
      'image': 'https://images.unsplash.com/photo-1531427186611-ecfd6d936c79?w=400&auto=format&fit=crop&q=80',
      'isVerified': true,
    },
    {
      'name': 'Eco Pack',
      'location': 'Kano, Nigeria',
      'interests': ['Packaging'],
      'category': 'Supplier',
      'mutualSyncs': 150,
      'date': '2026-01-27',
      'status': 'Pending',
      'image': 'https://images.unsplash.com/photo-1534528741775-53994a69daeb?w=400&auto=format&fit=crop&q=80',
      'isVerified': false,
    },
    {
      'name': 'Swift Logistics',
      'location': 'Lagos, Nigeria',
      'interests': ['Delivery'],
      'category': 'Service',
      'mutualSyncs': 150,
      'date': '2026-01-26',
      'status': 'Pending',
      'image': 'https://images.unsplash.com/photo-1517838277536-f5f99be501cd?w=400&auto=format&fit=crop&q=80',
      'isVerified': true,
    },
  ];

  final List<Map<String, dynamic>> _receivedRequests = [
    {
      'name': 'Chidi Azuike',
      'location': 'Surulere, Lagos',
      'interests': ['Tech', 'SaaS'],
      'category': 'Developer',
      'mutualSyncs': 150,
      'date': '2026-02-02',
      'status': 'Requested',
      'image': 'https://i.pravatar.cc/150?u=chidi',
      'isVerified': true,
    },
    {
      'name': 'Sarah Alabi',
      'location': 'Ikeja, Lagos',
      'interests': ['Fashion', 'Retail'],
      'category': 'Designer',
      'mutualSyncs': 150,
      'date': '2026-02-01',
      'status': 'Requested',
      'image': 'https://i.pravatar.cc/150?u=sarah',
      'isVerified': true,
    },
    {
      'name': 'Pet Haven',
      'location': 'Victoria Island',
      'interests': ['Pets', 'Care'],
      'category': 'Retailer',
      'mutualSyncs': 150,
      'date': '2026-02-01',
      'status': 'Requested',
      'image': 'https://images.unsplash.com/photo-1501339847302-ac426a4a7cbb?w=400&auto=format&fit=crop&q=80',
      'isVerified': true,
    },
    {
      'name': 'Tunde Ednut',
      'location': 'Abuja, Nigeria',
      'interests': ['Media'],
      'category': 'Creator',
      'mutualSyncs': 150,
      'date': '2026-01-31',
      'status': 'Requested',
      'image': 'https://i.pravatar.cc/150?u=tunde',
      'isVerified': true,
    },
  ];

  final List<Map<String, dynamic>> _acceptedSyncs = [
    {
      'name': 'Emeka Fashion',
      'location': 'Lagos Island',
      'interests': ['Clothing'],
      'category': 'Retailer',
      'mutualSyncs': 150,
      'date': '2026-01-25',
      'status': 'Synced',
      'isFlagged': true,
      'image': 'https://images.unsplash.com/photo-1542838132-92c53300491e?w=400&auto=format&fit=crop&q=80',
      'isVerified': true,
    },
    {
      'name': 'Jessica Pearson',
      'location': 'Lekki Phase 1',
      'interests': ['Legal'],
      'category': 'Consultant',
      'mutualSyncs': 150,
      'date': '2026-01-20',
      'status': 'Synced',
      'isFlagged': false,
      'image': 'https://i.pravatar.cc/150?u=jessica',
      'isVerified': true,
    },
    {
      'name': 'Anna\'s Bakery',
      'location': 'Ikeja, Lagos',
      'interests': ['Bakery'],
      'category': 'Food',
      'mutualSyncs': 150,
      'date': '2026-01-18',
      'status': 'Synced',
      'isFlagged': true,
      'image': 'https://images.unsplash.com/photo-1486006920555-c77dce18193b?w=400&auto=format&fit=crop&q=80',
      'isVerified': true,
    },
    {
      'name': 'Mike Ross',
      'location': 'Victoria Island',
      'interests': ['Law'],
      'category': 'Researcher',
      'mutualSyncs': 150,
      'date': '2026-01-15',
      'status': 'Synced',
      'isFlagged': false,
      'image': 'https://i.pravatar.cc/150?u=mike',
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
    setState(() {
      _currentIndex = index;
    });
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
          const CustomAppBar(
            title: 'Network Syncs',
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
              onPageChanged: (index) {
                setState(() {
                  _currentIndex = index;
                });
              },
              children: [
                _buildSyncList(_sentRequests, isPending: true),
                _buildSyncList(_receivedRequests, isPending: true),
                _buildSyncList(_acceptedSyncs, isPending: false),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSyncList(List<Map<String, dynamic>> syncs,
      {required bool isPending}) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    if (syncs.isEmpty) {
      return Center(
        child: Text(
          'No syncs found.',
          style: theme.textTheme.bodyMedium?.copyWith(
            color: colorScheme.onSurface.withValues(alpha: 0.5),
          ),
        ),
      );
    }

    final variant = switch (_currentIndex) {
      0 => SyncCardVariant.sent,
      1 => SyncCardVariant.received,
      _ => SyncCardVariant.accepted,
    };

    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: syncs.length,
      separatorBuilder: (context, index) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final sync = syncs[index];

        return SyncCard(
          sync: sync,
          variant: variant,
          onAccept: () => _handleSync(context, sync),
          onDismiss: () => variant == SyncCardVariant.received
              ? _handleDecline(context, sync)
              : _handleCancelSentRequest(context, sync),
          onFlag: () => FlagReasonSheet.show(
            context: context,
            subjectName: sync['name'],
            onSubmit: (reason) => _handleFlagSync(context, sync, reason),
          ),
        );
      },
    );
  }

  void _handleFlagSync(
      BuildContext context, Map<String, dynamic> sync, String reason) async {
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

    if (!context.mounted) return;
    AppToast.show(
      context,
      message: 'Sync flagged successfully for: $reason',
      type: ToastType.success,
    );
  }

  // TODO(phase-8): accept through BusinessSyncRepository and write the
  // customer's number to the merchant's address book. The customer-side modal
  // is deliberately not reused: it opens a reward, and the business is the
  // paying side.
  void _handleSync(BuildContext context, Map<String, dynamic> sync) {
    AppToast.show(
      context,
      message: 'Accepting syncs from this screen is not live yet.',
      type: ToastType.info,
    );
  }

  void _handleDecline(BuildContext context, Map<String, dynamic> sync) {
    AppBottomSheet.show(
      context: context,
      child: ConfirmationSheet(
        title: 'Decline Request',
        message:
            'Are you sure you want to decline this request from ${sync['name']}?',
        confirmButtonText: 'Yes, Decline',
        onConfirm: () {
          AppToast.show(
            context,
            message: 'Request declined',
            type: ToastType.info,
          );
        },
      ),
    );
  }

  void _handleCancelSentRequest(
      BuildContext context, Map<String, dynamic> sync) {
    AppBottomSheet.show(
      context: context,
      child: ConfirmationSheet(
        title: 'Cancel Request',
        message:
            'Are you sure you want to cancel your request to ${sync['name']}?',
        confirmButtonText: 'Yes, Cancel',
        onConfirm: () {
          AppToast.show(
            context,
            message: 'Request cancelled',
            type: ToastType.info,
          );
        },
      ),
    );
  }
}
