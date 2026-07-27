import 'package:nelo/screens/headers/headers.dart';
import 'package:nelo/models/onboarding_content.dart';

class OnboardingContentWidget extends StatelessWidget {
  const OnboardingContentWidget(
      {super.key, required this.content, this.pageIndex = 0});

  final OnboardingContent content;
  final int pageIndex;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Image area with clipper
        Expanded(
          flex: 7,
          child: ClipPath(
            clipper: PlateRevealClipper(),
            child: Stack(
              fit: StackFit.expand,
              children: [
                // Overlay (background)
                Container(
                  color: kPrimaryColor,
                ),
                // Image in front of the overlay
                Padding(
                  padding: const EdgeInsets.only(top: 40), // adjust as needed
                  child: Image.asset(
                    content.image,
                    fit: BoxFit.contain,
                    errorBuilder: (context, error, stackTrace) => Container(
                      decoration: BoxDecoration(
                        color: Colors.grey[200],
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Center(
                        child: Icon(Icons.image, size: 80, color: Colors.grey),
                      ),
                    ),
                  ),
                )
              ],
            ),
          ),
        ),

        // Bottom content area
        Expanded(
          flex: 3,
          child: Container(
            color: kWhiteColor,
            padding:
                const EdgeInsets.symmetric(horizontal: 24.0, vertical: 20.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  content.title,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        color: Colors.black,
                        height: 1.2,
                      ),
                ),
                const SizedBox(height: 16),
                Text(
                  content.description,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        color: Colors.grey[600],
                        height: 1.5,
                      ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
