import 'package:nelo/screens/headers/headers.dart';

class DiscoverBusinesses extends StatefulWidget {
  const DiscoverBusinesses({super.key});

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

  final businesses = [
    {
      'emoji': '👗',
      'name': 'Emeka Fashion House',
      'tagline': 'Get 20% Off on all African attire this week!',
    },
    {
      'emoji': '🚚',
      'name': 'D\'Fresh Logistics',
      'tagline': 'Free delivery on orders above ₦5,000',
    },
    {
      'emoji': '🍰',
      'name': 'Anna\'s Bakery',
      'tagline': 'Order 3 cakes and get 1 free cupcake box',
    },
    {
      'emoji': '💻',
      'name': 'Tech Hub Solutions',
      'tagline': 'Get 15% discount on website development',
    },
  ];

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
                          business['emoji'] as String,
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
                            business['name'] as String,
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
                              business['tagline'] as String,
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
                        CustomSnackBar.show(
                          context,
                          message:
                              'Syncing with ${business['name']} successfully!',
                          contentType: ContentType.success,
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
}
