import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// Settings + notifications cluster for the dashboard headers.
///
/// Shared by the customer and business headers so both sides get the same
/// icon size, spacing and unread dot. The settings destination differs per
/// role, so the caller supplies it.
class SharedAppBarActions extends StatelessWidget {
  final VoidCallback onSettingsTap;
  final VoidCallback? onNotificationsTap;
  final bool hasUnread;

  /// The settings screen itself hides the settings icon; everywhere else
  /// shows both.
  final bool showSettings;

  const SharedAppBarActions({
    super.key,
    required this.onSettingsTap,
    this.onNotificationsTap,
    this.hasUnread = true,
    this.showSettings = true,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (showSettings) ...[
          IconButton(
            padding: const EdgeInsets.all(6),
            constraints: const BoxConstraints(),
            onPressed: onSettingsTap,
            tooltip: 'Settings',
            icon: SvgPicture.asset(
              'assets/images/icons/setting.svg',
              width: 16,
              height: 16,
              colorFilter:
                  ColorFilter.mode(colorScheme.onSurface, BlendMode.srcIn),
            ),
          ),
          const SizedBox(width: 4),
        ],
        Stack(
          clipBehavior: Clip.none,
          children: [
            IconButton(
              padding: const EdgeInsets.all(6),
              constraints: const BoxConstraints(),
              onPressed: onNotificationsTap ?? () {},
              tooltip: 'Notifications',
              icon: SvgPicture.asset(
                'assets/images/icons/notification.svg',
                width: 16,
                height: 16,
                colorFilter:
                    ColorFilter.mode(colorScheme.onSurface, BlendMode.srcIn),
              ),
            ),
            if (hasUnread)
              Positioned(
                right: 4,
                top: 4,
                child: Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: const Color(0xFFFF4B4B),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: theme.scaffoldBackgroundColor,
                      width: 1.5,
                    ),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(width: 12),
      ],
    );
  }
}
