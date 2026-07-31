import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:nelo/logic/blocs/home/home_bloc.dart';
import 'package:nelo/logic/blocs/sync/sync_bloc.dart';
import 'package:nelo/models/business_card.dart';
import 'package:nelo/screens/headers/headers.dart';
import 'package:nelo/widgets/contact_sync_modal.dart';
import 'package:nelo/screens/user/widgets/discover_app_bar.dart';
import 'package:nelo/screens/user/widgets/status_list.dart';

/// CUSTOMER Discover.
///
/// Uses the same [SyncCard] as the Syncs screen so a business looks identical
/// wherever it appears. Browsing uses the discover variant (one action: send a
/// request); the Requests tab uses the received variant (accept or decline).
class DiscoverScreen extends StatefulWidget {
  final VoidCallback? onBackToHome;

  const DiscoverScreen({super.key, this.onBackToHome});

  @override
  State<DiscoverScreen> createState() => _DiscoverScreenState();
}

class _DiscoverScreenState extends State<DiscoverScreen> {
  /// Search is applied on top of what the server returned. The server has
  /// already applied the consent boundary — only businesses whose audience
  /// includes a category this customer chose — and typing cannot widen that.
  String _query = '';

  bool _isSearching = false;
  final TextEditingController _searchController = TextEditingController();
  late PageController _pageController;

  int _currentIndex = 0; // 0 = Businesses, 1 = Requests

  @override
  void initState() {
    super.initState();
    _pageController = PageController(initialPage: 0);
    _searchController.addListener(_filterBusinesses);

    // Discover and the story rail come from the same load as the home screen.
    context.read<HomeBloc>().add(const HomeRequested(silent: true));

    // The Requests tab shows real asks, so they have to be loaded even when
    // somebody came straight here without opening Syncs.
    context.read<SyncBloc>().add(const SyncsRequested(silent: true));
  }

  @override
  void dispose() {
    _searchController.dispose();
    _pageController.dispose();
    super.dispose();
  }

  void _filterBusinesses() {
    setState(() => _query = _searchController.text.toLowerCase());
  }

  List<Map<String, dynamic>> _visible(List<BusinessCard> businesses) =>
      businesses
          .where((business) =>
              _query.isEmpty ||
              business.name.toLowerCase().contains(_query) ||
              business.category.toLowerCase().contains(_query))
          .map((business) => business.toCardData())
          .toList(growable: false);

  void _toggleSearch() {
    setState(() {
      _isSearching = !_isSearching;
      if (!_isSearching) _searchController.clear();
    });
  }

  void _clearSearch() => _searchController.clear();

  void _onTabPressed(int index) {
    setState(() => _currentIndex = index);
    _pageController.animateToPage(
      index,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
    );
  }

  /// The discover dataset stores a street `address` and carries a `status`
  /// list of stories. [SyncCard] wants a `location` string and treats
  /// `status` as a badge label, so map across and drop what would misrender.
  Map<String, dynamic> _asSyncData(Map<String, dynamic> business) {
    return {
      ...business,
      'location': business['address'] ?? business['location'] ?? '',
      'status': null,
    };
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: DiscoverAppBar(
        isSearching: _isSearching,
        searchController: _searchController,
        onSearchPressed: _toggleSearch,
        onClearSearchPressed: _clearSearch,
        requestCount: context.select<SyncBloc, int>(
          (bloc) => bloc.state.awaitingYou.length,
        ),
        onBackToHome: widget.onBackToHome,
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: Text(
              'Recent Updates',
              style: theme.textTheme.titleLarge?.copyWith(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(height: 12),
          BlocBuilder<HomeBloc, HomeState>(
            builder: (context, state) => SizedBox(
                height: 180, child: StatusList(stories: state.stories)),
          ),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                AnimatedTab(
                  text: 'Businesses',
                  isSelected: _currentIndex == 0,
                  onTap: () => _onTabPressed(0),
                ),
                AnimatedTab(
                  text: 'Requests',
                  isSelected: _currentIndex == 1,
                  onTap: () => _onTabPressed(1),
                ),
              ],
            ),
          ),
          const SizedBox(height: 4),
          Expanded(
            child: PageView(
              controller: _pageController,
              onPageChanged: (index) => setState(() => _currentIndex = index),
              children: [
                BlocBuilder<HomeBloc, HomeState>(
                  builder: (context, state) => _buildList(
                    _visible(state.discover),
                    SyncCardVariant.discover,
                    emptyTitle: 'No Businesses Found',
                    emptyMessage:
                        'Try a different search, or widen your interests.',
                  ),
                ),
                BlocBuilder<SyncBloc, SyncState>(
                  builder: (context, state) => _buildList(
                    state.awaitingYou
                        .map((request) => request.toCardData())
                        .toList(growable: false),
                    SyncCardVariant.received,
                    emptyTitle: 'No sync requests',
                    emptyMessage:
                        'Businesses in your categories will show up here when '
                        'they ask to connect.',
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildList(
    List<Map<String, dynamic>> businesses,
    SyncCardVariant variant, {
    required String emptyTitle,
    required String emptyMessage,
  }) {
    if (businesses.isEmpty) {
      return Center(
        child: NotFoundWidget(title: emptyTitle, message: emptyMessage),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: businesses.length,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final business = businesses[index];

        return SyncCard(
          sync: _asSyncData(business),
          variant: variant,
          onTap: () => AppBottomSheet.show(
            context: context,
            child: BusinessDetailsSheet(business: business),
          ),
          onAccept: () => _handleSync(business),
          onDismiss: () => _handleDecline(business),
        );
      },
    );
  }

  /// The customer reaching out first.
  ///
  /// An ask, not a sync — the merchant has to accept before anything is
  /// exchanged or earned, and the modal says so rather than claiming success
  /// the server has not agreed to.
  Future<void> _handleSync(Map<String, dynamic> business) async {
    final name = (business['name'] ?? '').toString();
    final requestId = business['requestId'];

    // Read before the await: the modal is a route, and by the time it closes
    // this context may no longer be mounted.
    final syncs = context.read<SyncBloc>();
    final home = context.read<HomeBloc>();

    // The two tabs mean different things by the same button. On Discover it
    // is an ask; on Requests there is already an ask waiting, and sending a
    // second one would leave the first unanswered while charging nobody.
    // Started before awaiting either, so `context` is only ever used
    // synchronously.
    final opening = requestId is int
        ? ContactSyncModal.accept(
            context,
            requestId: requestId,
            businessName: name,
          )
        : ContactSyncModal.request(
            context,
            businessId: business['id'] as int,
            businessName: name,
          );

    final changed = await opening;

    if (changed == true) {
      syncs.add(const SyncsRequested(silent: true));
      home.add(const HomeRequested(silent: true));
    }
  }

  /// Decline a business's ask.
  ///
  /// Nothing is charged and nothing is disclosed — a request is not a
  /// connection — so this is a plain confirmation rather than a warning.
  void _handleDecline(Map<String, dynamic> business) {
    final requestId = business['requestId'];
    final bloc = context.read<SyncBloc>();

    if (requestId is! int) return;

    AppBottomSheet.show(
      context: context,
      child: ConfirmationSheet(
        title: 'Decline request',
        message: 'Decline the request from ${business['name']}? Nothing is '
            'exchanged and you can still sync with them later.',
        confirmButtonText: 'Yes, decline',
        onConfirm: () => bloc.add(SyncDeclined(requestId)),
      ),
    );
  }
}
