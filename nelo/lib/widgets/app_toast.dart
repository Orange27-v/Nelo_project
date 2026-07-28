import 'dart:async';

import 'package:nelo/screens/headers/headers.dart';

/// What a toast is telling the user, which sets its icon and accent.
enum ToastType {
  success,
  error,
  warning,
  info;

  IconData get _icon => switch (this) {
        ToastType.success => Icons.check_circle_rounded,
        ToastType.error => Icons.error_rounded,
        ToastType.warning => Icons.warning_rounded,
        ToastType.info => Icons.info_rounded,
      };

  Color get _accent => switch (this) {
        ToastType.success => kPrimaryColor,
        ToastType.error => const Color(0xFFFF4B4B),
        ToastType.warning => const Color(0xFFFFA000),
        ToastType.info => kGrey400,
      };
}

/// A line of text that fades in over the screen and leaves on its own.
///
/// This is the app's only transient message. It rides the overlay rather than
/// the [ScaffoldMessenger] so it is not tied to a Scaffold and survives the
/// sheet or dialog that triggered it being popped — the common case here,
/// where an action closes its own sheet and then reports what happened.
class AppToast {
  const AppToast._();

  /// Long enough to read a sentence, short enough not to sit in the way.
  static const Duration _defaultDuration = Duration(seconds: 3);

  /// Only one toast at a time: a second message replaces the first rather
  /// than stacking up over the content.
  static OverlayEntry? _current;

  static void show(
    BuildContext context, {
    required String message,
    ToastType type = ToastType.success,
    Duration duration = _defaultDuration,
  }) {
    showIn(
      Overlay.of(context, rootOverlay: true),
      message: message,
      type: type,
      duration: duration,
    );
  }

  /// For callers that pop the route they were given before the toast goes up.
  ///
  /// Their context is unmounted by then, so they have to reach the overlay
  /// while it is still valid — the same reason a ScaffoldMessenger is
  /// captured before an await.
  static void showIn(
    OverlayState overlay, {
    required String message,
    ToastType type = ToastType.success,
    Duration duration = _defaultDuration,
  }) {
    _dismissCurrent();

    late final OverlayEntry entry;
    entry = OverlayEntry(
      builder: (_) => _ToastView(
        message: message,
        type: type,
        duration: duration,
        onDismissed: () {
          if (identical(_current, entry)) _current = null;
          if (entry.mounted) entry.remove();
        },
      ),
    );

    _current = entry;
    overlay.insert(entry);
  }

  static void _dismissCurrent() {
    final entry = _current;
    _current = null;
    if (entry != null && entry.mounted) entry.remove();
  }
}

class _ToastView extends StatefulWidget {
  final String message;
  final ToastType type;
  final Duration duration;
  final VoidCallback onDismissed;

  const _ToastView({
    required this.message,
    required this.type,
    required this.duration,
    required this.onDismissed,
  });

  @override
  State<_ToastView> createState() => _ToastViewState();
}

class _ToastViewState extends State<_ToastView>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 220),
  );

  late final Animation<double> _fade = CurvedAnimation(
    parent: _controller,
    curve: Curves.easeOut,
    reverseCurve: Curves.easeIn,
  );

  /// Sits the toast above the bottom navigation, which is ~76 tall at its
  /// roomiest, so a message never covers the tab the user just left.
  static const double _liftAboveNav = 90;

  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _controller.forward();
    _timer = Timer(widget.duration, _leave);
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  Future<void> _leave() async {
    _timer?.cancel();
    if (!mounted) return;
    await _controller.reverse();
    if (mounted) widget.onDismissed();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final mediaQuery = MediaQuery.of(context);

    return Positioned(
      left: kScreenPadding,
      right: kScreenPadding,
      // Above the keyboard as well, so the message never lands under
      // whatever the user was just tapping.
      bottom: mediaQuery.padding.bottom +
          mediaQuery.viewInsets.bottom +
          _liftAboveNav,
      child: FadeTransition(
        opacity: _fade,
        child: SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, 0.35),
            end: Offset.zero,
          ).animate(_fade),
          child: Semantics(
            liveRegion: true,
            child: Center(
              child: GestureDetector(
                onTap: _leave,
                child: Material(
                  color: Colors.transparent,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: colorScheme.inverseSurface,
                      borderRadius: BorderRadius.circular(kDefaultBorderRadius),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.15),
                          blurRadius: 16,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          widget.type._icon,
                          size: 18,
                          color: widget.type._accent,
                        ),
                        const SizedBox(width: 10),
                        Flexible(
                          child: Text(
                            widget.message,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: colorScheme.onInverseSurface,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
