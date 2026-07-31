import 'package:nelo/models/app_update.dart';
import 'package:nelo/screens/headers/headers.dart';

/// There is a newer build, and this one still works.
///
/// The opposite of [UpdateRequiredScreen] in every way that matters: it sits
/// inside the screen rather than replacing it, and it can be closed. Somebody
/// who is not blocked is being asked, not told, and an ask that cannot be
/// declined is an order wearing a friendlier face.
class UpdateAvailableCard extends StatelessWidget {
  const UpdateAvailableCard({
    super.key,
    required this.update,
    required this.onDismiss,
  });

  final AppUpdate update;
  final VoidCallback onDismiss;

  Future<void> _openStore() async {
    final url = Uri.tryParse(update.storeUrl ?? '');

    if (url == null) return;

    await launchUrl(url, mode: LaunchMode.externalApplication)
        .onError((_, __) => false);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final version = update.latestVersion;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: kScreenPadding),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: kPrimaryColor.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(kDefaultBorderRadius),
        border: Border.all(color: kPrimaryColor.withValues(alpha: 0.25)),
      ),
      child: Row(
        children: [
          const Icon(Icons.system_update_rounded,
              color: kPrimaryColor, size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              version == null
                  ? 'A new version of Nelo is ready.'
                  : 'Nelo $version is ready.',
              style: theme.textTheme.bodyMedium
                  ?.copyWith(fontWeight: FontWeight.w600),
            ),
          ),
          if (update.hasStoreLink)
            TextButton(
              onPressed: _openStore,
              child: const Text('Update'),
            ),
          IconButton(
            onPressed: onDismiss,
            iconSize: 18,
            visualDensity: VisualDensity.compact,
            tooltip: 'Not now',
            icon: Icon(
              Icons.close,
              color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
            ),
          ),
        ],
      ),
    );
  }
}
