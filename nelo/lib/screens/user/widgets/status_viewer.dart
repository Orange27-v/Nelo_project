import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:nelo/data/repositories/discovery_repository.dart';
import 'package:nelo/models/story.dart';
import 'package:nelo/screens/headers/headers.dart';
import 'package:nelo/screens/user/widgets/status_reactions.dart';
import 'package:nelo/screens/user/widgets/story_video.dart';
import 'package:nelo/screens/user/widgets/story_watch_reporter.dart';
import 'package:nelo/widgets/contact_sync_modal.dart';

/// A production-ready WhatsApp status-style story viewer for business updates.
///
/// Features:
/// - Smooth cross-fade image & caption transitions between slides.
/// - Pre-cached network images for zero-lag slide transitions.
/// - Segmented progress bars at the top for current business statuses.
/// - Auto-advancing animation timer based on status duration.
/// - Tap left/right to move back/forward between story items.
/// - Long-press to pause timer and hide UI overlays for immersive viewing.
/// - Swipe left/right to navigate between different businesses.
/// - Integrated reaction rail ([StatusReactionRail]) & custom emoji picker sheet.
/// - Business sync action button in header.
class StatusViewer extends StatefulWidget {
  /// Stories grouped by business, in rail order. Each inner list is one
  /// merchant's stories, walked in sequence.
  final List<List<Story>> businesses;

  final int initialBusinessIndex;

  const StatusViewer({
    super.key,
    required this.businesses,
    required this.initialBusinessIndex,
  });

  @override
  State<StatusViewer> createState() => _StatusViewerState();
}

