import 'package:nelo/models/business_card.dart';
import 'package:nelo/screens/headers/headers.dart';

class DiscoverBusinesses extends StatefulWidget {
  /// Businesses whose audience includes a category this customer chose.
  /// The server applies that boundary; nothing here can widen it.
  final List<BusinessCard> businesses;

  const DiscoverBusinesses({super.key, required this.businesses});

  @override
  State<DiscoverBusinesses> createState() => _DiscoverBusinessesState();
}

class _DiscoverBusinessesState extends State<DiscoverBusinesses> {
  late PageController _pageController;
  int _currentPage = 0;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();

    // Auto-slide every 5 seconds
    Future.delayed(const Duration(seconds: 2), () {
      _autoSlide();
    });
  }

  void _autoSlide() {
    if (!mounted) return;

    Future.delayed(const Duration(seconds: 5), () {
      if (!mounted) return;

      final nextPage = (_currentPage + 1) % businesses.length;
      _pageController.animateToPage(
        nextPage,
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeInOut,
      );
      _autoSlide();
    });
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  /// The carousel's content, from the server.
  List<BusinessCard> get businesses => widget.businesses;

  @override
  Widget build(BuildContext context) {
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
                        AppToast.show(
                          context,
                          message:
                              'Syncing with ${business.name} successfully!',
                          type: ToastType.success,
                          duration: const Duration(seconds: 2),
                        );
                      },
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
