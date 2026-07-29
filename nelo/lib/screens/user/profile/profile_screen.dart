import 'package:flutter/cupertino.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:nelo/logic/blocs/user/user_bloc.dart';
import 'package:nelo/screens/headers/headers.dart';
import 'package:nelo/screens/legal/legal_document_screen.dart';
import 'package:nelo/screens/user/settings_screen/edit_interests_screen.dart';
import 'package:nelo/screens/user/settings_screen/edit_profile_sheet.dart';
import 'package:nelo/screens/user/settings_screen/settings_screen.dart';

/// CUSTOMER profile.
///
/// The three figures at the top are the server's: total syncs, cleared
/// earnings, and how many rewards are still inside their window. "Earned" is
/// deliberately cleared money only — pending money becomes theirs if the
/// connection holds, and showing it as earned would be counting it twice on
/// the day it clears.
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  static const _accent = kPrimaryColor;

  @override
  void initState() {
    super.initState();
    context.read<UserBloc>().add(const UserProfileRequested());
  }

  Future<void> _refresh() async {
    context.read<UserBloc>().add(const UserProfileRequested(silent: true));

    await context
        .read<UserBloc>()
        .stream
        .firstWhere((state) => !state.isLoading);
  }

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
          body: RefreshIndicator(
            onRefresh: _refresh,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
              physics: const AlwaysScrollableScrollPhysics(),
              children: [
                ProfileHeaderCard(
                  name: name,
                  subtitle: state.phone,
                  accent: _accent,
                  actionLabel: 'Edit profile',
                  onAction: () => EditProfileSheet.show(context),
                ),
                const SizedBox(height: 16),
                _StatsStrip(
                  accent: _accent,
                  items: [
                    ('${state.totalSyncs}', 'Syncs'),
                    (state.totalEarned.formatGrouped(), 'Earned'),
                    ('${state.pendingSyncs}', 'Clearing'),
                  ],
                ),
                if (state.needsReconsent) ...[
                  const SizedBox(height: 16),
                  _ReconsentNotice(
                    onRead: () => LegalDocumentScreen.open(
                      context,
                      document: kUserTerms,
                    ),
                  ),
                ],
                const SizedBox(height: 24),
                SettingsGroup(
                  label: 'Your details',
                  children: [
                    SettingsRow(
                      icon: CupertinoIcons.person,
                      title: 'Full name',
                      value: state.name,
                      accent: _accent,
                      onTap: () => EditProfileSheet.show(context),
                    ),
                    SettingsRow(
                      icon: CupertinoIcons.phone,
                      title: 'Phone number',
                      value: state.phone,
                      accent: _accent,
                      onTap: () => AppToast.show(
                        context,
                        message: 'Your number is your account, so it cannot '
                            'be changed here.',
                        type: ToastType.info,
                      ),
                    ),
                    SettingsRow(
                      icon: CupertinoIcons.location,
                      title: 'Location',
                      value: state.location,
                      accent: _accent,
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const SettingsScreen(),
                        ),
                      ),
                    ),
                    SettingsRow(
                      icon: CupertinoIcons.tag,
                      title: 'Interests',
                      value: state.interestSummary,
                      accent: _accent,
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const EditInterestsScreen(),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                SettingsGroup(
                  label: 'Your record',
                  children: [
                    SettingsRow(
                      icon: CupertinoIcons.arrow_2_squarepath,
                      title: 'Active connections',
                      value: '${state.profile.activeSyncs}',
                      accent: _accent,
                    ),
                    // "Who has my number?" — every one of these was a sync
                    // this person accepted, and NDPA makes the tally theirs.
                    SettingsRow(
                      icon: CupertinoIcons.person_2,
                      title: 'Businesses with your number',
                      value: '${state.profile.disclosures}',
                      accent: _accent,
                    ),
                    SettingsRow(
                      icon: CupertinoIcons.checkmark_seal,
                      title: 'Terms accepted',
                      value: state.profile.consent == null
                          ? ''
                          : DateFormat('d MMM yyyy')
                              .format(state.profile.consent!.acceptedAt),
                      accent: _accent,
                      onTap: () => LegalDocumentScreen.open(
                        context,
                        document: kUserTerms,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// The terms have moved since this person accepted them.
///
/// Shown rather than silently re-prompted: what changed is a question they are
/// entitled to answer for themselves before agreeing again.
class _ReconsentNotice extends StatelessWidget {
  const _ReconsentNotice({required this.onRead});

  final VoidCallback onRead;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: theme.colorScheme.errorContainer.withValues(alpha: 0.35),
        borderRadius: BorderRadius.circular(kDefaultBorderRadius),
      ),
      child: Row(
        children: [
          Icon(
            CupertinoIcons.doc_text,
            size: 18,
            color: theme.colorScheme.error,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'Our terms have been updated since you accepted them.',
              style: theme.textTheme.bodySmall,
            ),
          ),
          TextButton(onPressed: onRead, child: const Text('Read')),
        ],
      ),
    );
  }
}

/// Three compact figures under the header.
class _StatsStrip extends StatelessWidget {
  const _StatsStrip({required this.items, required this.accent});

  final List<(String, String)> items;
  final Color accent;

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
