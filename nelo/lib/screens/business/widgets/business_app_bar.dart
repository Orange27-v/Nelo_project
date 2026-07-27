import 'package:nelo/screens/business/profile/business_profile_screen.dart';
import 'package:nelo/screens/business/settings/business_settings_screen.dart';
import 'package:nelo/screens/headers/headers.dart';
import 'package:nelo/screens/user/widgets/shared_app_bar_actions.dart';

/// BUSINESS dashboard header.
///
/// Same anatomy as the customer header (DashboardAppBar): a tappable avatar
/// opening the profile, a two-line identity block, and the shared action
/// cluster. Only the copy and the destinations differ.
class BusinessAppBar extends StatelessWidget {
  final String businessName;
  final bool isVerified;

  const BusinessAppBar({
    super.key,
    this.businessName = 'Nelo Business',
    this.isVerified = true,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final textTheme = theme.textTheme;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: InkWell(
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const BusinessProfileScreen(),
                ),
              ),
              child: Row(
                children: [
                  Stack(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(2),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: colorScheme.outlineVariant,
                            width: 2,
                          ),
                        ),
                        child: const CircleAvatar(
                          radius: 20,
                          backgroundImage: AssetImage(
                            'assets/images/profile_placeholder.png',
                          ),
                        ),
                      ),
                      VerificationBadge(
                        isVerified: isVerified,
                        size: 12,
                        bottom: 0,
                        right: 0,
                      ),
                    ],
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          businessName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.bodyLarge?.copyWith(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: colorScheme.onSurface,
                          ),
                        ),
                        Text(
                          isVerified
                              ? 'Verified business'
                              : 'Get verified to grow',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.bodyMedium?.copyWith(
                            fontSize: 12,
                            color:
                                colorScheme.onSurface.withValues(alpha: 0.5),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          SharedAppBarActions(
            onSettingsTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => const BusinessSettingsScreen(),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
