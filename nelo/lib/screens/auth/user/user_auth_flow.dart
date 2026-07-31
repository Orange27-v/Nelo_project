import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:nelo/logic/blocs/app/app_bloc.dart';
import 'package:nelo/logic/blocs/app/app_event.dart';
import 'package:nelo/logic/blocs/app/app_state.dart';
import 'package:nelo/logic/blocs/auth/user/user_auth_bloc.dart';
import 'package:nelo/logic/blocs/auth/user/user_auth_event.dart';
import 'package:nelo/logic/blocs/auth/user/user_auth_state.dart';
import 'package:nelo/screens/auth/user/user_auth_entry_screen.dart';
import 'package:nelo/screens/auth/user/user_otp_screen.dart';
import 'package:nelo/screens/auth/user/user_phone_screen.dart';
import 'package:nelo/screens/headers/headers.dart';
import 'package:nelo/screens/onboarding/shared/lga_select_screen.dart';
import 'package:nelo/screens/onboarding/shared/state_select_screen.dart';
import 'package:nelo/screens/onboarding/shared/permission_step_screen.dart';
import 'package:nelo/screens/onboarding/user/user_interests_screen.dart';
import 'package:nelo/screens/onboarding/user/user_profile_screen.dart';
import 'package:nelo/screens/onboarding/user/user_terms_screen.dart';
import 'package:nelo/screens/onboarding/user/user_welcome_screen.dart';

/// Owns the entire CUSTOMER auth journey.
///
/// The root router hands control here and does not care what happens inside;
/// this widget hands control back exactly once, when the customer is
/// authenticated. Every screen below is customer-only.
class UserAuthFlow extends StatefulWidget {
  const UserAuthFlow({super.key});

  @override
  State<UserAuthFlow> createState() => _UserAuthFlowState();
}

class _UserAuthFlowState extends State<UserAuthFlow> {
  @override
  void initState() {
    super.initState();

    // The router only sends someone here with a session when their funnel is
    // unfinished. Hand the bloc the step the SERVER says is missing, so the
    // flow opens on it rather than at the entry screen — otherwise a customer
    // who got as far as choosing interests would be asked for their phone
    // number again, and be refused for already having an account.
    final session = context.read<AppBloc>().state.session;

    if (session != null && !session.isOnboarded) {
      context.read<UserAuthBloc>().add(UserFunnelResumed(session));
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<UserAuthBloc, UserAuthState>(
      // Two things are worth reacting to: getting in, and being told why you
      // did not. The second used to be dropped silently, which made a
      // rejected signup look like a dead button.
      listenWhen: (previous, current) =>
          (previous.stage != current.stage &&
              current.stage == UserAuthStage.authenticated) ||
          (current.hasError && previous.errorMessage != current.errorMessage),
      listener: (context, state) {
        if (state.stage == UserAuthStage.authenticated) {
          context.read<AppBloc>().add(
                const AuthenticationSucceeded(AppRole.customer),
              );

          return;
        }

        final message = state.errorMessage;

        if (message != null) {
          AppToast.show(context, message: message, type: ToastType.error);
        }
      },
      builder: (context, state) {
        final bloc = context.read<UserAuthBloc>();

        switch (state.stage) {
          case UserAuthStage.entry:
            return const UserAuthEntryScreen();

          case UserAuthStage.loginPhone:
            return const UserPhoneScreen(isLogin: true);

          case UserAuthStage.signupPhone:
            return const UserPhoneScreen(isLogin: false);

          case UserAuthStage.loginOtp:
            return UserOtpScreen(isLogin: true, phone: state.phone);

          case UserAuthStage.signupOtp:
            return UserOtpScreen(isLogin: false, phone: state.phone);

          case UserAuthStage.stateSelection:
            return StateSelectScreen(
              step: 3,
              totalSteps: UserAuthState.totalSignupSteps,
              accent: kPrimaryColor,
              title: 'Select your state',
              subtitle:
                  'We use this to show you businesses near you first.',
              initialSelectedId:
                  state.stateId.isEmpty ? null : state.stateId,
              onBack: () => bloc.add(const UserOtpDismissed()),
              onSubmit: (stateId, stateName) => bloc.add(
                UserStateSubmitted(stateId: stateId, stateName: stateName),
              ),
            );

          case UserAuthStage.lgaSelection:
            return LgaSelectScreen(
              step: 4,
              totalSteps: UserAuthState.totalSignupSteps,
              accent: kPrimaryColor,
              stateId: state.stateId,
              stateName: state.stateName,
              subtitle: 'Which part of ${state.stateName} are you in?',
              initialSelectedId: state.lgaId.isEmpty ? null : state.lgaId,
              onBack: () => bloc.add(const UserStepBack()),
              onSubmit: (lgaId, lga) =>
                  bloc.add(UserLgaSubmitted(lgaId: lgaId, lga: lga)),
            );

          case UserAuthStage.interests:
            return const UserInterestsScreen();

          case UserAuthStage.profile:
            return const UserProfileScreen();

          case UserAuthStage.terms:
            return const UserTermsScreen();

          case UserAuthStage.contactPermission:
            return PermissionStepScreen(
              step: 8,
              totalSteps: UserAuthState.totalSignupSteps,
              accent: kPrimaryColor,
              permission: Permission.contacts,
              icon: Icons.contacts_outlined,
              title: 'Allow saving contacts',
              body:
                  'A sync only pays out when the business contact is saved to '
                  'your phone. We need this permission to complete it for you.',
              allowLabel: 'Allow access',
              onBack: () => bloc.add(const UserStepBack()),
              onAnswered: (granted) =>
                  bloc.add(UserContactPermissionAnswered(granted)),
            );

          case UserAuthStage.notificationPermission:
            return PermissionStepScreen(
              step: 9,
              totalSteps: UserAuthState.totalSignupSteps,
              accent: kPrimaryColor,
              permission: Permission.notification,
              icon: Icons.notifications_active_outlined,
              title: 'Stay in the loop',
              body:
                  'Get told the moment a sync is confirmed and your ₦25 lands.',
              allowLabel: 'Enable notifications',
              onBack: () => bloc.add(const UserStepBack()),
              onAnswered: (granted) =>
                  bloc.add(UserNotificationPermissionAnswered(granted)),
            );

          case UserAuthStage.welcome:
            return const UserWelcomeScreen();

          case UserAuthStage.authenticated:
            // The listener above hands control back to the root router.
            return const SizedBox.shrink();
        }
      },
    );
  }
}
