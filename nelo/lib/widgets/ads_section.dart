import 'dart:async';

import 'package:nelo/models/home_banner.dart';
import 'package:nelo/screens/headers/headers.dart';

/// The promotional carousel.
///
/// The artwork comes from the back office rather than the bundle, so a
/// promotion can change without an app release. Nothing to show is an ordinary
/// state — the widget takes up no height at all rather than reserving a strip
/// for images that are not coming.
class AdsSection extends StatefulWidget {
  const AdsSection({
    super.key,
    required this.banners,
    this.showDismissButton = true,
    this.height = 120,
  });

  final List<HomeBanner> banners;
  final bool showDismissButton;

  /// The strip's height when there is something in it. Not applied when the
  /// list is empty: an empty carousel occupies nothing at all.
  final double height;

  @override
  State<AdsSection> createState() => _AdsSectionState();
}

class _AdsSectionState extends State<AdsSection> {
  final _pageController = PageController();

  int _currentPage = 0;
  bool _isDismissed = false;

  /// Held so it can be cancelled on dispose.
  ///
  /// The previous version rescheduled itself with Future.delayed and checked
  /// `mounted` on the way in, which leaves a pending timer behind after the
  /// tree is gone — enough to fail any widget test that ends while one is
  /// still outstanding.
  Timer? _autoSlide;

  @override
  void initState() {
    super.initState();
    _restartAutoSlide();
  }

  @override
  void didUpdateWidget(AdsSection oldWidget) {
    super.didUpdateWidget(oldWidget);

    // The list arrives after the first build, because it is fetched. The timer
    // has to start when it lands rather than only in initState.
    if (oldWidget.banners.length != widget.banners.length) {
      _restartAutoSlide();
    }
  }

  void _restartAutoSlide() {
    _autoSlide?.cancel();

    if (widget.banners.length < 2) return;

    _autoSlide = Timer.periodic(const Duration(seconds: 5), (_) {
      if (!mounted || !_pageController.hasClients) return;

      _pageController.animateToPage(
        (_currentPage + 1) % widget.banners.length,
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeInOut,
      );
    });
  }

  @override
  void dispose() {
    _autoSlide?.cancel();
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _open(HomeBanner banner) async {
    final url = Uri.tryParse(banner.linkUrl ?? '');

    if (url == null) return;

    // A promotion that will not open is not worth interrupting anybody over.
    await launchUrl(url, mode: LaunchMode.externalApplication)
        .onError((_, __) => false);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    // Nothing to advertise: no strip, no dots, no gap. The screen closes up
    // around it rather than leaving a hole where a banner would have been.
    if (_isDismissed || widget.banners.isEmpty) {
      return const SizedBox.shrink();
    }

    return Stack(
      clipBehavior: Clip.none,
      children: [
        Column(
          children: [
            SizedBox(
              height: widget.height,
              child: PageView.builder(
                controller: _pageController,
                itemCount: widget.banners.length,
                onPageChanged: (index) => setState(() => _currentPage = index),
                itemBuilder: (context, index) {
                  final banner = widget.banners[index];

                  return GestureDetector(
                    onTap: banner.isTappable ? () => _open(banner) : null,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: CachedNetworkImage(
                        imageUrl: banner.imageUrl,
                        fit: BoxFit.cover,
                        width: double.infinity,
                        placeholder: (context, _) => Container(
                          color: colorScheme.onSurface.withValues(alpha: 0.04),
                        ),
                        // A promotion that will not load is not worth an error
                        // glyph on somebody's dashboard.
                        errorWidget: (context, _, __) =>
                            const SizedBox.shrink(),
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 8),
            if (widget.banners.length > 1)
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(
                  widget.banners.length,
                  (index) => AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    height: 6,
                    width: _currentPage == index ? 20 : 6,
                    decoration: BoxDecoration(
                      color: _currentPage == index
                          ? colorScheme.primary
                          : colorScheme.onSurface.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
              ),
          ],
        ),
        if (widget.showDismissButton)
          Positioned(
            top: -4,
            right: -4,
            child: GestureDetector(
              onTap: () => setState(() => _isDismissed = true),
              child: Container(
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  color: colorScheme.surface,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.1),
                      blurRadius: 4,
                    ),
                  ],
                ),
                child: Icon(
                  Icons.close,
                  color: colorScheme.primary,
                  size: 14,
                ),
              ),
            ),
          ),
      ],
    );
  }
}
