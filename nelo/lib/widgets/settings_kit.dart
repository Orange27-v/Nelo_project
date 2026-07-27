import 'package:nelo/screens/headers/headers.dart';

/// Shared building blocks for the profile and settings screens.
///
/// Both roles use these so the two sides of the app read as one product;
/// each passes its own [accent] (green for customers, teal for business) and
/// its own content. Grouped white cards on the grey page, tinted icon tiles,
/// hairline dividers inset to the text — clean and quiet.

/// Identity block at the top of a profile screen.
class ProfileHeaderCard extends StatelessWidget {
  final String name;
  final String subtitle;
  final Color accent;

  /// Remote avatar. Missing or unreachable falls back to the initial.
  final String? avatarUrl;

  /// Shown as a small tick on the avatar.
  final bool isVerified;

  /// Optional pill action, e.g. "Edit profile".
  final String? actionLabel;
  final VoidCallback? onAction;

  const ProfileHeaderCard({
    super.key,
    required this.name,
    required this.subtitle,
    required this.accent,
    this.avatarUrl,
    this.isVerified = false,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textTheme = theme.textTheme;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 20),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(kDefaultBorderRadius),
      ),
      child: Column(
        children: [
          Stack(
            children: [
              Container(
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: accent.withValues(alpha: 0.25),
                      width: 2),
                ),
                child: NeloAvatar(
                  name: name,
                  imageUrl: avatarUrl,
                  size: 76,
                  accent: accent,
                ),
              ),
              if (isVerified)
                Positioned(
                  right: 2,
                  bottom: 2,
                  child: Container(
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                      color: accent,
                      shape: BoxShape.circle,
                      border: Border.all(
                          color: theme.colorScheme.surface, width: 2),
                    ),
                    child: const Icon(Icons.check,
                        size: 10, color: Colors.white),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            name,
            textAlign: TextAlign.center,
            style: textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
            ),
          ),
          if (actionLabel != null) ...[
            const SizedBox(height: 18),
            OutlinedButton(
              onPressed: onAction,
              style: OutlinedButton.styleFrom(
                foregroundColor: accent,
                side: BorderSide(color: accent.withValues(alpha: 0.4)),
                padding:
                    const EdgeInsets.symmetric(horizontal: 22, vertical: 10),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: Text(
                actionLabel!,
                style: textTheme.labelMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: accent,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// A labelled group of rows in a single rounded card.
class SettingsGroup extends StatelessWidget {
  final String? label;
  final List<Widget> children;

  const SettingsGroup({super.key, this.label, required this.children});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (label != null) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 0, 4, 10),
            child: Text(
              label!.toUpperCase(),
              style: theme.textTheme.labelSmall?.copyWith(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.8,
                color: theme.colorScheme.onSurface.withValues(alpha: 0.4),
              ),
            ),
          ),
        ],
        Container(
          decoration: BoxDecoration(
            color: theme.colorScheme.surface,
            borderRadius: BorderRadius.circular(kDefaultBorderRadius),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              for (var i = 0; i < children.length; i++) ...[
                children[i],
                if (i != children.length - 1)
                  Padding(
                    // Inset to line up with the title, not the icon.
                    padding: const EdgeInsets.only(left: 64),
                    child: Divider(
                      height: 1,
                      thickness: 1,
                      color: theme.dividerColor.withValues(alpha: 0.4),
                    ),
                  ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

/// Widest a row's trailing value may get before it truncates.
const double _maxValueWidth = 150;

/// One tappable row: tinted icon tile, title, optional value, chevron.
class SettingsRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? value;
  final Color accent;
  final VoidCallback? onTap;

  /// Renders the row in red for destructive actions and drops the chevron.
  final bool isDestructive;

  const SettingsRow({
    super.key,
    required this.icon,
    required this.title,
    required this.accent,
    this.value,
    this.onTap,
    this.isDestructive = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tone = isDestructive ? Colors.red : accent;

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            _IconTile(icon: icon, tone: tone),
            const SizedBox(width: 14),

            // The title absorbs all slack, so the value and chevron are
            // pushed to the right edge and line up down the whole list.
            // Previously the value was Flexible with the same flex as the
            // title, which split the row 50/50: titles wrapped and the
            // chevron floated in wherever the value happened to end.
            Expanded(
              child: Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodyLarge?.copyWith(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: isDestructive ? Colors.red : null,
                ),
              ),
            ),
            if (value != null && value!.isNotEmpty) ...[
              const SizedBox(width: 12),
              // Sized to its content up to a cap, so a long value truncates
              // rather than squeezing the title.
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: _maxValueWidth),
                child: Text(
                  value!,
                  textAlign: TextAlign.end,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.45),
                  ),
                ),
              ),
            ],
            if (!isDestructive) ...[
              const SizedBox(width: 6),
              Icon(Icons.chevron_right,
                  size: 20,
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.3)),
            ],
          ],
        ),
      ),
    );
  }
}

/// Same anatomy as [SettingsRow], with a switch instead of the chevron.
class SettingsSwitchRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? description;
  final Color accent;
  final bool value;
  final ValueChanged<bool> onChanged;

  const SettingsSwitchRow({
    super.key,
    required this.icon,
    required this.title,
    required this.accent,
    required this.value,
    required this.onChanged,
    this.description,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        children: [
          _IconTile(icon: icon, tone: accent),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: theme.textTheme.bodyLarge?.copyWith(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (description != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    description!,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurface
                          .withValues(alpha: 0.45),
                    ),
                  ),
                ],
              ],
            ),
          ),
          Switch(
            value: value,
            onChanged: onChanged,
            activeThumbColor: accent,
          ),
        ],
      ),
    );
  }
}

class _IconTile extends StatelessWidget {
  final IconData icon;
  final Color tone;

  const _IconTile({required this.icon, required this.tone});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 36,
      height: 36,
      decoration: BoxDecoration(
        color: tone.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(kDefaultBorderRadius),
      ),
      child: Icon(icon, size: 19, color: tone),
    );
  }
}
