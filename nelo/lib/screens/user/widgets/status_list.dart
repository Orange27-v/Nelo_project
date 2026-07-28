import 'dart:ui';

import 'package:nelo/models/story.dart';
import 'package:nelo/screens/headers/headers.dart';
import 'package:nelo/screens/user/widgets/status_viewer.dart';

/// The story rail on the customer home screen.
///
/// One tile per business with something live. The stories arrive already
/// filtered by the consent boundary — only businesses whose audience includes
/// a category this customer chose — so a story is not a way around Discover.
///
/// Every URL here is signed and expires with its story, which is why nothing
/// is cached to disk: a link kept from a story that has ended is worthless,
/// and that is what makes a one-hour story genuinely one hour rather than one
/// hour of being listed.
class StatusList extends StatelessWidget {
  const StatusList({super.key, required this.stories});

  final List<Story> stories;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    // One entry per business: the rail shows who has something to say, and
    // the viewer walks their stories in order.
    final byBusiness = <int, List<Story>>{};

    for (final story in stories) {
      byBusiness.putIfAbsent(story.businessId, () => []).add(story);
    }

    final businesses = byBusiness.values.toList(growable: false);

    if (businesses.isEmpty) {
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
        itemCount: businesses.length,
        itemBuilder: (context, index) {
          final group = businesses[index];
          final cover = group.first;

          return GestureDetector(
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => StatusViewer(
                  businesses: businesses,
                  initialBusinessIndex: index,
                ),
              ),
            ),
            child: Container(
              width: 110,
              margin: const EdgeInsets.symmetric(horizontal: 6),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    _Cover(story: cover),

                    BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 2, sigmaY: 2),
                      child:
                          Container(color: Colors.black.withValues(alpha: 0.1)),
                    ),

                    Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            Colors.black.withValues(alpha: 0.6),
                            Colors.transparent,
                            Colors.black.withValues(alpha: 0.6),
                          ],
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          stops: const [0.0, 0.5, 1.0],
                        ),
                      ),
                    ),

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
                              Container(
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: colorScheme.primary,
                                    width: 2.5,
                                  ),
                                ),
                                child: CircleAvatar(
                                  radius: 20,
                                  backgroundColor:
                                      colorScheme.surfaceContainerHighest,
                                  child: Text(
                                    _initials(cover.businessName),
                                    style:
                                        theme.textTheme.labelMedium?.copyWith(
                                      fontWeight: FontWeight.bold,
                                      color: colorScheme.onSurface,
                                    ),
                                  ),
                                ),
                              ),
                              if (group.length > 1)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.black.withValues(alpha: 0.35),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    '${group.length}',
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                            ],
                          ),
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
                              cover.businessName,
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

  static String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+'));

    if (parts.isEmpty || parts.first.isEmpty) return '?';
    if (parts.length == 1) return parts.first.characters.first.toUpperCase();

    return (parts.first.characters.first + parts[1].characters.first)
        .toUpperCase();
  }
}

/// The tile's background.
///
/// A video story shows its thumbnail; an image shows itself. Both URLs are
/// short-lived, so a failure here is ordinary rather than exceptional — the
/// signature simply aged out — and it falls back quietly.
class _Cover extends StatelessWidget {
  const _Cover({required this.story});

  final Story story;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final url = story.isVideo ? story.thumbnailUrl : story.mediaUrl;

    if (url == null || url.isEmpty) {
      return Container(
        color: colorScheme.surfaceContainerHighest,
        child: Icon(
          Icons.storefront_outlined,
          color: colorScheme.onSurfaceVariant.withValues(alpha: 0.3),
          size: 40,
        ),
      );
    }

    return CachedNetworkImage(
      imageUrl: url,
      fit: BoxFit.cover,
      placeholder: (context, _) =>
          Container(color: colorScheme.surfaceContainerHighest),
      errorWidget: (context, _, __) => Container(
        color: colorScheme.surfaceContainerHighest,
        child: Icon(
          Icons.broken_image_outlined,
          color: colorScheme.onSurfaceVariant.withValues(alpha: 0.3),
          size: 40,
        ),
      ),
    );
  }
}
