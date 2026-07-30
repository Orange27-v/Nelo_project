import 'package:flutter/cupertino.dart';
import 'package:nelo/data/api_exception.dart';
import 'package:nelo/data/repositories/onboarding_repository.dart';
import 'package:nelo/data/repositories/session_repository.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:nelo/logic/blocs/app/app_bloc.dart';
import 'package:nelo/logic/blocs/app/app_event.dart';
import 'package:nelo/logic/blocs/auth/business/business_auth_bloc.dart';
import 'package:nelo/logic/blocs/auth/business/business_auth_event.dart';
import 'package:nelo/logic/blocs/business/business_bloc.dart';
import 'package:nelo/logic/blocs/navigation/navigation_bloc.dart';
import 'package:nelo/logic/blocs/navigation/navigation_event.dart';
import 'package:nelo/screens/business/profile/edit_audience_screen.dart';
import 'package:nelo/screens/business/profile/edit_business_sheet.dart';
import 'package:nelo/screens/headers/headers.dart';
import 'package:nelo/screens/business/widgets/business_app_bar_actions.dart';
import 'package:nelo/screens/legal/legal_document_screen.dart';

/// BUSINESS settings.
///
/// The same shared kit as the customer settings screen, in the teal business
/// accent. The groups differ because a merchant manages an organisation, a
/// payout account and who they are allowed to reach.
class BusinessSettingsScreen extends StatefulWidget {
  const BusinessSettingsScreen({super.key});

  @override
  State<BusinessSettingsScreen> createState() =>
      _BusinessSettingsScreenState();
}

class _BusinessSettingsScreenState extends State<BusinessSettingsScreen> {

  static const _accent = kBusinessAccent;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return BlocConsumer<BusinessBloc, BusinessState>(
      listenWhen: (previous, current) =>
          current.message != null && previous.message != current.message,
      listener: (context, state) => AppToast.show(
        context,
        message: state.message!,
        type: ToastType.error,
      ),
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
                    onTap: () => EditBusinessSheet.show(context),
                  ),
                  SettingsRow(
                    icon: CupertinoIcons.tag,
                    title: 'Category',
                    value: state.category,
                    accent: _accent,
                    onTap: () => EditBusinessSheet.show(context),
                  ),
                  SettingsRow(
                    icon: CupertinoIcons.location,
                    title: 'Location',
                    value: state.location,
                    accent: _accent,
                    onTap: () => EditBusinessSheet.show(context),
                  ),
                ],
              ),
              const SizedBox(height: 24),

              SettingsGroup(
                label: 'Verification',
                children: [
                  // Read-only. Verification raises visibility in Discover, so
                  // it is granted by an administrator — a merchant who could
                  // set it here would be buying prominence by asking for it.
                  SettingsRow(
                    icon: CupertinoIcons.checkmark_seal,
                    title: 'Verification badge',
                    value: switch (state.verificationTier) {
                      'none' => 'Not verified',
                      final tier => tier[0].toUpperCase() + tier.substring(1),
                    },
                    accent: _accent,
                  ),
                ],
              ),
              const SizedBox(height: 24),

              SettingsGroup(
                label: 'Who you reach',
                children: [
                  SettingsRow(
                    icon: CupertinoIcons.person_2,
                    title: 'Target audience',
                    accent: _accent,
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const EditAudienceScreen(),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),

              SettingsGroup(
                label: 'Money',
                children: [
                  // Deliberately not a "payout account". A merchant's money
                  // only ever flows one way — in by top-up, out by sync — so
                  // offering somewhere to be paid would promise a refund
                  // route that does not exist.
                  SettingsRow(
                    icon: CupertinoIcons.creditcard,
                    title: 'Wallet and top-ups',
                    accent: _accent,
                    onTap: () => context
                        .read<NavigationBloc>()
                        .add(const BusinessTabChanged(3)),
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
                    onTap: () => _switchProfile(context),
                  ),
                ],
              ),
              const SizedBox(height: 24),

              SettingsGroup(
                label: 'Support',
                children: [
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
      onConfirm: () => _delete(context),
    );
  }

  /// Erasure, for real.
  ///
  /// This used to sign out locally and nothing else, which meant a merchant
  /// was told their account was gone while it was still there — still listed,
  /// still holding a balance, still reachable.
  Future<void> _delete(BuildContext context) async {
    final onboarding = context.read<OnboardingRepository>();
    final sessions = context.read<SessionRepository>();
    final auth = context.read<BusinessAuthBloc>();
    final app = context.read<AppBloc>();
    final navigator = Navigator.of(context);

    try {
      await onboarding.deleteAccount();
      await sessions.forget();

      auth.add(const BusinessAuthReset());
      app.add(const SignedOut());
      navigator.popUntil((route) => route.isFirst);
    } on ApiException catch (error) {
      if (!context.mounted) return;

      AppToast.show(
        context,
        // The server refuses while there is money at stake, and that refusal
        // is the correct outcome — a merchant needs to know what to do about
        // it rather than be told it worked.
        message: switch (error) {
          ConflictException(:final code, :final message) => switch (code) {
              'balance_remaining' =>
                'Spend or contact us about your remaining balance first — it '
                    'cannot be refunded once the account is gone.',
              _ => message,
            },
          _ => error.message,
        },
        type: ToastType.error,
      );
    }
  }

  /// Move to the customer side of this account.
  ///
  /// A round trip, not a local flag: the server issues a token scoped to one
  /// profile, which is what keeps a business session out of the customer
  /// routes.
  Future<void> _switchProfile(BuildContext context) async {
    final sessions = context.read<SessionRepository>();
    final app = context.read<AppBloc>();
    final navigator = Navigator.of(context);

    try {
      final session = await sessions.switchProfile();

      app.add(SessionRefreshed(session));
      navigator.popUntil((route) => route.isFirst);
    } on ApiException catch (error) {
      if (!context.mounted) return;

      AppToast.show(context, message: error.message, type: ToastType.error);
    }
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
