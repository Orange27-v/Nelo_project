import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:nelo/logic/blocs/app/app_bloc.dart';
import 'package:nelo/logic/blocs/app/app_event.dart';
import 'package:nelo/logic/blocs/auth/user/user_auth_bloc.dart';
import 'package:nelo/logic/blocs/auth/user/user_auth_event.dart';
import 'package:nelo/screens/headers/headers.dart';

/// CUSTOMER entry point — sign in or create an account.
///
/// Speaks to earning. The business equivalent lives in
/// screens/auth/business/business_auth_entry_screen.dart and speaks to reach.
class UserAuthEntryScreen extends StatelessWidget {
  const UserAuthEntryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textTheme = theme.textTheme;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: BackButton(
          onPressed: () {
            context.read<UserAuthBloc>().add(const UserAuthReset());
            context.read<AppBloc>().add(const RoleFlowExited());
          },
        ),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Spacer(),
              Center(
                child: SvgPicture.asset(
                  'assets/images/app_logo.svg',
                  width: 72,
                  height: 72,
                  colorFilter:
                      const ColorFilter.mode(kPrimaryColor, BlendMode.srcIn),
                ),
              ),
              const SizedBox(height: 24),
              Center(
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: kPrimaryColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    'Customer account',
                    style: textTheme.labelMedium?.copyWith(
                      color: kPrimaryColor,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Text(
                'Earn ₦25 for a connection that lasts',
                style: textTheme.headlineSmall
                    ?.copyWith(fontWeight: FontWeight.bold),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              Text(
                'Connect with businesses you actually care about, and keep '
                'the connection to keep the reward.',
                textAlign: TextAlign.center,
                style: textTheme.bodyLarge?.copyWith(
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                ),
              ),
              const Spacer(),
              CustomButton.primary(
                text: 'Create an account',
                onPressed: () =>
                    context.read<UserAuthBloc>().add(const UserSignupRequested()),
              ),
              const SizedBox(height: 12),
              CustomButton.faded(
                text: 'I already have an account',
                onPressed: () =>
                    context.read<UserAuthBloc>().add(const UserLoginRequested()),
              ),
              const SizedBox(height: 24),
              Text(
                'Running a business instead? Go back and choose Business.',
                textAlign: TextAlign.center,
                style: textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
                ),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}
