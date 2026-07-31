import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:nelo/logic/blocs/app/app_bloc.dart';
import 'package:nelo/models/session.dart';
import 'package:nelo/screens/business/profile/business_profile_screen.dart';
import 'package:nelo/screens/business/settings/business_settings_screen.dart';
import 'package:nelo/screens/headers/headers.dart';
import 'package:nelo/screens/user/widgets/shared_app_bar_actions.dart';

/// BUSINESS dashboard header.
///
/// Same anatomy as the customer header (DashboardAppBar): a tappable avatar
/// opening the profile, a two-line identity block, and the shared action
/// cluster. Only the copy and the destinations differ.
///
/// Both the name and the badge come from the session. The badge in particular
/// has to: verification is granted by an administrator, and a header that
/// asserted it by default would be showing every merchant a mark they have
/// not earned.
class BusinessAppBar extends StatelessWidget {
  const BusinessAppBar({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final textTheme = theme.textTheme;

    final business =
        context.select<AppBloc, SessionBusiness?>((b) => b.state.session?.business);

    final businessName = business?.name ?? 'Your business';
    final isVerified = business?.isVerified ?? false;

    // This header scrolls with the page rather than sitting in an AppBar, so
    // it has to reproduce what an AppBar would give it: kToolbarHeight, which
    // centres the icons where every other screen's icons sit, and no trailing
    // padding, which lets SharedAppBarActions place its glyphs on the same
    // edge. Its screen keeps the horizontal margin off the scroll view and
    // pads its content instead so this row stays full-bleed.
    return SizedBox(
      height: kToolbarHeight,
      child: Padding(
        padding: const EdgeInsets.only(left: kScreenPadding),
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
                          // The initial, not a stock portrait: the API carries
                          // no logo for a business, and a stranger's face on a
                          // merchant's own dashboard reads as somebody else's
                          // account.
                          child: NeloAvatar(name: businessName, size: 40),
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
      ),
    );
  }
}
