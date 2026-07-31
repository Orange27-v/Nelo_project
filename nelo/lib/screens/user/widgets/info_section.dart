import 'package:nelo/models/home_banner.dart';
import 'package:nelo/screens/headers/headers.dart';

/// The promotional strip on the customer dashboard.
///
/// A thin pass-through now that the artwork comes from the server: it used to
/// name three bundled JPEGs, which meant changing a promotion meant shipping a
/// release and waiting on a store review. With nothing to show it renders
/// nothing — no strip, no gap.
class InfoSection extends StatelessWidget {
  const InfoSection({
    super.key,
    required this.banners,
    this.dismissible = true,
  });

  final List<HomeBanner> banners;

  /// Whether the close button is offered.
  final bool dismissible;

  @override
  Widget build(BuildContext context) => AdsSection(
        banners: banners,
        showDismissButton: dismissible,
      );
}
