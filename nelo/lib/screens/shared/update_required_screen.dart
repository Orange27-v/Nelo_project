import 'package:nelo/models/app_update.dart';
import 'package:nelo/screens/headers/headers.dart';

/// This build is too old to run.
///
/// A dead end on purpose, and the same shape as [StaleTermsNotice], which is
/// the app's other screen that exists to stop rather than to help. There is no
/// close button, no "continue anyway" and no way back: the whole point is that
/// continuing is what must not happen.
///
/// It replaces the entire app rather than sitting over it, so a sheet or a
/// profile page that happened to be open when the block arrived is covered
/// too.
class UpdateRequiredScreen extends StatelessWidget {
  const UpdateRequiredScreen({super.key, required this.update});

  final AppUpdate update;

  Future<void> _openStore() async {
    final url = Uri.tryParse(update.storeUrl ?? '');

    if (url == null) return;

    await launchUrl(url, mode: LaunchMode.externalApplication)
        .onError((_, __) => false);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return PopScope(
      // The Android back gesture is the obvious way out of a full-screen
      // route, so it is closed explicitly.
      canPop: false,
      child: Scaffold(
        backgroundColor: theme.scaffoldBackgroundColor,
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 32),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.system_update_rounded,
                    size: 48,
                    color: kPrimaryColor.withValues(alpha: 0.7),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    update.title ?? 'Update Nelo to keep going',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    update.message ??
                        'This version of the app is no longer supported. '
                            'Update to the latest one to carry on where you '
                            'left off — nothing has been lost.',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurface.withValues(alpha: 0.65),
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Only when there is somewhere honest to send them. On iOS
                  // there is no store listing yet, and a button that goes
                  // nowhere is worse than no button — as is one pointing at an
                  // address that is not a store, which is why the link is
                  // checked here as well as on the server.
                  if (update.hasStoreLink)
                    CustomButton.primary(
                      text: 'Open the store',
                      onPressed: _openStore,
                    )
                  else
                    Text(
                      'Get the latest version from wherever you installed '
                      'Nelo.',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color:
                            theme.colorScheme.onSurface.withValues(alpha: 0.5),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
