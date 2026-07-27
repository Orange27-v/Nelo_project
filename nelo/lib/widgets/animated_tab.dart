import 'package:nelo/screens/headers/headers.dart';

class AnimatedTab extends StatelessWidget {
  final String text;
  final bool isSelected;
  final VoidCallback onTap;
  final bool showBadge;
  final int badgeCount;

  const AnimatedTab({
    super.key,
    required this.text,
    required this.isSelected,
    required this.onTap,
    this.showBadge = false,
    this.badgeCount = 0,
  });

  @override
  Widget build(BuildContext context) {
    // Colors
    const selectedBgColor = Color(0xFFE0F7EA); // Light Green
    const unselectedBgColor = Colors.white; // Clean white for unselected

    const selectedTextColor = Color(0xFF00C853);
    final unselectedTextColor = Colors.grey.shade700;

    const selectedBorderColor = Color(0xFF00C853);
    final unselectedBorderColor = Colors.grey.shade300;

    return GestureDetector(
      onTap: onTap,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeInOut,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            margin: const EdgeInsets.only(right: 12),
            decoration: BoxDecoration(
              color: isSelected ? selectedBgColor : unselectedBgColor,
              borderRadius: BorderRadius.circular(8), // Pill shape
              border: Border.all(
                color:
                    isSelected ? selectedBorderColor : unselectedBorderColor,
                width: 0.5, // Slightly thicker border for visibility
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Animated Text Color
                AnimatedDefaultTextStyle(
                  duration: const Duration(milliseconds: 300),
                  style: TextStyle(
                    color:
                        isSelected ? selectedTextColor : unselectedTextColor,
                    fontWeight: FontWeight.w500,
                    fontSize: 9,
                  ),
                  child: Text(text),
                ),
              ],
            ),
          ),

          // Small counter badge at top-right corner (like calendar picker close)
          if (showBadge)
            Positioned(
              top: -4,
              right: 8,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
                decoration: BoxDecoration(
                  color: isSelected ? selectedTextColor : Colors.grey.shade600,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '$badgeCount',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 9,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
