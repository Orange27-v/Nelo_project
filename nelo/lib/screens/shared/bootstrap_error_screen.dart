import 'package:nelo/screens/headers/headers.dart';

/// Shown when the app has a session it could not verify.
///
/// Deliberately not a sign-out. The token is almost certainly still valid —
/// the server was simply unreachable — and dropping someone back to the
/// onboarding carousel would make them verify their phone number again for a
/// tunnel or a dropped Wi-Fi connection. Every OTP costs money and the fault
/// is not theirs.
class BootstrapErrorScreen extends StatelessWidget {
  const BootstrapErrorScreen({
    super.key,
    required this.message,
    required this.onRetry,
    required this.onSignOut,
  });

  final String message;
  final VoidCallback onRetry;
  final VoidCallback onSignOut;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.cloud_off_rounded,
                size: 64,
                color: theme.colorScheme.onSurface.withValues(alpha: 0.3),
              ),
              const SizedBox(height: 24),
              Text(
                'We could not reach Nelo',
                textAlign: TextAlign.center,
                style: theme.textTheme.headlineSmall
                    ?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              Text(
                message,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                ),
              ),
              const SizedBox(height: 32),
              CustomButton.primary(text: 'Try again', onPressed: onRetry),
              const SizedBox(height: 12),

              // A way out for the case where retrying will never work — a
              // revoked account, a device someone wants off. Quiet, because
              // it is the wrong answer almost every time it is offered.
              TextButton(
                onPressed: onSignOut,
                child: Text(
                  'Sign out instead',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
