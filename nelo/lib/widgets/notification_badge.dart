import 'package:nelo/screens/headers/headers.dart';

class NotificationBadge extends StatelessWidget {
  final int count;
  final Color color;
  final Color textColor;

  const NotificationBadge({
    super.key,
    required this.count,
    required this.color,
    required this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4), // Adjust padding as needed
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
      ),
      child: Text(
        count.toString(),
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: textColor,
          fontWeight: FontWeight.bold,
          fontSize: 10, // Slightly smaller for badge but readable
        ),
      ),
    );
  }
}
