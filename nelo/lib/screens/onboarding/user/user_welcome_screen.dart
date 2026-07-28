import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:nelo/logic/blocs/auth/user/user_auth_bloc.dart';
import 'package:nelo/logic/blocs/auth/user/user_auth_event.dart';
import 'package:nelo/screens/headers/headers.dart';

/// CUSTOMER success screen.
///
/// The number was already verified at the OTP step, so this goes straight
/// to the dashboard — no second OTP, no bounce back to login.
class UserWelcomeScreen extends StatelessWidget {
  const UserWelcomeScreen({super.key});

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
                  'You\'re all set!',
                  textAlign: TextAlign.center,
                  style: textTheme.headlineSmall
                      ?.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 16),
                Text(
                  'Find a business you like and sync with them. Keep the '
                  'connection, and your first ₦25 is yours.',
                  textAlign: TextAlign.center,
                  style: textTheme.bodyLarge?.copyWith(
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                  ),
                ),
                const Spacer(),
                CustomButton.primary(
                  text: 'Start syncing',
                  onPressed: () => context
                      .read<UserAuthBloc>()
                      .add(const UserWelcomeDismissed()),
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
