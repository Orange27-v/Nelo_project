import 'package:nelo/screens/headers/headers.dart';

class VerificationBadge extends StatelessWidget {
  final bool isVerified;
  final double size;
  final double? bottom;
  final double? right;

  const VerificationBadge({
    super.key,
    required this.isVerified,
    this.size = 16,
    this.bottom = 0,
    this.right = 0,
  });

  @override
  Widget build(BuildContext context) {
    if (!isVerified) {
      return const SizedBox.shrink();
    }

    return Positioned(
      bottom: bottom,
      right: right,
      child: Container(
        padding: const EdgeInsets.all(2),
        decoration: const BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
        ),
        child: Icon(
          Icons.verified,
          color: kPrimaryColor,
          size: size,
        ),
      ),
    );
  }
}
