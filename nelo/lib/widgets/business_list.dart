import 'package:nelo/screens/headers/headers.dart';
import 'package:nelo/screens/skeletons/list_skeleton.dart';

class BusinessList extends StatefulWidget {
  final List<Map<String, dynamic>> businesses;
  final String title; // New title parameter
  final Widget Function(Map<String, dynamic>)?
      trailingBuilder; // New trailingBuilder function
  final bool shrink; // New shrink parameter
  final bool isLoading;

  const BusinessList({
    super.key,
    required this.businesses,
    this.title = 'Businesses',
    this.trailingBuilder, // Initialize new parameter
    this.shrink = false, // Default to not shrinking
    this.isLoading = false,
  });

  @override
  State<BusinessList> createState() => _BusinessListState();
}

class _BusinessListState extends State<BusinessList> {
  final Set<String> _selectedBusinesses = {};

  bool get _isSelectionMode => _selectedBusinesses.isNotEmpty;

  void _toggleSelection(String businessId) {
    setState(() {
      if (_selectedBusinesses.contains(businessId)) {
        _selectedBusinesses.remove(businessId);
      } else {
        _selectedBusinesses.add(businessId);
      }
    });
  }

  void _deleteSelected() {
    AppBottomSheet.show(
      context: context,
      child: ConfirmationSheet(
        title: 'Delete Selected Businesses',
        message:
            'Are you sure you want to delete ${_selectedBusinesses.length} selected businesses?',
        confirmButtonText: 'Yes, Delete',
        onConfirm: () {
          final List<Map<String, dynamic>> deletedBusinesses = [];

          widget.businesses.removeWhere((b) {
            if (_selectedBusinesses.contains(b['name'])) {
              deletedBusinesses.add(b);

              return true;
            }

            return false;
          });

          _selectedBusinesses.clear();

          CustomSnackBar.show(
            context,
            message: 'Deleted ${deletedBusinesses.length} selected businesses.',
            contentType: ContentType.success,
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    if (widget.isLoading) {
      return ListSkeleton(title: widget.title);
    }

    if (widget.businesses.isEmpty) {
      return ContentCard(
        title: widget.title,
        expandChild: !widget.shrink,
        child: const Padding(
          padding: EdgeInsets.symmetric(vertical: 32.0),
          child: NotFoundWidget(
            title: 'No Businesses Found',
            message: 'There are currently no businesses to display.',
          ),
        ),
      );
    }

    return ContentCard(
      title: _isSelectionMode
          ? '${_selectedBusinesses.length} Selected'
          : widget.title,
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
      child: Column(
        // Wrap ListView.separated with Column to add SortFilterBar
        children: [
          Expanded(
            // Make ListView.separated take available space
            child: ListView.separated(
              shrinkWrap: widget.shrink,
              physics: widget.shrink
                  ? const NeverScrollableScrollPhysics()
                  : const AlwaysScrollableScrollPhysics(),
              itemCount: widget.businesses.length,
              separatorBuilder: (context, index) =>
                  Divider(height: 1, color: theme.dividerColor),
              itemBuilder: (context, index) {
                final business = widget.businesses[index];
                final businessId =
                    business['name']; // Assuming name is a unique ID
                final isSelected = _selectedBusinesses.contains(businessId);

                return ListTile(
                  onTap: () {
                    if (_isSelectionMode) {
                      _toggleSelection(businessId);
                    } else {
                      AppBottomSheet.show(
                        context: context,
                        child: BusinessDetailsSheet(business: business),
                      );
                    }
                  },
                  onLongPress: () {
                    _toggleSelection(businessId);
                  },
                  leading: GestureDetector(
                    onTap: () {
                      if (_isSelectionMode) {
                        _toggleSelection(businessId);
                      } else {
                        AppBottomSheet.show(
                          context: context,
                          child: BusinessDetailsSheet(business: business),
                        );
                      }
                    },
                    child: Stack(
                      children: [
                        NeloAvatar(
                          name: (business['name'] ?? '').toString(),
                          imageUrl: business['image'] is String
                              ? business['image'] as String
                              : null,
                          size: 40,
                        ),
                        VerificationBadge(
                          isVerified: business['isVerified'] ?? true,
                          size: 12,
                          bottom: 0,
                          right: 0,
                        ),
                      ],
                    ),
                  ),
                  title: Text(
                    business['name'],
                    style: theme.textTheme.bodyLarge?.copyWith(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  subtitle: Text(
                    business['category'],
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontSize: 12,
                      color: colorScheme.onSurface.withValues(alpha: 0.6),
                    ),
                  ),
                  trailing: _isSelectionMode
                      ? Checkbox(
                          value: isSelected,
                          onChanged: (_) => _toggleSelection(businessId),
                          activeColor: colorScheme.primary,
                        )
                      : (widget.trailingBuilder != null
                          ? widget.trailingBuilder!(business)
                          : IconButton(
                              icon: SvgPicture.asset(
                                'assets/images/icons/sync.svg',
                                colorFilter: ColorFilter.mode(
                                    colorScheme.primary, BlendMode.srcIn),
                              ),
                              onPressed: () async {
                                final navigator = Navigator.of(context);
                                showDialog(
                                  context: context,
                                  barrierDismissible: false,
                                  builder: (context) => const LoadingModal(
                                    title: 'Syncing business',
                                    message: 'Please wait...',
                                  ),
                                );
                                await Future.delayed(const Duration(
                                    seconds: 2)); // Simulate network request

                                navigator.pop(); // Close the loading modal

                                if (!context.mounted) return;
                                CustomSnackBar.show(
                                  context,
                                  message: 'Waiting business approval',
                                  contentType: ContentType.success,
                                  duration: const Duration(seconds: 2),
                                );
                              },
                            )),
                );
              },
            ),
          ),
          SortFilterBar(
            onSortApplied: (selectedOption) {
              // Handle sort applied
              debugPrint('Sort applied in BusinessList: $selectedOption');
            },
            onFilterApplied: (selectedOption) {
              // Handle filter applied
              debugPrint('Filter applied in BusinessList: $selectedOption');
            },
          ),
        ],
      ),
    );
  }
}
