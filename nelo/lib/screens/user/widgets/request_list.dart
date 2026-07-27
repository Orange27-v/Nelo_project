import 'package:nelo/screens/headers/headers.dart';
import 'package:nelo/screens/skeletons/list_skeleton.dart';

class RequestList extends StatefulWidget {
  final List<Map<String, dynamic>> requests;
  final bool shrink;
  final int? limit;
  final VoidCallback? onViewAll;
  final bool showSortFilterBar;
  final bool isLoading;

  const RequestList({
    super.key,
    required this.requests,
    this.shrink = false,
    this.limit,
    this.onViewAll,
    this.showSortFilterBar = true,
    this.isLoading = false,
  });

  @override
  State<RequestList> createState() => _RequestListState();
}

class _RequestListState extends State<RequestList> {
  final Set<String> _selectedRequests = {};

  bool get _isSelectionMode => _selectedRequests.isNotEmpty;

  void _toggleSelection(String requestId) {
    setState(() {
      if (_selectedRequests.contains(requestId)) {
        _selectedRequests.remove(requestId);
      } else {
        _selectedRequests.add(requestId);
      }
    });
  }

  void _deleteSelected() {
    AppBottomSheet.show(
      context: context,
      child: ConfirmationSheet(
        title: 'Delete Selected Requests',
        message:
            'Are you sure you want to delete ${_selectedRequests.length} selected requests?',
        confirmButtonText: 'Yes, Delete',
        onConfirm: () {
          final List<Map<String, dynamic>> deletedRequests = [];
          final List<String> deletedRequestIds = [];

          // Collect requests to be deleted and their IDs
          widget.requests.removeWhere((req) {
            if (_selectedRequests.contains(req['name'])) {
              deletedRequests.add(req);
              deletedRequestIds.add(req['name']);
              return true;
            }
            return false;
          });
          _selectedRequests.clear(); // Clear selection after deletion

          CustomSnackBar.show(
            context,
            message: 'Deleted ${deletedRequests.length} selected requests.',
            contentType: ContentType.success,
          );
        },
      ),
    );
  }

  // ---------- Request Tile ----------
  Widget _buildRequestTile(BuildContext context, Map<String, dynamic> request) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final requestId = request['name']; // Assuming name is unique
    final isSelected = _selectedRequests.contains(requestId);

    return ListTile(
      onTap: () {
        if (_isSelectionMode) {
          _toggleSelection(requestId);
        } else {
          AppBottomSheet.show(
            context: context,
            child: BusinessDetailsSheet(business: request),
          );
        }
      },
      onLongPress: () {
        _toggleSelection(requestId);
      },
      leading: Stack(
        children: [
          NeloAvatar(
            name: (request['name'] ?? '').toString(),
            imageUrl:
                request['image'] is String ? request['image'] as String : null,
            size: 48,
          ),
          VerificationBadge(
            isVerified: request['isVerified'] ?? false,
            size: 16,
            bottom: 0,
            right: 0,
          )
        ],
      ),
      title: Text(
        request['name'],
        style: theme.textTheme.bodyLarge?.copyWith(
          fontWeight: FontWeight.w600,
          fontSize: 14,
        ),
      ),
      subtitle: Text(
        request['category'],
        style: theme.textTheme.bodySmall?.copyWith(
          fontSize: 10,
          color: colorScheme.onSurface.withValues(alpha: 0.5),
        ),
      ),
      trailing: _isSelectionMode
          ? Checkbox(
              value: isSelected,
              onChanged: (_) => _toggleSelection(requestId),
              activeColor: colorScheme.primary,
            )
          : _buildActions(context, request),
    );
  }

  // ---------- Trailing Icons ----------
  Widget _buildActions(BuildContext context, Map<String, dynamic> request) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          icon: SvgPicture.asset(
            'assets/images/icons/sync.svg',
            colorFilter: ColorFilter.mode(
              colorScheme.primary,
              BlendMode.srcIn,
            ),
          ),
          onPressed: () async {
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
              message: 'Business contact successfully synced to contact',
              contentType: ContentType.success,
            );
          },
        ),
        IconButton(
          icon: const Icon(Icons.cancel, color: Colors.red),
          onPressed: () {
            AppBottomSheet.show(
              context: context,
              child: ConfirmationSheet(
                title: 'Decline Request',
                message:
                    'Are you sure you want to decline this sync request from ${request['name']}?',
                confirmButtonText: 'Yes, Decline',
                onConfirm: () {
                  CustomSnackBar.show(
                    context,
                    message: 'Business contact successfully Declined',
                    contentType: ContentType.failure,
                  );
                },
              ),
            );
          },
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    if (widget.isLoading) {
      return ListSkeleton(
        title: 'Sync Requests',
        showSortFilterBar: widget.showSortFilterBar,
        itemCount: widget.limit ?? 5,
      );
    }

    if (widget.requests.isEmpty) {
      return ContentCard(
        title: 'Sync Requests',
        badgeCount: 0,
        onViewAll: widget.onViewAll,
        expandChild: !widget.shrink,
        child: const Padding(
          padding: EdgeInsets.symmetric(vertical: 32.0),
          child: NotFoundWidget(
            title: 'No Sync Requests',
            message: 'You have no new sync requests at the moment.',
          ),
        ),
      );
    }

    final displayedRequests = widget.limit != null
        ? widget.requests.take(widget.limit!).toList()
        : widget.requests;

    final listView = ListView.separated(
      shrinkWrap: widget.shrink,
      physics: widget.shrink
          ? const NeverScrollableScrollPhysics()
          : const AlwaysScrollableScrollPhysics(),
      itemCount: displayedRequests.length,
      separatorBuilder: (_, __) => const Divider(height: 1),
      itemBuilder: (context, i) =>
          _buildRequestTile(context, displayedRequests[i]),
    );

    return ContentCard(
      title: _isSelectionMode
          ? '${_selectedRequests.length} Selected'
          : 'Sync Requests',
      headerActions: _isSelectionMode
          ? [
              IconButton(
                icon: SvgPicture.asset(
                  'assets/images/icons/trash.svg',
                  colorFilter:
                      const ColorFilter.mode(Colors.red, BlendMode.srcIn),
                  width: 20,
                  height: 20,
                ),
                onPressed: _deleteSelected,
                tooltip: 'Delete Selected',
              ),
            ]
          : null,
      expandChild: !widget.shrink,
      badgeCount: widget.requests.length,
      onViewAll: widget.onViewAll,
      child: Column(
        children: [
          if (!widget.shrink) Expanded(child: listView) else listView,
          if (widget.showSortFilterBar)
            SortFilterBar(
              onSortApplied: (option) => debugPrint('Sort: $option'),
              onFilterApplied: (option) => debugPrint('Filter: $option'),
            ),
        ],
      ),
    );
  }
}
