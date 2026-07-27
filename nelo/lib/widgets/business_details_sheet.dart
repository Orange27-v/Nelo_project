import 'package:nelo/screens/headers/headers.dart';

/// Detail sheet for a business.
///
/// Opened from several places with different shapes of map — catalogue
/// entries, sync requests and business leads — so every field is read
/// defensively rather than cast.
class BusinessDetailsSheet extends StatelessWidget {
  final Map<String, dynamic> business;

  const BusinessDetailsSheet({super.key, required this.business});

  String get _name => (business['name'] ?? '').toString();

  String get _category => (business['category'] ?? '').toString();

  String? get _image {
    final value = business['image'];
    return value is String && value.isNotEmpty ? value : null;
  }

  /// Awards this business has actually been given. Empty unless the data
  /// says otherwise — never invented for display.
  List<String> get _awards {
    final value = business['awards'];
    return value is List ? value.whereType<String>().toList() : const [];
  }

  Future<void> _handleSync(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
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

    navigator.pop(); // the loading dialog
    navigator.pop(); // the sheet

    messenger.showSnackBar(
      const SnackBar(
        content: Text('Business synced successfully!'),
        duration: Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Padding(
      padding: const EdgeInsets.all(24.0),
      child: DefaultTabController(
        length: 3,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Stack(
              children: [
                NeloAvatar(
                  name: _name,
                  imageUrl: _image,
                  size: 80,
                ),
                if (business['isVerified'] ?? false)
                  Positioned(
                    bottom: 0,
                    right: 0,
                    child: Container(
                      padding: const EdgeInsets.all(2),
                      decoration: BoxDecoration(
                        color: colorScheme.surface,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.verified,
                        color: colorScheme.primary,
                        size: 20,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              _name,
              style: theme.textTheme.headlineSmall,
            ),
            const SizedBox(height: 8),
            Text(
              _category,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colorScheme.onSurface.withValues(alpha: 0.5),
              ),
            ),
            const SizedBox(height: 24),
            TabBar(
              tabs: const [
                Tab(text: 'Info'),
                Tab(text: 'Products'),
                Tab(text: 'Address'),
              ],
              labelColor: colorScheme.onSurface,
              unselectedLabelColor:
                  colorScheme.onSurface.withValues(alpha: 0.5),
              indicatorColor: colorScheme.primary,
            ),
            SizedBox(
              height: 150,
              child: TabBarView(
                children: [
                  _buildInfoTab(context),
                  _buildProductsTab(),
                  _buildAddressTab(context),
                ],
              ),
            ),
            const SizedBox(height: 24),
            // Both actions live in the footer, side by side. View Profile
            // was previously stranded inside the Info tab, so it only
            // appeared on one of the three tabs.
            Row(
              children: [
                Expanded(
                  child: CustomButton.outline(
                    text: 'View Profile',
                    onPressed: () {
                      // TODO: Navigate to Business Profile
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: CustomButton.primary(
                    text: 'Sync Now',
                    onPressed: () => _handleSync(context),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoTab(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(vertical: 16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'About Us',
            style: Theme.of(context)
                .textTheme
                .titleMedium
                ?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Text(
            business['info'] ?? 'No description available.',
            textAlign: TextAlign.start,
            style: Theme.of(context).textTheme.bodyLarge,
          ),
          const SizedBox(height: 16),

          // Awards, only when the business actually has some.
          //
          // This block used to be `if (true)` with two hardcoded awards, so
          // every business advertised the same recognition. On a marketplace
          // that sells verification, invented credentials are worse than none.
          if (_awards.isNotEmpty) ...[
            Text(
              'Awards & Recognition',
              style: Theme.of(context)
                  .textTheme
                  .titleMedium
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final award in _awards) ...[
                  Text(
                    award,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          fontStyle: FontStyle.italic,
                        ),
                  ),
                  const Divider(),
                  const SizedBox(height: 8),
                ],
              ],
            ),
            const SizedBox(height: 8),
          ],
          if (business['website'] != null ||
              business['phone'] != null ||
              business['email'] != null ||
              business['hours'] != null) ...[
            Text(
              'Contact Information',
              style: Theme.of(context)
                  .textTheme
                  .titleMedium
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
          ],
          if (business['website'] != null)
            _buildInfoRow(context, Icons.language, business['website']),
          if (business['phone'] != null)
            _buildInfoRow(context, Icons.phone, business['phone']),
          if (business['email'] != null)
            _buildInfoRow(context, Icons.email, business['email']),
          if (business['hours'] != null)
            _buildInfoRow(context, Icons.access_time, business['hours']),
          if (business['facebook'] != null ||
              business['twitter'] != null ||
              business['instagram'] != null ||
              business['linkedin'] != null ||
              business['youtube'] != null) ...[
            const SizedBox(height: 16),
            Text(
              'Social Media',
              style: Theme.of(context)
                  .textTheme
                  .titleMedium
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
          ],
          if (business['facebook'] != null)
            _buildInfoRow(context, Icons.facebook, business['facebook']),
          if (business['twitter'] != null)
            _buildInfoRow(context, Icons.alternate_email, business['twitter']),
          if (business['instagram'] != null)
            _buildInfoRow(context, Icons.camera_alt, business['instagram']),
          if (business['linkedin'] != null)
            _buildInfoRow(context, Icons.link, business['linkedin']),
          if (business['youtube'] != null)
            _buildInfoRow(context, Icons.play_arrow, business['youtube']),
        ],
      ),
    );
  }

  Widget _buildInfoRow(BuildContext context, IconData icon, String text) {
    String? launchUrlString;
    if (icon == Icons.phone) {
      launchUrlString = 'tel:$text';
    } else if (icon == Icons.email) {
      launchUrlString = 'mailto:$text';
    } else if (icon == Icons.language ||
        icon == Icons.facebook ||
        icon == Icons.alternate_email ||
        icon == Icons.camera_alt ||
        icon == Icons.link ||
        icon == Icons.play_arrow) {
      // Assume it's a URL, add http if missing
      launchUrlString = text.startsWith('http') ? text : 'http://$text';
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: InkWell(
        onTap: launchUrlString != null
            ? () async {
                final Uri url = Uri.parse(launchUrlString!);
                if (await canLaunchUrl(url)) {
                  await launchUrl(url);
                } else {
                  if (!context.mounted) return;
                  CustomSnackBar.show(
                    context,
                    message: 'Could not launch $text',
                    contentType: ContentType.failure,
                  );
                }
              }
            : null,
        child: Row(
          children: [
            Icon(icon,
                size: 16,
                color: Theme.of(context)
                    .colorScheme
                    .onSurface
                    .withValues(alpha: 0.5)),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                text,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      fontSize: 12,
                      color: Theme.of(context).colorScheme.onSurface,
                      decoration: launchUrlString != null
                          ? TextDecoration.underline
                          : TextDecoration.none,
                    ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProductsTab() {
    // This sheet is opened with several different maps — catalogue entries
    // carry `products`, but sync leads do not. A blind cast of the missing
    // key threw "Null is not a subtype of List<dynamic>".
    final raw = business['products'];
    final displayedProducts = raw is List
        ? raw.whereType<String>().take(9).toList()
        : const <String>[];

    if (displayedProducts.isEmpty) {
      return const Center(
        child: Text('No products available.'),
      );
    }

    return GridView.builder(
      padding: const EdgeInsets.all(8.0),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3, // 3 columns
        crossAxisSpacing: 8.0,
        mainAxisSpacing: 8.0,
        childAspectRatio: 1.0, // Perfect squares
      ),
      itemCount: displayedProducts.length,
      itemBuilder: (context, index) {
        return ClipRRect(
          borderRadius: BorderRadius.circular(8), // Rounded edges
          child: Image.network(
            displayedProducts[index],
            fit: BoxFit.cover,
            errorBuilder: (context, error, stackTrace) {
              return Container(
                color: Theme.of(context)
                    .colorScheme
                    .onSurface
                    .withValues(alpha: 0.1),
                child: Icon(Icons.broken_image,
                    color: Theme.of(context)
                        .colorScheme
                        .onSurface
                        .withValues(alpha: 0.4)),
              );
            },
          ),
        );
      },
    );
  }

  Widget _buildAddressTab(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(vertical: 16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildInfoRow(
              context,
              Icons.location_on_outlined,
              business['fullAddress'] ??
                  business['address'] ??
                  'No address available.'),
          if (business['city'] != null)
            _buildInfoRow(context, Icons.location_city, business['city']),
          if (business['state'] != null)
            _buildInfoRow(context, Icons.map, business['state']),
          if (business['zipCode'] != null)
            _buildInfoRow(
                context, Icons.local_post_office, business['zipCode']),
          const SizedBox(height: 16),
          if (business['latitude'] != null && business['longitude'] != null)
            CustomButton.primary(
              text: 'Get Directions',
              onPressed: () {
                // Implement navigation to map app
                debugPrint('Get directions to ${business['address']}');
              },
            ),
        ],
      ),
    );
  }
}
