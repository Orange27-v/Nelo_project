import 'package:nelo/screens/headers/headers.dart';

// ClipPath that creates the plate/bowl curve revealing content below
class PlateRevealClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    var path = Path();

    // Start from top left
    path.moveTo(0, 0);

    // Draw along the top edge
    path.lineTo(size.width, 0);

    // Draw down the right edge to where curve begins (70% down)
    path.lineTo(size.width, size.height * 0.7);

    // Create the perfect downward circular arc (like looking down at a plate rim)
    // This reveals the content below through the curve
    path.arcToPoint(
      Offset(0, size.height * 0.7),
      radius: Radius.circular(size.width * 0.7),
      clockwise: true,
    );

    // Draw up the left edge
    path.lineTo(0, 0);

    // Close the path
    path.close();

    return path;
  }

  @override
  bool shouldReclip(CustomClipper<Path> oldClipper) => false;
}
