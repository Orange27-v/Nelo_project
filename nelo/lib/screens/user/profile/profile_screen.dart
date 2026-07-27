import 'package:flutter/cupertino.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:nelo/logic/blocs/user/user_bloc.dart';
import 'package:nelo/logic/blocs/user/user_state.dart';
import 'package:nelo/screens/headers/headers.dart';
import 'package:nelo/screens/user/settings_screen/settings_screen.dart';

/// CUSTOMER profile.
///
/// Was an onboarding form ("Complete your profile") sitting in a bottom-nav
/// tab, with a back button that popped nothing. It is now an actual profile:
/// identity header, earnings at a glance, then grouped details — the same
/// structure as the business profile, in the customer accent.
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  static const _accent = kPrimaryColor;
  static final _naira = NumberFormat.currency(symbol: '₦', decimalDigits: 0);

  /// Empty rather than "Not accepted" — a blank value reads as nothing to
  /// show, where a sentence in the value slot would truncate.
  static String _consentLabel(DateTime? at) =>
      at == null ? '' : DateFormat('d MMM yyyy').format(at);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return BlocBuilder<UserBloc, UserState>(
      builder: (context, state) {
        final name = state.name.isEmpty ? 'Your profile' : state.name;

        return Scaffold(
          backgroundColor: theme.scaffoldBackgroundColor,
          appBar: CustomAppBar(
            title: 'Profile',
            // A bottom-nav tab has nothing to pop; only show it when pushed.
            showBackButton: Navigator.of(context).canPop(),
            onBackButtonPressed: () => Navigator.of(context).pop(),
            actions: [
              IconButton(
                icon: const Icon(CupertinoIcons.settings, size: 20),
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const SettingsScreen()),
                ),
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
            children: [
              ProfileHeaderCard(
                name: name,
                subtitle: state.phone,
                accent: _accent,
                isVerified: true,
                avatarUrl: 'https://randomuser.me/api/portraits/men/32.jpg',
                actionLabel: 'Edit profile',
                onAction: () {},
              ),
              const SizedBox(height: 16),
              _StatsStrip(
                accent: _accent,
                items: [
                  ('${state.totalSyncs}', 'Syncs'),
                  (_naira.format(state.totalEarned), 'Earned'),
                  ('${state.pendingSyncs}', 'Pending'),
                ],
              ),
              const SizedBox(height: 24),
              SettingsGroup(
                label: 'Your details',
                children: [
                  SettingsRow(
                    icon: CupertinoIcons.person,
                    title: 'Full name',
                    value: state.name,
                    accent: _accent,
                    onTap: () {},
                  ),
                  SettingsRow(
                    icon: CupertinoIcons.phone,
                    title: 'Phone number',
                    value: state.phone,
                    accent: _accent,
                    onTap: () {},
                  ),
                  SettingsRow(
                    icon: CupertinoIcons.location,
                    title: 'Location',
                    value: state.location,
                    accent: _accent,
                    onTap: () {},
                  ),
                  SettingsRow(
                    icon: CupertinoIcons.tag,
                    title: 'Interests',
                    value: state.interestSummary,
                    accent: _accent,
                    onTap: () {},
                  ),
                ],
              ),
              const SizedBox(height: 24),
              SettingsGroup(
                label: 'Activity',
                children: [
                  SettingsRow(
                    icon: CupertinoIcons.arrow_2_squarepath,
                    title: 'Sync history',
                    accent: _accent,
                    onTap: () {},
                  ),
                  SettingsRow(
                    icon: CupertinoIcons.money_dollar_circle,
                    title: 'Earnings',
                    accent: _accent,
                    onTap: () {},
                  ),
                  SettingsRow(
                    icon: CupertinoIcons.checkmark_seal,
                    title: 'Consent record',
                    value: _consentLabel(state.consentAcceptedAt),
                    accent: _accent,
                    onTap: () {},
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Three compact figures under the header.
class _StatsStrip extends StatelessWidget {
  final List<(String, String)> items;
  final Color accent;

  const _StatsStrip({required this.items, required this.accent});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 18),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(kDefaultBorderRadius),
      ),
      child: Row(
        children: [
          for (var i = 0; i < items.length; i++) ...[
            Expanded(
              child: Column(
                children: [
                  Text(
                    items[i].$1,
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: accent,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    items[i].$2,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color:
                          theme.colorScheme.onSurface.withValues(alpha: 0.45),
                    ),
                  ),
                ],
              ),
            ),
            if (i != items.length - 1)
              Container(
                width: 1,
                height: 28,
                color: theme.dividerColor.withValues(alpha: 0.5),
              ),
          ],
        ],
      ),
    );
  }
}
