import 'package:flutter/cupertino.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:nelo/logic/blocs/app/app_bloc.dart';
import 'package:nelo/logic/blocs/app/app_event.dart';
import 'package:nelo/logic/blocs/auth/user/user_auth_bloc.dart';
import 'package:nelo/logic/blocs/auth/user/user_auth_event.dart';
import 'package:nelo/logic/blocs/user/user_bloc.dart';
import 'package:nelo/logic/blocs/user/user_event.dart';
import 'package:nelo/logic/blocs/user/user_state.dart';
import 'package:nelo/screens/headers/headers.dart';
import 'package:nelo/screens/legal/legal_document_screen.dart';

/// CUSTOMER settings.
///
/// Built from the shared settings kit, so this and the business settings
/// screen are the same design in two accents. Grouped cards on the grey
/// page, tinted icon tiles, values shown inline rather than as subtitles.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  static const _accent = kPrimaryColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return BlocBuilder<UserBloc, UserState>(
      builder: (context, state) {
        return Scaffold(
          backgroundColor: theme.scaffoldBackgroundColor,
          appBar: CustomAppBar(
            title: 'Settings',
            showBackButton: true,
            onBackButtonPressed: () => Navigator.of(context).pop(),
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
            children: [
              SettingsGroup(
                label: 'Profile',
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
                    icon: CupertinoIcons.tag,
                    title: 'Interests',
                    value: state.interestSummary,
                    accent: _accent,
                    onTap: () {},
                  ),
                  SettingsRow(
                    icon: CupertinoIcons.checkmark_seal,
                    title: 'Consent record',
                    value: state.consentAcceptedAt == null
                        ? ''
                        : DateFormat('d MMM yyyy')
                            .format(state.consentAcceptedAt!),
                    accent: _accent,
                    onTap: () {},
                  ),
                ],
              ),
              const SizedBox(height: 24),

              SettingsGroup(
                label: 'Preferences',
                children: [
                  SettingsSwitchRow(
                    icon: CupertinoIcons.arrow_2_squarepath,
                    title: 'Allow syncing',
                    description: 'Let businesses send you sync requests',
                    accent: _accent,
                    value: state.allowSyncing,
                    onChanged: (v) =>
                        context.read<UserBloc>().add(ToggleSyncing(v)),
                  ),
                  SettingsSwitchRow(
                    icon: CupertinoIcons.pause_circle,
                    title: 'Pause earnings',
                    description: 'Temporarily stop new syncs',
                    accent: _accent,
                    value: state.pauseEarnings,
                    onChanged: (v) =>
                        context.read<UserBloc>().add(TogglePauseEarnings(v)),
                  ),
                  SettingsRow(
                    icon: CupertinoIcons.bell,
                    title: 'Notifications',
                    accent: _accent,
                    onTap: () {},
                  ),
                ],
              ),
              const SizedBox(height: 24),

              SettingsGroup(
                label: 'Mode',
                children: [
                  SettingsRow(
                    icon: CupertinoIcons.arrow_right_arrow_left,
                    title: 'Switch to business',
                    accent: _accent,
                    onTap: () {},
                  ),
                ],
              ),
              const SizedBox(height: 24),

              SettingsGroup(
                label: 'Support',
                children: [
                  SettingsRow(
                    icon: CupertinoIcons.question_circle,
                    title: 'Help centre',
                    accent: _accent,
                    onTap: () {},
                  ),
                  // Read-only from here: someone re-reading what they already
                  // accepted should not be asked to accept it again.
                  SettingsRow(
                    icon: CupertinoIcons.lock_shield,
                    title: 'Privacy policy',
                    accent: _accent,
                    onTap: () => LegalDocumentScreen.open(
                      context,
                      document: kUserPrivacy,
                    ),
                  ),
                  SettingsRow(
                    icon: CupertinoIcons.doc_text,
                    title: 'Terms and conditions',
                    accent: _accent,
                    onTap: () => LegalDocumentScreen.open(
                      context,
                      document: kUserTerms,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),

              SettingsGroup(
                children: [
                  SettingsRow(
                    icon: CupertinoIcons.square_arrow_right,
                    title: 'Sign out',
                    accent: _accent,
                    isDestructive: true,
                    onTap: () => _confirmSignOut(context),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Center(
                child: TextButton(
                  onPressed: () => _confirmDelete(context),
                  child: Text(
                    'Delete my account',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: Colors.red.withValues(alpha: 0.8),
                      fontWeight: FontWeight.w600,
                      decoration: TextDecoration.underline,
                      decorationColor: Colors.red.withValues(alpha: 0.4),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Center(
                child: Text(
                  'Nelo v1.0.0',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.3),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  /// Deletion is irreversible and forfeits pending earnings, so it goes
  /// through an explicit consent gate rather than a yes/no confirmation.
  void _confirmDelete(BuildContext context) {
    DeleteAccountSheet.show(
      context: context,
      consequences: const [
        'Any pending earnings that have not cleared are forfeited.',
        'Your sync history and every business connection are removed.',
        'Businesses you synced with keep contacts they already saved.',
        'Your WhatsApp number is released and can be signed up again.',
      ],
      consentLabel:
          'I understand my account and any uncleared earnings will be '
          'permanently deleted.',
      onConfirm: () {
        context.read<UserAuthBloc>().add(const UserAuthReset());
        context.read<AppBloc>().add(const SignedOut());
        Navigator.of(context).popUntil((route) => route.isFirst);
      },
    );
  }

  void _confirmSignOut(BuildContext context) {
    AppBottomSheet.show(
      context: context,
      child: ConfirmationSheet(
        title: 'Sign Out',
        message: 'Are you sure you want to sign out?',
        confirmButtonText: 'Yes, Sign Out',
        onConfirm: () {
          // Clear the customer journey, then hand the root router back to
          // role selection.
          context.read<UserAuthBloc>().add(const UserAuthReset());
          context.read<AppBloc>().add(const SignedOut());

          // Settings is a pushed route, so it would otherwise sit on top of
          // the new root. popUntil (not pop) — ConfirmationSheet has already
          // dismissed itself, and a second pop would empty the history.
          Navigator.of(context).popUntil((route) => route.isFirst);
        },
      ),
    );
  }
}
