import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:nelo/config/constants.dart';

/// Settings + notifications cluster for the dashboard headers.
///
/// Shared by the customer and business headers so both sides get the same
/// icon size, spacing and unread dot. The settings destination differs per
/// role, so the caller supplies it.
///
/// Callers must let this sit flush against the screen edge — an AppBar's
/// `actions` slot does that for free, and the two dashboard headers pad only
/// their leading side for the same reason. The cluster owns the distance from
/// the edge to the glyph ([kHeaderActionEdge]); a container that pads its
/// trailing side as well pushes the icons that much further in and the header
/// stops matching the screens either side of it.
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

  /// Side of the square tap target each icon sits in.
  ///
  /// Kept at the 48 Material requires for a touch target even though the
  /// glyph is 16. That difference is load-bearing for the layout below, so
  /// the two are named rather than left as literals.
  static const double _tapTarget = 48;
  static const double _glyph = 16;

  /// Distance from the edge of the tap target to the glyph's edge — the
  /// optical margin the button carries on its own.
  static const double _inset = (_tapTarget - _glyph) / 2;

  /// Makes up whatever the tap target's own margin leaves short of
  /// [kHeaderActionEdge], so the trailing glyph lands there once the cluster
  /// is flush with the screen edge.
  static const double _trailingGap = kHeaderActionEdge - _inset;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (showSettings)
          _iconButton(
            asset: 'assets/images/icons/setting.svg',
            tooltip: 'Settings',
            onPressed: onSettingsTap,
            color: colorScheme.onSurface,
          ),
        Stack(
          clipBehavior: Clip.none,
          children: [
            _iconButton(
              asset: 'assets/images/icons/notification.svg',
              tooltip: 'Notifications',
              onPressed: onNotificationsTap ?? () {},
              color: colorScheme.onSurface,
            ),
            if (hasUnread)
              // Anchored to the glyph, not to the tap target. Pinning it to
              // the button's own corner left the dot floating out towards the
              // screen edge with a visible gap to the bell.
              Positioned(
                right: _inset - 4,
                top: _inset - 4,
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
        const SizedBox(width: _trailingGap),
      ],
    );
  }

  Widget _iconButton({
    required String asset,
    required String tooltip,
    required VoidCallback onPressed,
    required Color color,
  }) {
    return SizedBox(
      width: _tapTarget,
      height: _tapTarget,
      child: IconButton(
        padding: EdgeInsets.zero,
        onPressed: onPressed,
        tooltip: tooltip,
        icon: SvgPicture.asset(
          asset,
          width: _glyph,
          height: _glyph,
          colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
        ),
      ),
    );
  }
}
