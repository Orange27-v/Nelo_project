import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:nelo/logic/blocs/app/app_bloc.dart';
import 'package:nelo/logic/blocs/app/app_event.dart';
import 'package:nelo/logic/blocs/auth/business/business_auth_bloc.dart';
import 'package:nelo/logic/blocs/auth/business/business_auth_event.dart';
import 'package:nelo/screens/headers/headers.dart';

/// BUSINESS entry point — sign in or register a business.
///
/// Speaks to reach and targeting. The customer equivalent lives in
/// screens/auth/user/user_auth_entry_screen.dart and speaks to earning.
/// Carries the teal business accent throughout so a merchant never mistakes
/// this for the customer flow.
class BusinessAuthEntryScreen extends StatelessWidget {
  const BusinessAuthEntryScreen({super.key});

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
            context.read<BusinessAuthBloc>().add(const BusinessAuthReset());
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
                      const ColorFilter.mode(kBusinessAccent, BlendMode.srcIn),
                ),
              ),
              const SizedBox(height: 24),
              Center(
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: kBusinessAccent.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    'Business account',
                    style: textTheme.labelMedium?.copyWith(
                      color: kBusinessAccent,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Text(
                'Reach customers who want to hear from you',
                style: textTheme.headlineSmall
                    ?.copyWith(fontWeight: FontWeight.bold),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              Text(
                'Pay only for verified customers who sync back. '
                'Filter by location and interest, and own the contacts you build.',
                textAlign: TextAlign.center,
                style: textTheme.bodyLarge?.copyWith(
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                ),
              ),
              const Spacer(),
              CustomButton(
                text: 'Register my business',
                color: kBusinessAccent,
                textColor: kWhiteColor,
                onPressed: () => context
                    .read<BusinessAuthBloc>()
                    .add(const BusinessRegistrationRequested()),
              ),
              const SizedBox(height: 12),
              CustomButton.faded(
                text: 'I already have a business account',
                onPressed: () => context
                    .read<BusinessAuthBloc>()
                    .add(const BusinessLoginRequested()),
              ),
              const SizedBox(height: 24),
              Text(
                'Looking to earn instead? Go back and choose Customer.',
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
