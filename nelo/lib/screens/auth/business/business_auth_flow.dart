import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:nelo/logic/blocs/app/app_bloc.dart';
import 'package:nelo/logic/blocs/app/app_event.dart';
import 'package:nelo/logic/blocs/app/app_state.dart';
import 'package:nelo/logic/blocs/auth/business/business_auth_bloc.dart';
import 'package:nelo/logic/blocs/auth/business/business_auth_event.dart';
import 'package:nelo/logic/blocs/auth/business/business_auth_state.dart';
import 'package:nelo/screens/auth/business/business_auth_entry_screen.dart';
import 'package:nelo/screens/auth/business/business_otp_screen.dart';
import 'package:nelo/screens/auth/business/business_phone_screen.dart';
import 'package:nelo/screens/headers/headers.dart';
import 'package:nelo/screens/onboarding/business/business_audience_screen.dart';
import 'package:nelo/screens/onboarding/business/business_profile_setup_screen.dart';
import 'package:nelo/screens/onboarding/business/business_success_screen.dart';
import 'package:nelo/screens/onboarding/business/business_terms_screen.dart';
import 'package:nelo/screens/onboarding/shared/lga_select_screen.dart';
import 'package:nelo/screens/onboarding/shared/state_select_screen.dart';
import 'package:nelo/screens/onboarding/shared/permission_step_screen.dart';

/// Owns the entire BUSINESS auth journey.
///
/// Mirrors UserAuthFlow structurally but shares no screens with it beyond
/// the location and permission steps — the merchant journey asks different
/// questions in a different order, in the teal business accent.
class BusinessAuthFlow extends StatelessWidget {
  const BusinessAuthFlow({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<BusinessAuthBloc, BusinessAuthState>(
      // Two things are worth reacting to: getting in, and being told why you
      // did not. The second used to be dropped silently, which made a
      // rejected signup look like a dead button.
      listenWhen: (previous, current) =>
          (previous.stage != current.stage &&
              current.stage == BusinessAuthStage.authenticated) ||
          (current.hasError && previous.errorMessage != current.errorMessage),
      listener: (context, state) {
        if (state.stage == BusinessAuthStage.authenticated) {
          context.read<AppBloc>().add(
                const AuthenticationSucceeded(AppRole.business),
              );

          return;
        }

        final message = state.errorMessage;

        if (message != null) {
          AppToast.show(context, message: message, type: ToastType.error);
        }
      },
      builder: (context, state) {
        final bloc = context.read<BusinessAuthBloc>();

        switch (state.stage) {
          case BusinessAuthStage.entry:
            return const BusinessAuthEntryScreen();

          case BusinessAuthStage.loginPhone:
            return const BusinessPhoneScreen(isLogin: true);

          case BusinessAuthStage.signupPhone:
            return const BusinessPhoneScreen(isLogin: false);

          case BusinessAuthStage.loginOtp:
            return BusinessOtpScreen(isLogin: true, phone: state.phone);

          case BusinessAuthStage.signupOtp:
            return BusinessOtpScreen(isLogin: false, phone: state.phone);

          case BusinessAuthStage.businessProfile:
            return const BusinessProfileSetupScreen();

          case BusinessAuthStage.tradingState:
            return StateSelectScreen(
              step: 4,
              totalSteps: BusinessAuthState.totalRegistrationSteps,
              accent: kBusinessAccent,
              title: 'Which state do you trade in?',
              subtitle:
                  'Customers nearby see your business first, and you can '
                  'target this area when you sync.',
              initialSelectedId:
                  state.stateId.isEmpty ? null : state.stateId,
              onBack: () => bloc.add(const BusinessStepBack()),
              onSubmit: (stateId, stateName) => bloc.add(
                BusinessStateSubmitted(stateId: stateId, stateName: stateName),
              ),
            );

          case BusinessAuthStage.tradingLga:
            return LgaSelectScreen(
              step: 5,
              totalSteps: BusinessAuthState.totalRegistrationSteps,
              accent: kBusinessAccent,
              stateId: state.stateId,
              stateName: state.stateName,
              subtitle:
                  'Which part of ${state.stateName} does your business '
                  'operate from?',
              initialSelectedId: state.lgaId.isEmpty ? null : state.lgaId,
              onBack: () => bloc.add(const BusinessStepBack()),
              onSubmit: (lgaId, lga) =>
                  bloc.add(BusinessLgaSubmitted(lgaId: lgaId, lga: lga)),
            );

          case BusinessAuthStage.targetAudience:
            return const BusinessAudienceScreen();

          case BusinessAuthStage.terms:
            return const BusinessTermsScreen();

          case BusinessAuthStage.contactPermission:
            return PermissionStepScreen(
              step: 8,
              totalSteps: BusinessAuthState.totalRegistrationSteps,
              accent: kBusinessAccent,
              permission: Permission.contacts,
              icon: Icons.contacts_outlined,
              title: 'Allow saving contacts',
              body:
                  'When a customer syncs with you, we save their number to '
                  'your phone so the contact list is genuinely yours.',
              allowLabel: 'Allow access',
              onBack: () => bloc.add(const BusinessStepBack()),
              onAnswered: (granted) =>
                  bloc.add(BusinessContactPermissionAnswered(granted)),
            );

          case BusinessAuthStage.notificationPermission:
            return PermissionStepScreen(
              step: 9,
              totalSteps: BusinessAuthState.totalRegistrationSteps,
              accent: kBusinessAccent,
              permission: Permission.notification,
              icon: Icons.notifications_active_outlined,
              title: 'Know when customers sync',
              body:
                  'Get alerted on new sync requests, completed syncs, and low '
                  'wallet balance.',
              allowLabel: 'Enable notifications',
              onBack: () => bloc.add(const BusinessStepBack()),
              onAnswered: (granted) =>
                  bloc.add(BusinessNotificationPermissionAnswered(granted)),
            );

          case BusinessAuthStage.welcome:
            return const BusinessSuccessScreen();

          case BusinessAuthStage.authenticated:
            // The listener above hands control back to the root router.
            return const SizedBox.shrink();
        }
      },
    );
  }
}
