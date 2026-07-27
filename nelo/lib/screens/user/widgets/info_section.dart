import 'package:nelo/screens/headers/headers.dart';

class InfoSection extends StatelessWidget {
  final bool
      dismissible; // This parameter will now control only the dismiss button visibility
  const InfoSection({super.key, this.dismissible = true}); // Default to true

  @override
  Widget build(BuildContext context) {
    // The InfoSection itself is always rendered
    return AdsSection(
      imagePaths: const [
        'assets/images/slider_2.jpg',
        'assets/images/slider_0.jpg',
        'assets/images/slider.jpg',
      ],
      showDismissButton:
          dismissible, // Pass the dismissible state to control the button
    );
  }
}
