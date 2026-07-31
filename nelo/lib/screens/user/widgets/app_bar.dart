import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:nelo/logic/blocs/app/app_bloc.dart';
import 'package:nelo/screens/headers/headers.dart';
import 'package:nelo/screens/user/profile/profile_screen.dart';
import 'package:nelo/screens/user/settings_screen/settings_screen.dart';
import 'package:nelo/screens/user/widgets/shared_app_bar_actions.dart';

/// CUSTOMER dashboard header.
///
/// The name comes from the session rather than the widget: greeting somebody
/// by a name that is not theirs is the sort of thing that makes the rest of
/// the figures on this screen look invented too.
///
/// There is no verification badge here. Verification is a business tier that
/// an administrator grants — a customer has no such state, so a tick on their
/// avatar would be claiming something the server never said.
class DashboardAppBar extends StatelessWidget {
  const DashboardAppBar({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final textTheme = theme.textTheme;

    final name =
        context.select<AppBloc, String?>((bloc) => bloc.state.session?.user.name);

    // Falls back rather than showing a blank while the session loads, and
    // covers the funnel-skipped case where a name was never given.
    final display = (name == null || name.trim().isEmpty) ? 'You' : name;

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
                Container(
                  padding: const EdgeInsets.all(2),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: colorScheme.outlineVariant,
                      width: 2,
                    ),
                  ),
                  // No imageUrl: the API carries no avatar for a customer, so
                  // this draws their initial rather than a stranger's face.
                  child: NeloAvatar(name: display, size: 40),
                ),
                const SizedBox(width: 8),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      display,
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
