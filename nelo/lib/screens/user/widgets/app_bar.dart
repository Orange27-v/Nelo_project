import 'package:nelo/screens/headers/headers.dart';
import 'package:nelo/screens/user/profile/profile_screen.dart';
import 'package:nelo/screens/user/settings_screen/settings_screen.dart';
import 'package:nelo/screens/user/widgets/shared_app_bar_actions.dart';
class DashboardAppBar extends StatelessWidget {
  final bool isVerified;

  const DashboardAppBar({
    super.key,
    this.isVerified = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final textTheme = theme.textTheme;

    // Leading side only. The avatar starts on the content margin, matching the
    // cards below it; the trailing side is left flush with the screen edge so
    // SharedAppBarActions can place its glyphs where every other header does.
    return Padding(
      padding: const EdgeInsets.only(left: kScreenPadding),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // --- Left Side (Avatar and Welcome Message) ---
          InkWell(
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const ProfileScreen()),
              );
            },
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
                      child: const NeloAvatar(
                        name: 'Miracle Ojevwe',
                        imageUrl:
                            'https://randomuser.me/api/portraits/men/32.jpg',
                        size: 40,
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
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Miracle Ojevwe',
                      style: textTheme.bodyLarge?.copyWith(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: colorScheme.onSurface,
                      ),
                    ),
                    Text(
                      'Welcome back! 👋',
                      style: textTheme.bodyMedium?.copyWith(
                        fontSize: 12,
                        color: colorScheme.onSurface.withValues(alpha: 0.5),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // --- Right Side (Actions - Fixed Layout) ---
          SharedAppBarActions(
            onSettingsTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const SettingsScreen()),
            ),
          ),
        ],
      ),
    );
  }
}
