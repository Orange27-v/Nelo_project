import 'dart:async';

import 'package:nelo/models/business_card.dart';
import 'package:nelo/screens/headers/headers.dart';
import 'package:nelo/widgets/contact_sync_modal.dart';

/// Businesses worth syncing with, as a carousel.
///
/// Shows at most [maxSlides]. Discover pages far beyond that, and a carousel
/// somebody has to sit through forty slides of is a list wearing the wrong
/// clothes — the Discover tab is where the whole set belongs.
///
/// With nothing to show it occupies no height at all. A new customer whose
/// categories have no businesses in them yet should not be given a blank strip
/// and a row of dots to look at.
class DiscoverBusinesses extends StatefulWidget {
  /// Businesses whose audience includes a category this customer chose.
  /// The server applies that boundary; nothing here can widen it.
  final List<BusinessCard> businesses;

  /// How many the carousel will hold.
  final int maxSlides;

  const DiscoverBusinesses({
    super.key,
    required this.businesses,
    this.maxSlides = 5,
  });

  @override
  State<DiscoverBusinesses> createState() => _DiscoverBusinessesState();
}

class _DiscoverBusinessesState extends State<DiscoverBusinesses> {
  final PageController _pageController = PageController();

  int _currentPage = 0;

  /// Held so it can be cancelled.
  ///
  /// This used to be a self-rescheduling Future.delayed that took the modulus
  /// of the list length — which divides by zero the moment the list is empty,
  /// and an empty list is exactly what a brand new customer has.
  Timer? _autoSlideTimer;

  @override
  void initState() {
    super.initState();
    _restartAutoSlide();
  }

  @override
  void didUpdateWidget(DiscoverBusinesses oldWidget) {
    super.didUpdateWidget(oldWidget);

    // The list is fetched, so it arrives after the first build.
    if (oldWidget.businesses.length != widget.businesses.length) {
      _restartAutoSlide();
    }
  }

  void _restartAutoSlide() {
    _autoSlideTimer?.cancel();

    if (businesses.length < 2) return;

    _autoSlideTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (!mounted || !_pageController.hasClients) return;

      _pageController.animateToPage(
        (_currentPage + 1) % businesses.length,
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeInOut,
      );
    });
  }

  @override
  void dispose() {
    _autoSlideTimer?.cancel();
    _pageController.dispose();
    super.dispose();
  }

  /// The carousel's content, from the server, capped.
  List<BusinessCard> get businesses => widget.businesses.length <= widget.maxSlides
      ? widget.businesses
      : widget.businesses.take(widget.maxSlides).toList(growable: false);

  @override
  Widget build(BuildContext context) {
    if (businesses.isEmpty) return const SizedBox.shrink();

    return Column(
      children: [
        SizedBox(
          height: 100,
          child: PageView.builder(
            controller: _pageController,
            onPageChanged: (index) {
              setState(() {
                _currentPage = index;
              });
            },
            itemCount: businesses.length,
            itemBuilder: (context, index) {
              final business = businesses[index];
              final theme = Theme.of(context);
              final colorScheme = theme.colorScheme;

              return Container(
                margin: const EdgeInsets.symmetric(horizontal: 0, vertical: 8),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: theme.cardTheme.color,
                  borderRadius: theme.cardTheme.shape is RoundedRectangleBorder
                      ? (theme.cardTheme.shape as RoundedRectangleBorder)
                          .borderRadius
                      : BorderRadius.circular(8),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.03),
                      blurRadius: 10,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    // Emoji/Icon on the left
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: colorScheme.surface,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.05),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Center(
                        child: Text(
                          _emojiFor(business),
                          style: theme.textTheme.headlineMedium?.copyWith(
                            fontSize: 26,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),

                    // Text content
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            business.name,
                            style: theme.textTheme.bodyLarge?.copyWith(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                              color: colorScheme.onSurface,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 3),
                          Flexible(
                            child: Text(
                              business.tagline ?? business.category,
                              style: theme.textTheme.bodySmall?.copyWith(
                                fontSize: 10,
                                color: colorScheme.onSurface
                                    .withValues(alpha: 0.6),
                                height: 1.2,
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                    // Sync Icon on the right
                    IconButton(
                      icon: Icon(
                        Icons.sync,
                        color: colorScheme.primary,
                      ),
                      // An ask, not a sync. This used to wait two seconds and
                      // then claim success without talking to anybody.
                      onPressed: () => ContactSyncModal.request(
                        context,
                        businessId: business.id,
                        businessName: business.name,
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),

        // Page indicators
        const SizedBox(height: 4),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(
            businesses.length,
            (index) => Padding(
              padding: const EdgeInsets.symmetric(horizontal: 3),
              child: DotIndicator(
                isActive: _currentPage == index,
              ),
            ),
          ),
        ),
      ],
    );
  }

  /// A glyph for the carousel, derived from the category.
  ///
  /// The API sends words, not emoji. Deriving beats shipping a name-keyed
  /// table: a category this build has never seen still renders.
  String _emojiFor(BusinessCard business) {
    final category = business.category.toLowerCase();

    return switch (category) {
      _ when category.contains('fashion') || category.contains('apparel') => '👗',
      _ when category.contains('food') || category.contains('restaurant') => '🍲',
      _ when category.contains('logistic') || category.contains('transport') => '🚚',
      _ when category.contains('electronic') || category.contains('gadget') => '📱',
      _ when category.contains('beauty') || category.contains('cosmetic') => '💄',
      _ when category.contains('health') || category.contains('pharmac') => '💊',
      _ when category.contains('shoe') || category.contains('footwear') => '👟',
      _ when category.contains('jewel') => '💍',
      _ when category.contains('tech') || category.contains('software') => '💻',
      _ when category.contains('home') || category.contains('furniture') => '🏠',
      _ => '🏪',
    };
  }
}
