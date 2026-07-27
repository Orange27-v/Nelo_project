import 'dart:ui';
import 'package:nelo/screens/headers/headers.dart';
import 'package:nelo/screens/user/widgets/status_viewer.dart';
import 'package:nelo/widgets/contact_sync_modal.dart';

class StatusList extends StatelessWidget {
  const StatusList({Key? key}) : super(key: key);

  /// Check if a business has at least one valid image status
  bool _hasValidImageStatus(Map<String, dynamic> business) {
    try {
      final statusData = business['status'];
      if (statusData is! List || statusData.isEmpty) {
        return false;
      }

      // Check if at least ONE status is a valid image
      return statusData.any((status) {
        if (status is! Map<String, dynamic>) return false;

        final type = status['type'];
        final url = status['url']?.toString() ?? '';

        return type == 'image' && url.isNotEmpty;
      });
    } catch (e) {
      debugPrint('Error checking valid status for business: $e');
      return false;
    }
  }

  /// Get the first valid image status URL for preview
  String _getFirstValidImageUrl(Map<String, dynamic> business) {
    try {
      final statusData = business['status'];
      if (statusData is! List) return '';

      for (var status in statusData) {
        if (status is Map<String, dynamic> &&
            status['type'] == 'image' &&
            status['url'] != null) {
          return status['url'].toString();
        }
      }
    } catch (e) {
      debugPrint('Error getting first image URL: $e');
    }
    return '';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    // Filter businesses that have at least one valid image status
    final businessesWithStatus =
        kAllBusinesses.where((b) => _hasValidImageStatus(b)).toList();

    if (businessesWithStatus.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Text(
            'No new updates',
            style: theme.textTheme.bodySmall?.copyWith(
              color: colorScheme.onSurface.withValues(alpha: 0.5),
              fontSize: 14,
            ),
          ),
        ),
      );
    }

    return SizedBox(
      height: 180,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 8),
        itemCount: businessesWithStatus.length,
        itemBuilder: (context, index) {
          final business = businessesWithStatus[index];
          final statusImageUrl = _getFirstValidImageUrl(business);
          final profileImageUrl = business['image']?.toString() ?? '';
          final businessName = business['name']?.toString() ?? 'Unknown';

          return GestureDetector(
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => StatusViewer(
                    businessesWithStatus: businessesWithStatus,
                    initialBusinessIndex: index,
                  ),
                ),
              );
            },
            child: Container(
              width: 110,
              margin: const EdgeInsets.symmetric(horizontal: 6),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    // Background Image with error handling
                    if (statusImageUrl.isNotEmpty)
                      CachedNetworkImage(
                        imageUrl: statusImageUrl,
                        fit: BoxFit.cover,
                        placeholder: (context, url) => Container(
                          color: colorScheme.surfaceContainerHighest,
                          child: Center(
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: colorScheme.onSurfaceVariant
                                  .withValues(alpha: 0.5),
                            ),
                          ),
                        ),
                        errorWidget: (context, url, error) => Container(
                          color: colorScheme.surfaceContainerHighest,
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.broken_image_outlined,
                                color: colorScheme.onSurfaceVariant
                                    .withValues(alpha: 0.3),
                                size: 40,
                              ),
                            ],
                          ),
                        ),
                      )
                    else
                      Container(
                        color: colorScheme.surfaceContainerHighest,
                        child: Icon(
                          Icons.image_not_supported,
                          color: colorScheme.onSurfaceVariant
                              .withValues(alpha: 0.3),
                          size: 40,
                        ),
                      ),

                    // Blur Effect
                    BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 2, sigmaY: 2),
                      child: Container(
                        color: Colors.black.withValues(alpha: 0.1),
                      ),
                    ),

                    // Gradient Overlay
                    Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            Colors.black.withValues(alpha: 0.6),
                            Colors.transparent,
                            Colors.black.withValues(alpha: 0.6)
                          ],
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          stops: const [0.0, 0.5, 1.0],
                        ),
                      ),
                    ),

                    // Content
                    Padding(
                      padding: const EdgeInsets.all(8.0),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Profile Picture with green border (indicating new status)
                              Container(
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: colorScheme.primary,
                                    width: 2.5,
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: colorScheme.primary
                                          .withValues(alpha: 0.3),
                                      blurRadius: 8,
                                      spreadRadius: 1,
                                    ),
                                  ],
                                ),
                                child: CircleAvatar(
                                  radius: 20,
                                  backgroundColor:
                                      colorScheme.surfaceContainerHighest,
                                  backgroundImage: profileImageUrl.isNotEmpty
                                      ? CachedNetworkImageProvider(
                                          profileImageUrl)
                                      : null,
                                  onBackgroundImageError:
                                      profileImageUrl.isNotEmpty
                                          ? (exception, stackTrace) {
                                              debugPrint(
                                                  'Error loading profile image: $exception');
                                            }
                                          : null,
                                  child: profileImageUrl.isEmpty
                                      ? Icon(
                                          Icons.business,
                                          color: colorScheme.onSurfaceVariant
                                              .withValues(alpha: 0.5),
                                          size: 20,
                                        )
                                      : null,
                                ),
                              ),

                              // Quick Sync Button
                              GestureDetector(
                                onTap: () => ContactSyncModal.show(
                                    context, business,
                                    opensReward: true),
                                child: Container(
                                  padding: const EdgeInsets.all(4),
                                  decoration: BoxDecoration(
                                    color: Colors.black.withValues(alpha: 0.3),
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(
                                    Icons.sync,
                                    color: Colors.white,
                                    size: 16,
                                  ),
                                ),
                              ),
                            ],
                          ),

                          // Business Name
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.3),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              businessName,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: Colors.white,
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                letterSpacing: 0.3,
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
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
}
