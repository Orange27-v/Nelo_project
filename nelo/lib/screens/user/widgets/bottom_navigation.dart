import 'dart:io';
import 'package:nelo/screens/headers/headers.dart';

class BottomNavigation extends StatelessWidget {
  final int currentIndex;
  final Function(int) onItemTapped;
  final VoidCallback? onCenterButtonTapped;
  final VoidCallback? onSettingsTapped;

  const BottomNavigation({
    super.key,
    required this.currentIndex,
    required this.onItemTapped,
    this.onCenterButtonTapped,
    this.onSettingsTapped,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        boxShadow: [
          BoxShadow(
            color: theme.colorScheme.onSurface.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.symmetric(
            vertical: Platform.isIOS ? 12.0 : 20.0, // Platform-specific padding
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildNavItem(
                context: context,
                svgPath: currentIndex == 0
                    ? 'assets/images/icons/home_inline.svg'
                    : 'assets/images/icons/home_outline.svg',
                label: 'Home',
                index: 0,
                isActive: currentIndex == 0,
              ),
              _buildNavItem(
                context: context,
                svgPath: 'assets/images/icons/search.svg',
                label: 'Discover',
                index: 1,
                isActive: currentIndex == 1,
              ),
              _buildNavItem(
                context: context,
                svgPath: 'assets/images/icons/sync.svg',
                label: 'Syncs',
                index: 2,
                isActive: currentIndex == 2,
              ),
              _buildNavItem(
                context: context,
                svgPath: 'assets/images/icons/wallet.svg',
                label: 'Wallet',
                index: 3,
                isActive: currentIndex == 3,
              ),
              _buildNavItem(
                context: context,
                svgPath: 'assets/images/icons/profile.svg',
                label: 'Profile', // Changed from 'Settings' to 'Profile'
                index: 4,
                isActive: currentIndex == 4,
                onTapOverride: onSettingsTapped,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNavItem({
    required BuildContext context,
    required String svgPath, // Changed from IconData icon
    required String label,
    required int index,
    required bool isActive,
    VoidCallback? onTapOverride,
  }) {
    final theme = Theme.of(context);
    final activeColor = theme.colorScheme.primary;
    final inactiveColor = theme.colorScheme.onSurface.withValues(alpha: 0.4);

    return InkWell(
      onTap: onTapOverride ?? () => onItemTapped(index),
      borderRadius: BorderRadius.circular(8),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SvgPicture.asset(
            svgPath,
            colorFilter: ColorFilter.mode(
              isActive ? activeColor : inactiveColor,
              BlendMode.srcIn,
            ),
            width: 18,
            height: 18,
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: theme.textTheme.bodyMedium?.copyWith(
              fontSize: 10,
              color: isActive ? activeColor : inactiveColor,
              fontWeight: isActive ? FontWeight.w600 : FontWeight.normal,
            ),
          ),
        ],
      ),
    );
  }
}
