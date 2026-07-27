import 'package:emoji_picker_flutter/emoji_picker_flutter.dart' as ep;
import 'package:nelo/screens/headers/headers.dart';

/// One emoji reaction and how many times it has been tapped.
class StatusReaction {
  final String emoji;

  /// Shown on long-press; null for emojis the viewer added themselves.
  final String? label;
  final int count;

  const StatusReaction({required this.emoji, this.label, this.count = 0});

  StatusReaction copyWith({int? count}) => StatusReaction(
        emoji: emoji,
        label: label,
        count: count ?? this.count,
      );
}

/// The six reactions every status starts with.
const List<StatusReaction> kDefaultStatusReactions = [
  StatusReaction(emoji: '👍', label: 'Good'),
  StatusReaction(emoji: '😍', label: 'Very good'),
  StatusReaction(emoji: '🔥', label: 'Best'),
  StatusReaction(emoji: '❤️', label: 'Love'),
  StatusReaction(emoji: '👏', label: 'Nice'),
  StatusReaction(emoji: '😢', label: 'Sad'),
];

/// Vertical reaction rail pinned to the bottom-right of a status.
///
/// Each chip shows its emoji with a running count underneath. The last chip
/// opens the picker so a viewer can react with any emoji, which then joins
/// the rail with its own counter.
class StatusReactionRail extends StatelessWidget {
  final List<StatusReaction> reactions;
  final ValueChanged<int> onReact;
  final VoidCallback onAddEmoji;

  const StatusReactionRail({
    super.key,
    required this.reactions,
    required this.onReact,
    required this.onAddEmoji,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        for (var i = 0; i < reactions.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _ReactionChip(
              reaction: reactions[i],
              onTap: () => onReact(i),
            ),
          ),
        _AddChip(onTap: onAddEmoji),
      ],
    );
  }
}

class _ReactionChip extends StatefulWidget {
  final StatusReaction reaction;
  final VoidCallback onTap;

  const _ReactionChip({required this.reaction, required this.onTap});

  @override
  State<_ReactionChip> createState() => _ReactionChipState();
}

class _ReactionChipState extends State<_ReactionChip>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pop = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 220),
    lowerBound: 0.0,
    upperBound: 0.28,
  );

  @override
  void dispose() {
    _pop.dispose();
    super.dispose();
  }

  void _handleTap() {
    // A small kick so a tap registers even when the count is off-screen.
    _pop.forward(from: 0).then((_) => _pop.reverse());
    widget.onTap();
  }

  @override
  Widget build(BuildContext context) {
    final counted = widget.reaction.count > 0;

    return Semantics(
      button: true,
      label: '${widget.reaction.label ?? 'Reaction'} '
          '${widget.reaction.emoji}, ${widget.reaction.count}',
      child: GestureDetector(
        onTap: _handleTap,
        behavior: HitTestBehavior.opaque,
        child: AnimatedBuilder(
          animation: _pop,
          builder: (context, child) =>
              Transform.scale(scale: 1 + _pop.value, child: child),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 42,
                height: 42,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.35),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: counted
                        ? kPrimaryColor
                        : Colors.white.withValues(alpha: 0.25),
                    width: counted ? 1.6 : 1,
                  ),
                ),
                child: Text(
                  widget.reaction.emoji,
                  style: const TextStyle(fontSize: 20),
                ),
              ),
              const SizedBox(height: 3),
              Text(
                '${widget.reaction.count}',
                style: TextStyle(
                  color: counted
                      ? Colors.white
                      : Colors.white.withValues(alpha: 0.65),
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  shadows: const [
                    Shadow(color: Colors.black54, blurRadius: 4),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AddChip extends StatelessWidget {
  final VoidCallback onTap;

  const _AddChip({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        width: 42,
        height: 42,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.35),
          shape: BoxShape.circle,
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.25),
          ),
        ),
        child: const Icon(Icons.add_reaction_outlined,
            color: Colors.white, size: 20),
      ),
    );
  }
}

/// Full emoji keyboard, so a viewer is not limited to the six defaults.
class StatusEmojiPickerSheet extends StatelessWidget {
  final ValueChanged<String> onPicked;

  const StatusEmojiPickerSheet({super.key, required this.onPicked});

  static Future<void> show({
    required BuildContext context,
    required ValueChanged<String> onPicked,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (_) => StatusEmojiPickerSheet(onPicked: onPicked),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return SizedBox(
      height: MediaQuery.of(context).size.height * 0.45,
      child: Column(
        children: [
          const SizedBox(height: 10),
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: theme.colorScheme.onSurface.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'React with an emoji',
            style: theme.textTheme.titleSmall
                ?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: ep.EmojiPicker(
              onEmojiSelected: (category, emoji) {
                Navigator.of(context).pop();
                onPicked(emoji.emoji);
              },
              // 1.6.4 takes a flat Config; the nested EmojiViewConfig form
              // only exists from 2.x.
              config: ep.Config(
                columns: 8,
                emojiSizeMax: 26,
                bgColor: theme.colorScheme.surface,
                indicatorColor: kPrimaryColor,
                iconColorSelected: kPrimaryColor,
                backspaceColor: kPrimaryColor,
                enableSkinTones: true,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
