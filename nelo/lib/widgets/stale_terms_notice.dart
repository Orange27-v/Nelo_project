import 'package:nelo/screens/headers/headers.dart';

/// The app is too old to collect consent.
///
/// The legal text is bundled with the app, and the server stamps its own
/// current version when acceptance is recorded. When those disagree, accepting
/// would write down that somebody agreed to a version of the terms this build
/// never showed them — which is exactly the record that would matter in a
/// dispute, and exactly the one that would be wrong.
///
/// So the funnel stops here rather than collecting a signature it cannot
/// stand behind. This is deliberately a dead end: there is no "continue
/// anyway", because the whole point is that continuing is what must not
/// happen.
class StaleTermsNotice extends StatelessWidget {
  const StaleTermsNotice({super.key, this.accent = kPrimaryColor});

  final Color accent;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.system_update_rounded,
              size: 48,
              color: accent.withValues(alpha: 0.7),
            ),
            const SizedBox(height: 20),
            Text(
              'Update Nelo to continue',
              textAlign: TextAlign.center,
              style: theme.textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            Text(
              'Our terms have changed since this version of the app was '
              'released. Update to read what is actually in force before you '
              'agree to it.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.65),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
