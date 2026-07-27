import 'package:nelo/screens/headers/headers.dart';

class DotIndicator extends StatelessWidget {
  const DotIndicator({super.key, required this.isActive});

  final bool isActive;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      height: 8,
      width: isActive ? 24 : 8,
      decoration: BoxDecoration(
        color: isActive ? kPrimaryColor : kPrimaryColor.withValues(alpha: 0.3),
        borderRadius: const BorderRadius.all(Radius.circular(8)),
      ),
    );
  }
}
