import 'package:nelo/screens/headers/headers.dart';

/// Circular avatar that degrades to an initial.
///
/// Plain `CircleAvatar(backgroundImage: NetworkImage(...))` throws an
/// unhandled NetworkImageLoadException when the host is down — the seeded
/// placeholder host returns 500s regularly — and leaves an empty circle.
/// CircleAvatar also paints its `child` *over* the background image, so a
/// fallback cannot simply be passed alongside it.
///
/// This resolves the image first and only shows the initial when there is
/// genuinely nothing to draw.
class NeloAvatar extends StatelessWidget {
  /// Remote image. Null, empty or unreachable falls back to the initial.
  final String? imageUrl;

  /// Used for the fallback letter.
  final String name;

  /// Diameter.
  final double size;

  /// Tint for the fallback circle and letter.
  final Color accent;

  const NeloAvatar({
    super.key,
    required this.name,
    this.imageUrl,
    this.size = 48,
    this.accent = kPrimaryColor,
  });

  @override
  Widget build(BuildContext context) {
    final url = imageUrl;

    if (url == null || url.isEmpty) return _fallback(context);

    return ClipOval(
      child: CachedNetworkImage(
        imageUrl: url,
        width: size,
        height: size,
        fit: BoxFit.cover,
        placeholder: (_, __) => _fallback(context),
        errorWidget: (_, __, ___) => _fallback(context),
      ),
    );
  }

  Widget _fallback(BuildContext context) {
    final theme = Theme.of(context);
    final initial =
        name.trim().isEmpty ? '?' : name.trim().characters.first.toUpperCase();

    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.12),
        shape: BoxShape.circle,
      ),
      child: Text(
        initial,
        style: theme.textTheme.titleMedium?.copyWith(
          // Scale the letter with the circle.
          fontSize: size * 0.4,
          color: accent,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}
