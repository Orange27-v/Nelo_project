import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:nelo/logic/blocs/leads/leads_bloc.dart';
import 'package:nelo/logic/blocs/leads/leads_event.dart';
import 'package:nelo/logic/blocs/leads/leads_state.dart';
import 'package:nelo/screens/headers/headers.dart';
import 'package:nelo/screens/business/widgets/business_app_bar.dart';
import 'package:nelo/screens/business/widgets/business_summary_card.dart';
import 'package:nelo/screens/business/widgets/business_action_grid.dart';

class BusinessHomeScreen extends StatefulWidget {
  const BusinessHomeScreen({super.key});

  @override
  State<BusinessHomeScreen> createState() => _BusinessHomeScreenState();
}

/// Where everything below the full-bleed header sits.
const _contentMargin = EdgeInsets.symmetric(horizontal: kScreenPadding);

class _BusinessHomeScreenState extends State<BusinessHomeScreen> {
  late PageController _pageController;
  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();
    _pageController = PageController(initialPage: 0);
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
    return BlocListener<LeadsBloc, LeadsState>(
      listener: (context, state) {
        if (state.message != null) {
          AppToast.show(
            context,
            message: state.message!,
            type: ToastType.success,
          );
        }
      },
      child: BlocBuilder<LeadsBloc, LeadsState>(
        builder: (context, state) {
          return Material(
            color: Theme.of(context).scaffoldBackgroundColor,
            child: SafeArea(
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                // No padding of its own on the two sides the header touches:
                // it has to reach the screen edge, and start at the top of
                // the safe area, for its icons to land where the AppBar icons
                // do on every other screen. The horizontal margin belongs to
                // the content below it instead.
                padding: const EdgeInsets.only(bottom: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const BusinessAppBar(),
                    const SizedBox(height: 32),
                    const Padding(
                      padding: _contentMargin,
                      child: BusinessSummaryCard(),
                    ),
                    const SizedBox(height: 32),
                    const Padding(
                      padding: _contentMargin,
                      child: ContentCard(
                        title: 'Merchant Actions',
                        child: BusinessActionGrid(),
                      ),
                    ),
                    const SizedBox(height: 32),
                    _buildLeadsTabs(context),
                    const SizedBox(height: 16),
                    Padding(
                      padding: _contentMargin,
                      child: _buildRecentLeads(context, state),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildLeadsTabs(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      physics: const BouncingScrollPhysics(),
      // Inside the scroll view, so the tabs can scroll past the margin
      // instead of stopping short of it.
      padding: _contentMargin,
      child: Row(
        children: [
          AnimatedTab(
            text: 'Requests Sent',
            isSelected: _currentIndex == 0,
            onTap: () => _onTabPressed(0),
          ),
          AnimatedTab(
            text: 'Requests Received',
            isSelected: _currentIndex == 1,
            onTap: () => _onTabPressed(1),
          ),
          AnimatedTab(
            text: 'Synced Leads',
            isSelected: _currentIndex == 2,
            onTap: () => _onTabPressed(2),
          ),
        ],
      ),
    );
  }

  Widget _buildRecentLeads(BuildContext context, LeadsState state) {
    // No surrounding container: each lead row is already a card. Wrapping
    // them in a ContentCard would nest a card inside a card.
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildRecentLeadsHeader(context),
        const SizedBox(height: 12),
        SizedBox(
          height: 350,
          child: PageView(
            controller: _pageController,
            onPageChanged: (index) {
              setState(() {
                _currentIndex = index;
              });
            },
            physics: const AlwaysScrollableScrollPhysics(),
            children: [
              _buildLeadList(context, 'sent', state.sentLeads),
              _buildLeadList(context, 'received', state.receivedLeads),
              _buildLeadList(context, 'synced', state.syncedLeads),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildRecentLeadsHeader(BuildContext context) {
    final theme = Theme.of(context);

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text('Recent Leads', style: theme.textTheme.titleMedium),
        TextButton(
          onPressed: () {},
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

  Widget _buildLeadList(BuildContext context, String type, List<Map<String, dynamic>> leads) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    if (leads.isEmpty) {
      return const Center(
        child: NotFoundWidget(
          title: 'No leads found',
          message: 'Try exploring more to find potential syncs.',
        ),
      );
    }

    return ListView.separated(
      padding: EdgeInsets.zero,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: leads.length,
      separatorBuilder: (context, index) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Divider(
            height: 1, color: theme.dividerColor.withValues(alpha: 0.5)),
      ),
      itemBuilder: (context, index) {
        final lead = leads[index];
        final isFlagged = lead['isFlagged'] ?? false;
        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: colorScheme.surface,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: isFlagged
                    ? Colors.orange.withValues(alpha: 0.3)
                    : kPrimaryColor.withValues(alpha: 0.15),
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
            child: InkWell(
              onTap: () {
                AppBottomSheet.show(
                  context: context,
                  child: BusinessDetailsSheet(business: lead),
                );
              },
              child: Row(
                children: [
                  Stack(
                    alignment: Alignment.center,
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                              color: kPrimaryColor.withValues(alpha: 0.2),
                              width: 1.5),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(2.0),
                          child: NeloAvatar(
                            name: (lead['name'] ?? '').toString(),
                            imageUrl: lead['image'] is String
                                ? lead['image'] as String
                                : null,
                            size: 40,
                          ),
                        ),
                      ),
                      VerificationBadge(
                        isVerified: lead['isVerified'] ?? false,
                        size: 14,
                        bottom: 0,
                        right: 0,
                      )
                    ],
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          lead['name'],
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${lead['category']} • ${type == 'sent' ? 'Pending' : lead['time']}',
                          style: theme.textTheme.labelSmall?.copyWith(
                            fontSize: 9,
                            color: colorScheme.onSurface.withValues(alpha: 0.5),
                          ),
                        ),
                      ],
                    ),
                  ),
                  _buildLeadActions(context, type, lead) ??
                      const SizedBox.shrink(),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget? _buildLeadActions(
      BuildContext context, String type, Map<String, dynamic> lead) {
    final theme = Theme.of(context);

    if (type == 'received') {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            icon: SvgPicture.asset(
              'assets/images/icons/sync.svg',
              height: 20,
              colorFilter: const ColorFilter.mode(
                kPrimaryColor,
                BlendMode.srcIn,
              ),
            ),
            onPressed: () => _handleSync(context, lead),
            constraints: const BoxConstraints(),
            padding: const EdgeInsets.all(8),
          ),
          IconButton(
            icon: const Icon(Icons.cancel, color: Colors.red, size: 20),
            onPressed: () => _handleDecline(context, lead),
            constraints: const BoxConstraints(),
            padding: const EdgeInsets.all(8),
          ),
        ],
      );
    } else if (type == 'sent') {
      return TextButton(
        style: TextButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          minimumSize: Size.zero,
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        ),
        onPressed: () {
          context.read<LeadsBloc>().add(CancelSentLead(lead));
        },
        child: Text(
          'Cancel',
          style: theme.textTheme.bodySmall?.copyWith(
            color: Colors.red,
            fontWeight: FontWeight.w600,
          ),
        ),
      );
    } else {
      final isFlagged = lead['isFlagged'] ?? false;
      return GestureDetector(
        onTap: () => _showFlagReasonBottomSheet(context, lead),
        child: Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: Colors.green.withValues(alpha: 0.1),
            shape: BoxShape.circle,
          ),
          child: Icon(
            isFlagged ? Icons.flag : Icons.flag_outlined,
            color: isFlagged ? Colors.orange : theme.dividerColor,
            size: 16,
          ),
        ),
      );
    }
  }

  void _showFlagReasonBottomSheet(
      BuildContext context, Map<String, dynamic> lead) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    String? selectedReason;
    final List<String> reasons = [
      'Inappropriate Behavior',
      'Fraudulent Activity',
      'Spam',
      'Inaccurate Information',
      'Other'
    ];

    AppBottomSheet.show(
      context: context,
      child: StatefulBuilder(builder: (context, setModalState) {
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
                    color: colorScheme.onSurface.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ),
              const SizedBox(height: 24),
              Text(
                'Flag Lead',
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Please select a reason for flagging this lead with ${lead['name']}.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onSurface.withValues(alpha: 0.6),
                ),
              ),
              const SizedBox(height: 24),
              ...reasons.map((reason) {
                final isSelected = selectedReason == reason;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: InkWell(
                    onTap: () {
                      setModalState(() {
                        selectedReason = reason;
                      });
                    },
                    borderRadius: BorderRadius.circular(8),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 12),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? kPrimaryColor.withValues(alpha: 0.05)
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: isSelected
                              ? kPrimaryColor
                              : theme.dividerColor.withValues(alpha: 0.1),
                        ),
                      ),
                      child: Row(
                        children: [
                          Text(
                            reason,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: isSelected
                                  ? kPrimaryColor
                                  : colorScheme.onSurface,
                              fontWeight: isSelected
                                  ? FontWeight.bold
                                  : FontWeight.normal,
                            ),
                          ),
                          const Spacer(),
                          if (isSelected)
                            const Icon(Icons.check_circle,
                                color: kPrimaryColor, size: 20),
                        ],
                      ),
                    ),
                  ),
                );
              }),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: selectedReason == null
                      ? null
                      : () {
                          Navigator.pop(context);
                          context.read<LeadsBloc>().add(FlagLead(lead, selectedReason!));
                        },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: kPrimaryColor,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: const StadiumBorder(),
                    disabledBackgroundColor:
                        kPrimaryColor.withValues(alpha: 0.3),
                  ),
                  child: const Text('Continue',
                      style: TextStyle(fontWeight: FontWeight.bold)),
                ),
              ),
              const SizedBox(height: 12),
            ],
          ),
        );
      }),
    );
  }

  void _handleSync(BuildContext context, Map<String, dynamic> lead) {
    context.read<LeadsBloc>().add(SyncLead(lead));
  }

  void _handleDecline(BuildContext context, Map<String, dynamic> lead) {
    AppBottomSheet.show(
      context: context,
      child: ConfirmationSheet(
        title: 'Decline Request',
        message:
            'Are you sure you want to decline this request from ${lead['name']}?',
        confirmButtonText: 'Yes, Decline',
        onConfirm: () {
          context.read<LeadsBloc>().add(DeclineLead(lead));
        },
      ),
    );
  }
}
