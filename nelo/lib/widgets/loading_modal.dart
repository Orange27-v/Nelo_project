import 'package:nelo/screens/headers/headers.dart';

class LoadingModal extends StatelessWidget {
  final String title;
  final String message;
  final Widget? content; // New parameter for custom content

  const LoadingModal({
    super.key,
    this.title = 'Please wait...',
    this.message = 'Loading...',
    this.content, // Initialize new parameter
  });

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
      ),
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: content ??
            Column(
              // Conditionally display content or default
              mainAxisSize: MainAxisSize.min,
              children: [
                Lottie.asset(
                  'assets/animations/green_loading_animation.json',
                  delegates: LottieDelegates(
                    values: [
                      ValueDelegate.color(
                        const ['**'],
                        value: Theme.of(context).colorScheme.primary, // Use theme primary
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  title,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                Text(
                  message,
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.6),
                      ),
                ),
              ],
            ),
      ),
    );
  }
}
