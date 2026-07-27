import 'package:flutter/cupertino.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:nelo/logic/blocs/app/app_bloc.dart';
import 'package:nelo/logic/blocs/app/app_event.dart';
import 'package:nelo/logic/blocs/auth/business/business_auth_bloc.dart';
import 'package:nelo/logic/blocs/auth/business/business_auth_event.dart';
import 'package:nelo/logic/blocs/business/business_bloc.dart';
import 'package:nelo/logic/blocs/business/business_state.dart';
import 'package:nelo/screens/headers/headers.dart';
import 'package:nelo/screens/business/widgets/business_app_bar_actions.dart';
import 'package:nelo/screens/legal/legal_document_screen.dart';

/// BUSINESS settings.
///
/// The same shared kit as the customer settings screen, in the teal business
/// accent. The groups differ because a merchant manages an organisation, a
/// payout account and who they are allowed to reach.
class BusinessSettingsScreen extends StatelessWidget {
  const BusinessSettingsScreen({super.key});

  static const _accent = kBusinessAccent;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return BlocBuilder<BusinessBloc, BusinessState>(
      builder: (context, state) {
        return Scaffold(
          backgroundColor: theme.scaffoldBackgroundColor,
          appBar: CustomAppBar(
            title: 'Settings',
            showBackButton: true,
            onBackButtonPressed: () => Navigator.of(context).pop(),
            actions: const [BusinessAppBarActions(showSettings: false)],
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
            children: [
              SettingsGroup(
                label: 'Business',
                children: [
                  SettingsRow(
                    icon: CupertinoIcons.building_2_fill,
                    title: 'Business name',
                    value: state.businessName,
                    accent: _accent,
                    onTap: () {},
                  ),
                  SettingsRow(
                    icon: CupertinoIcons.tag,
                    title: 'Category',
                    value: state.category,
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
                    icon: CupertinoIcons.clock,
                    title: 'Working hours',
                    value: state.workingHours,
                    accent: _accent,
                    onTap: () {},
                  ),
                ],
              ),
              const SizedBox(height: 24),

              SettingsGroup(
                label: 'Verification',
                children: [
                  SettingsRow(
                    icon: CupertinoIcons.checkmark_seal,
                    title: 'Verification badge',
                    value: 'Verified',
                    accent: _accent,
                    onTap: () {},
                  ),
                ],
              ),
              const SizedBox(height: 24),

              SettingsGroup(
                label: 'Syncing',
                children: [
                  SettingsRow(
                    icon: CupertinoIcons.person_2,
                    title: 'Target audience',
                    accent: _accent,
                    onTap: () {},
                  ),
                  SettingsRow(
                    icon: CupertinoIcons.arrow_2_squarepath,
                    title: 'Sync preferences',
                    value: 'Customers only',
                    accent: _accent,
                    onTap: () {},
                  ),
                ],
              ),
              const SizedBox(height: 24),

              SettingsGroup(
                label: 'Money',
                children: [
                  SettingsRow(
                    icon: CupertinoIcons.creditcard,
                    title: 'Payout account',
                    accent: _accent,
                    onTap: () {},
                  ),
                  SettingsRow(
                    icon: CupertinoIcons.doc_plaintext,
                    title: 'Billing & invoices',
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
                    title: 'Switch to customer',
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
                    icon: CupertinoIcons.bell,
                    title: 'Notifications',
                    accent: _accent,
                    onTap: () {},
                  ),
                  SettingsRow(
                    icon: CupertinoIcons.question_circle,
                    title: 'Help centre',
                    accent: _accent,
                    onTap: () {},
                  ),
                  SettingsRow(
                    icon: CupertinoIcons.lock_shield,
                    title: 'Privacy policy',
                    accent: _accent,
                    onTap: () => LegalDocumentScreen.open(
                      context,
                      document: kBusinessPrivacy,
                    ),
                  ),
                  SettingsRow(
                    icon: CupertinoIcons.doc_text,
                    title: 'Terms and conditions',
                    accent: _accent,
                    onTap: () => LegalDocumentScreen.open(
                      context,
                      document: kBusinessTerms,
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
                  'Nelo for Business v1.0.0',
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

  /// A merchant loses wallet credit and live promotions, so deletion goes
  /// through an explicit consent gate rather than a yes/no confirmation.
  void _confirmDelete(BuildContext context) {
    DeleteAccountSheet.show(
      context: context,
      consequences: const [
        'Any remaining wallet balance is forfeited and cannot be withdrawn.',
        'Your business is removed from Discover and stops appearing to '
            'customers.',
        'Running promotions are cancelled with no refund.',
        'Your synced customer list and all sync history are deleted.',
      ],
      consentLabel:
          'I understand my business account, wallet balance and customer '
          'list will be permanently deleted.',
      onConfirm: () {
        context.read<BusinessAuthBloc>().add(const BusinessAuthReset());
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
        message: 'Are you sure you want to sign out of your business account?',
        confirmButtonText: 'Yes, Sign Out',
        onConfirm: () {
          context.read<BusinessAuthBloc>().add(const BusinessAuthReset());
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
