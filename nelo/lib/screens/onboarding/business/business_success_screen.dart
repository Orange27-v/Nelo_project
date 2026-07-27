import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:nelo/logic/blocs/auth/business/business_auth_bloc.dart';
import 'package:nelo/logic/blocs/auth/business/business_auth_event.dart';
import 'package:nelo/screens/headers/headers.dart';

/// BUSINESS success screen.
///
/// Goes straight to the merchant dashboard — the line was verified at the
/// OTP step, so there is no second verification.
class BusinessSuccessScreen extends StatelessWidget {
  const BusinessSuccessScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textTheme = theme.textTheme;

    return ConfettiAnimation(
      child: Scaffold(
        backgroundColor: theme.scaffoldBackgroundColor,
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Spacer(),
                Center(
                  child: SvgPicture.asset(
                    'assets/images/centered_phone.svg',
                    width: 150,
                  ),
                ),
                const SizedBox(height: 32),
                Text(
                  'Your business is live',
                  textAlign: TextAlign.center,
                  style: textTheme.headlineSmall
                      ?.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 16),
                Text(
                  'Top up your wallet, filter for the customers you want, and '
                  'start building a contact list you own.',
                  textAlign: TextAlign.center,
                  style: textTheme.bodyLarge?.copyWith(
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                  ),
                ),
                const Spacer(),
                CustomButton(
                  text: 'Go to dashboard',
                  color: kBusinessAccent,
                  textColor: kWhiteColor,
                  onPressed: () => context
                      .read<BusinessAuthBloc>()
                      .add(const BusinessWelcomeDismissed()),
                ),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