class _StatusViewerState extends State<StatusViewer>
    with TickerProviderStateMixin {
  late PageController _pageController;
  late int _currentBusinessIndex;
  int _currentStatusIndex = 0;

  AnimationController? _animController;
  bool _isPaused = false;

  /// Map key: "businessIndex_statusIndex", value: list of StatusReaction
  final Map<String, List<StatusReaction>> _reactionsMap = {};

  /// Reports watch time. Nothing pays out without it — the server has no other
  /// way to know a story was actually watched.
  late final StoryWatchReporter _watch;

  @override
  void initState() {
    super.initState();
    _currentBusinessIndex = widget.initialBusinessIndex;
    _pageController = PageController(initialPage: widget.initialBusinessIndex);
    _watch = StoryWatchReporter(
      discovery: context.read<DiscoveryRepository>(),
    );
    _precacheImages();
    _loadStatus(statusIndex: 0);
  }

  /// Warm the next few images so a slide does not flicker.
  ///
  /// Only what is already on screen or adjacent — these URLs are signed and
  /// short-lived, so pre-loading a whole rail would be warming links that
  /// expire before anyone reaches them.
  void _precacheImages() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;

      for (final story in _currentStories) {
        if (story.isVideo || story.mediaUrl.isEmpty) continue;

        precacheImage(CachedNetworkImageProvider(story.mediaUrl), context);
      }
    });
  }

  @override
  void dispose() {
    // Send whatever is unreported before the widget goes. A viewer who closes
    // the story two seconds after qualifying should still be paid for it.
    unawaited(_watch.flush());
    _watch.stop();

    _animController?.stop();
    _animController?.dispose();
    _pageController.dispose();
    super.dispose();
  }

  /// The stories of the business currently on screen.
  List<Story> get _currentStories {
    if (_currentBusinessIndex < 0 ||
        _currentBusinessIndex >= widget.businesses.length) {
      return const [];
    }

    return widget.businesses[_currentBusinessIndex];
  }

  /// Get or initialize reactions for active status
  List<StatusReaction> _getReactions(int bIndex, int sIndex) {
    final key = '${bIndex}_$sIndex';
    return _reactionsMap.putIfAbsent(
      key,
      () => List.of(kDefaultStatusReactions),
    );
  }

  /// Initialize and start animation controller for the active status item
  void _loadStatus({required int statusIndex}) {
    _animController?.stop();
    _animController?.dispose();
    _animController = null;

    final statuses = _currentStories;
    if (statuses.isEmpty || statusIndex >= statuses.length) {
      return;
    }

    _currentStatusIndex = statusIndex;

    final item = statuses[statusIndex];
    final durationSec = item.durationSeconds;

    // Anything owed for the slide being left behind goes now, before the
    // reporter is pointed at the next one.
    unawaited(_watch.flush());
    _watch.open(item.id);

    _animController = AnimationController(
      vsync: this,
      duration: Duration(seconds: durationSec),
    );

    _animController!.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) {
            _nextStatus();
          }
        });
      }
    });

    setState(() {
      _isPaused = false;
    });

    _animController!.forward();
  }

  void _nextStatus() {
    final statuses = _currentStories;
    if (_currentStatusIndex < statuses.length - 1) {
      _loadStatus(statusIndex: _currentStatusIndex + 1);
    } else {
      // Move to next business or pop if done
      if (_currentBusinessIndex < widget.businesses.length - 1) {
        _pageController.nextPage(
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeInOut,
        );
      } else {
        if (mounted) Navigator.pop(context);
      }
    }
  }

  void _previousStatus() {
    if (_currentStatusIndex > 0) {
      _loadStatus(statusIndex: _currentStatusIndex - 1);
    } else {
      // Move to previous business or restart current
      if (_currentBusinessIndex > 0) {
        _pageController.previousPage(
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeInOut,
        );
      } else {
        _loadStatus(statusIndex: 0);
      }
    }
  }

  void _onPageChanged(int index) {
    setState(() {
      _currentBusinessIndex = index;
      _currentStatusIndex = 0;
    });
    _loadStatus(statusIndex: 0);
  }

  void _pause() {
    if (_animController?.isAnimating ?? false) {
      _animController?.stop();
      setState(() {
        _isPaused = true;
      });
    }
  }

  void _resume() {
    if (_animController != null && !_animController!.isAnimating) {
      _animController?.forward();
      setState(() {
        _isPaused = false;
      });
    }
  }

  /// Ask the business whose story is on screen to sync.
  ///
  /// An ask, not a sync: nothing is exchanged and no reward opens until the
  /// merchant accepts. The modal is careful to say so, because "synced!" over
  /// a story would be a promise the server has not made.
  Future<void> _handleSync() async {
    _pause();

    final story = _currentStories.firstOrNull;

    if (story != null) {
      await ContactSyncModal.request(
        context,
        businessId: story.businessId,
        businessName: story.businessName,
      );
    }

    if (mounted) _resume();
  }

  void _handleReaction(int index) {
    final key = '${_currentBusinessIndex}_$_currentStatusIndex';
    final currentList = _getReactions(_currentBusinessIndex, _currentStatusIndex);
    final target = currentList[index];
    final updatedList = List<StatusReaction>.from(currentList)
      ..[index] = target.copyWith(count: target.count + 1);

    setState(() {
      _reactionsMap[key] = updatedList;
    });
  }

  void _handleAddEmoji() {
    _pause();
    StatusEmojiPickerSheet.show(
      context: context,
      onPicked: (emojiStr) {
        final key = '${_currentBusinessIndex}_$_currentStatusIndex';
        final currentList =
            _getReactions(_currentBusinessIndex, _currentStatusIndex);

        // Check if emoji already exists in rail
        final existingIdx =
            currentList.indexWhere((r) => r.emoji == emojiStr);
        if (existingIdx != -1) {
          _handleReaction(existingIdx);
        } else {
          final updatedList = List<StatusReaction>.from(currentList)
            ..add(StatusReaction(emoji: emojiStr, count: 1));
          setState(() {
            _reactionsMap[key] = updatedList;
          });
        }
        _resume();
      },
    ).then((_) {
      if (mounted) _resume();
    });
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: Colors.black,
      body: PageView.builder(
        controller: _pageController,
        onPageChanged: _onPageChanged,
        itemCount: widget.businesses.length,
        itemBuilder: (context, bIndex) {
          final statuses = widget.businesses[bIndex];
          final businessName =
              statuses.firstOrNull?.businessName ?? 'Business';

          if (statuses.isEmpty) {
            return const Center(
              child: Text(
                'No status updates',
                style: TextStyle(color: Colors.white),
              ),
            );
          }

          final isCurrentPage = bIndex == _currentBusinessIndex;
          final activeStatusIndex =
              isCurrentPage ? _currentStatusIndex : 0;
          final safeIndex = activeStatusIndex < statuses.length
              ? activeStatusIndex
              : 0;

          final currentItem = statuses[safeIndex];

          // Signed and short-lived. Used now, never stored — a link kept from
          // a story that has ended is worthless, which is the point.
          final statusImageUrl = currentItem.mediaUrl;
          final caption = currentItem.caption ?? '';

          final currentReactions =
              _getReactions(bIndex, safeIndex);

          return GestureDetector(
            onLongPressDown: (_) => _pause(),
            onLongPressEnd: (_) => _resume(),
            onLongPressCancel: _resume,
            onTapUp: (details) {
              final width = MediaQuery.of(context).size.width;
              final tapPosition = details.globalPosition.dx;
              if (tapPosition < width * 0.3) {
                _previousStatus();
              } else {
                _nextStatus();
              }
            },
            child: Stack(
              fit: StackFit.expand,
              children: [
                // 1. Smooth Fade Transition for Status Image
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 300),
                  transitionBuilder: (Widget child, Animation<double> animation) {
                    return FadeTransition(
                      opacity: animation,
                      child: child,
                    );
                  },
                  child: SizedBox.expand(
                    key: ValueKey<String>('${bIndex}_$safeIndex'),
                    child: statusImageUrl.isEmpty
                        ? Container(color: Colors.black)
                        // A video story used to be handed to the image loader,
                        // which meant every one of them showed "failed to
                        // load". The progress bar keeps its own timer: the
                        // server now stores the real running time, so the two
                        // agree without the bar having to follow playback.
                        : currentItem.isVideo
                        ? StoryVideo(
                            url: statusImageUrl,
                            paused: _isPaused,
                            onPosition: _watch.progress,
                            onCompleted: _nextStatus,
                          )
                        : CachedNetworkImage(
                            imageUrl: statusImageUrl,
                            fit: BoxFit.cover,
                            placeholder: (context, url) => Container(
                              color: Colors.black,
                              child: Center(
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: colorScheme.primary,
                                ),
                              ),
                            ),
                            errorWidget: (context, url, error) => Container(
                              color: Colors.grey[900],
                              child: const Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    Icons.broken_image_outlined,
                                    color: Colors.white54,
                                    size: 48,
                                  ),
                                  SizedBox(height: 12),
                                  Text(
                                    'Failed to load status image',
                                    style: TextStyle(color: Colors.white70),
                                  ),
                                ],
                              ),
                            ),
                          ),
                  ),
                ),

                // 2. Top and Bottom Gradient Overlays for Readability
                AnimatedOpacity(
                  duration: const Duration(milliseconds: 200),
                  opacity: _isPaused ? 0.0 : 1.0,
                  child: Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          Colors.black.withValues(alpha: 0.75),
                          Colors.transparent,
                          Colors.black.withValues(alpha: 0.75),
                        ],
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        stops: const [0.0, 0.4, 1.0],
                      ),
                    ),
                  ),
                ),

                // 3. UI Overlays (Header, Progress, Caption, Reaction Rail)
                AnimatedOpacity(
                  duration: const Duration(milliseconds: 200),
                  opacity: _isPaused ? 0.0 : 1.0,
                  child: SafeArea(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Progress Bar Segments
                        Padding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12.0, vertical: 8.0),
                          child: Row(
                            children: List.generate(statuses.length, (sIdx) {
                              return Expanded(
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 2.0),
                                  child: _buildProgressBar(
                                    statusIdx: sIdx,
                                    activeIdx: safeIndex,
                                    isCurrentPage: isCurrentPage,
                                  ),
                                ),
                              );
                            }),
                          ),
                        ),

                        // Header Bar (Avatar, Name, Sync, Close)
                        Padding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12.0, vertical: 4.0),
                          child: Row(
                            children: [
                              // Initials rather than a logo: the feed does
                              // not carry one, and inventing a second signed
                              // URL per tile to fetch it would be a request
                              // per story for a 36-pixel circle.
                              CircleAvatar(
                                radius: 18,
                                backgroundColor: Colors.grey[800],
                                child: Text(
                                  _initials(businessName),
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 13,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      businessName,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 15,
                                        fontWeight: FontWeight.bold,
                                        letterSpacing: 0.2,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    Text(
                                      '${safeIndex + 1} of ${statuses.length}',
                                      style: TextStyle(
                                        color: Colors.white
                                            .withValues(alpha: 0.7),
                                        fontSize: 12,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              // Quick Sync Button
                              IconButton(
                                icon: const Icon(Icons.sync,
                                    color: Colors.white),
                                tooltip: 'Sync Business',
                                onPressed: _handleSync,
                              ),
                              // Close Button
                              IconButton(
                                icon: const Icon(Icons.close,
                                    color: Colors.white),
                                tooltip: 'Close',
                                onPressed: () => Navigator.pop(context),
                              ),
                            ],
                          ),
                        ),

                        const Spacer(),

                        // Bottom Section: Caption & Reaction Rail
                        Padding(
                          padding: const EdgeInsets.only(
                              left: 16.0, right: 16.0, bottom: 16.0),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              // Caption Box with Smooth Fade Transition
                              Expanded(
                                child: AnimatedSwitcher(
                                  duration: const Duration(milliseconds: 250),
                                  child: caption.isNotEmpty
                                      ? Container(
                                          key: ValueKey<String>(
                                              'caption_${bIndex}_$safeIndex'),
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 14,
                                            vertical: 10,
                                          ),
                                          decoration: BoxDecoration(
                                            color: Colors.black
                                                .withValues(alpha: 0.55),
                                            borderRadius:
                                                BorderRadius.circular(12),
                                            border: Border.all(
                                              color: Colors.white
                                                  .withValues(alpha: 0.15),
                                            ),
                                          ),
                                          child: Text(
                                            caption,
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 14,
                                              height: 1.35,
                                            ),
                                            maxLines: 4,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        )
                                      : const SizedBox.shrink(
                                          key: ValueKey('empty_caption')),
                                ),
                              ),
                              const SizedBox(width: 12),
                              // Reaction Rail
                              StatusReactionRail(
                                reactions: currentReactions,
                                onReact: (rIdx) => _handleReaction(rIdx),
                                onAddEmoji: _handleAddEmoji,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildProgressBar({
    required int statusIdx,
    required int activeIdx,
    required bool isCurrentPage,
  }) {
    if (!isCurrentPage) {
      return Container(
        height: 3,
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.3),
          borderRadius: BorderRadius.circular(1.5),
        ),
      );
    }

    if (statusIdx < activeIdx) {
      return Container(
        height: 3,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(1.5),
        ),
      );
    } else if (statusIdx > activeIdx) {
      return Container(
        height: 3,
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.3),
          borderRadius: BorderRadius.circular(1.5),
        ),
      );
    } else {
      // Active status segment bound to AnimationController
      return AnimatedBuilder(
        animation: _animController ?? const AlwaysStoppedAnimation(0.0),
        builder: (context, child) {
          final progress = _animController?.value ?? 0.0;
          return LinearProgressIndicator(
            value: progress,
            minHeight: 3,
            backgroundColor: Colors.white.withValues(alpha: 0.3),
            valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
            borderRadius: BorderRadius.circular(1.5),
          );
        },
      );
    }
  }

  static String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+'));

    if (parts.isEmpty || parts.first.isEmpty) return '?';
    if (parts.length == 1) return parts.first.characters.first.toUpperCase();

    return (parts.first.characters.first + parts[1].characters.first)
        .toUpperCase();
  }

}