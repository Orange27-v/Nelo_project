import 'package:flutter/cupertino.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:nelo/data/api_exception.dart';
import 'package:nelo/data/repositories/session_repository.dart';
import 'package:nelo/logic/blocs/app/app_bloc.dart';
import 'package:nelo/logic/blocs/app/app_event.dart';
import 'package:nelo/logic/blocs/auth/user/user_auth_bloc.dart';
import 'package:nelo/logic/blocs/auth/user/user_auth_event.dart';
import 'package:nelo/logic/blocs/user/user_bloc.dart';
import 'package:nelo/screens/headers/headers.dart';
import 'package:nelo/screens/legal/legal_document_screen.dart';
import 'package:nelo/screens/user/settings_screen/edit_interests_screen.dart';
import 'package:nelo/screens/user/settings_screen/edit_profile_sheet.dart';

/// CUSTOMER settings.
///
/// Built from the shared settings kit, so this and the business settings
/// screen are the same design in two accents.
///
/// The two switches here are consent controls rather than preferences, and
/// they are labelled as such: with syncing off the account leaves every lead
/// search at once, which is a withdrawal of reach and not a mute button.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  static const _accent = kPrimaryColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return BlocConsumer<UserBloc, UserState>(
      listenWhen: (previous, current) =>
          (current.message != null && previous.message != current.message) ||
          (current.isDeleted && !previous.isDeleted),
      listener: (context, state) {
        if (state.isDeleted) {
          // The account is genuinely gone on the server by now, so the app
          // leaves rather than sitting on screens that no longer have data.
          context.read<UserAuthBloc>().add(const UserAuthReset());
          context.read<AppBloc>().add(const SignedOut());
          Navigator.of(context).popUntil((route) => route.isFirst);

          return;
        }

        AppToast.show(
          context,
          message: state.message!,
          type: ToastType.error,
        );
      },
      builder: (context, state) => Scaffold(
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
                  onTap: () => EditProfileSheet.show(context),
                ),
                SettingsRow(
                  icon: CupertinoIcons.phone,
                  title: 'Phone number',
                  value: state.phone,
                  accent: _accent,
                  // Deliberately not editable. The number is the account and
                  // the thing businesses paid to reach; changing it is a new
                  // signup, not a settings row.
                  onTap: () => AppToast.show(
                    context,
                    message: 'Your number is your account, so it cannot be '
                        'changed here.',
                    type: ToastType.info,
                  ),
                ),
                SettingsRow(
                  icon: CupertinoIcons.tag,
                  title: 'Interests',
                  value: state.interestSummary,
                  accent: _accent,
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const EditInterestsScreen(),
                    ),
                  ),
                ),
                SettingsRow(
                  icon: CupertinoIcons.checkmark_seal,
                  title: 'Consent record',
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
            const SizedBox(height: 24),

            SettingsGroup(
              label: 'Who can reach you',
              children: [
                SettingsSwitchRow(
                  icon: CupertinoIcons.arrow_2_squarepath,
                  title: 'Allow syncing',
                  description: 'Businesses can ask to connect with you. '
                      'Turning this off hides you from all of them.',
                  accent: _accent,
                  value: state.allowSyncing,
                  onChanged: (value) =>
                      context.read<UserBloc>().add(SyncingToggled(value)),
                ),
                SettingsSwitchRow(
                  icon: CupertinoIcons.pause_circle,
                  title: 'Pause earnings',
                  description: 'Stop new rewards opening. Syncs you already '
                      'have keep clearing as normal.',
                  accent: _accent,
                  value: state.pauseEarnings,
                  onChanged: (value) => context
                      .read<UserBloc>()
                      .add(EarningsPauseToggled(value)),
                ),
              ],
            ),
            const SizedBox(height: 24),

            SettingsGroup(
              label: 'Your data',
              children: [
                SettingsRow(
                  icon: CupertinoIcons.person_2,
                  title: 'Businesses with your number',
                  value: '${state.profile.disclosures}',
                  accent: _accent,
                  // Every one of these was a sync this person accepted, and
                  // the tally is theirs to see under NDPA.
                  onTap: () => AppToast.show(
                    context,
                    message: '${state.profile.disclosures} business'
                        '${state.profile.disclosures == 1 ? '' : 'es'} '
                        'received your number when you accepted a sync.',
                    type: ToastType.info,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),

            SettingsGroup(
              label: 'Mode',
              children: [
                SettingsRow(
                  icon: CupertinoIcons.arrow_right_arrow_left,
                  title: state.user?.hasBusinessProfile ?? false
                      ? 'Switch to business'
                      : 'Register a business',
                  accent: _accent,
                  onTap: () => _switchProfile(context),
                ),
              ],
            ),
            const SizedBox(height: 24),

            SettingsGroup(
              label: 'Support',
              children: [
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
                onPressed: state.isSubmitting
                    ? null
                    : () => _confirmDelete(context, state),
                child: Text(
                  state.isSubmitting ? 'Deleting…' : 'Delete my account',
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
      ),
    );
  }

  /// Move to the merchant side of this account.
  ///
  /// A round trip, not a local flag: the server issues a token scoped to one
  /// profile, which is what keeps a business session out of the customer
  /// routes. The response then drives the routing, so an account with no
  /// business profile lands in the merchant funnel rather than on a dashboard
  /// with nothing behind it.
  Future<void> _switchProfile(BuildContext context) async {
    final app = context.read<AppBloc>();
    final sessions = context.read<SessionRepository>();
    final navigator = Navigator.of(context);

    try {
      final session = await sessions.switchProfile();

      app.add(SessionRefreshed(session));
      navigator.popUntil((route) => route.isFirst);
    } on ApiException catch (error) {
      if (!context.mounted) return;

      // Staying put is the safe failure: the token in hand still works for
      // the side they are already on.
      AppToast.show(context, message: error.message, type: ToastType.error);
    }
  }

  /// Deletion is irreversible and forfeits pending earnings, so it goes
  /// through an explicit consent gate rather than a yes/no confirmation.
  ///
  /// The confirm now actually asks the server. It used to sign out locally
  /// and nothing else, which meant somebody was told their account was gone
  /// while it was still there, still reachable and still holding their data.
  void _confirmDelete(BuildContext context, UserState state) {
    final bloc = context.read<UserBloc>();
    final pending = state.profile.pending;

    DeleteAccountSheet.show(
      context: context,
      consequences: [
        if (pending.isPositive)
          'Your ${pending.formatGrouped()} still clearing is forfeited.'
        else
          'Any earnings that have not cleared are forfeited.',
        'Your sync history and every business connection are removed.',
        'Businesses you synced with keep contacts they already saved.',
        'Your WhatsApp number is released and can be signed up again.',
      ],
      consentLabel:
          'I understand my account and any uncleared earnings will be '
          'permanently deleted.',
      onConfirm: () => bloc.add(const AccountDeletionRequested()),
    );
  }

  void _confirmSignOut(BuildContext context) {
    AppBottomSheet.show(
      context: context,
      child: ConfirmationSheet(
        title: 'Sign out',
        message: 'Are you sure you want to sign out?',
        confirmButtonText: 'Yes, sign out',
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
