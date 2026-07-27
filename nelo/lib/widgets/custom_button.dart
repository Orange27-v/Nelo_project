import 'package:nelo/screens/headers/headers.dart';

enum ButtonVariant { primary, faded, outline }

class CustomButton extends StatelessWidget {
  const CustomButton({
    super.key,
    required this.text,
    this.onPressed,
    this.variant = ButtonVariant.primary,
    this.icon,
    this.width,
    this.color,
    this.textColor,
    this.borderColor,
  });

  const CustomButton.primary({
    super.key,
    required this.text,
    this.onPressed,
    this.icon,
    this.width,
  })  : variant = ButtonVariant.primary,
        color = null,
        textColor = null,
        borderColor = null;

  const CustomButton.faded({
    super.key,
    required this.text,
    this.onPressed,
    this.icon,
    this.width,
  })  : variant = ButtonVariant.faded,
        color = null,
        textColor = null,
        borderColor = null;

  const CustomButton.outline({
    super.key,
    required this.text,
    this.onPressed,
    this.icon,
    this.width,
  })  : variant = ButtonVariant.outline,
        color = null,
        textColor = null,
        borderColor = null;

  final String text;
  final VoidCallback? onPressed;
  final ButtonVariant variant;
  final Widget? icon;
  final double? width;
  final Color? color;
  final Color? textColor;
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    Color effectiveColor;
    Color effectiveTextColor;
    Color? effectiveBorderColor = borderColor;

    switch (variant) {
      case ButtonVariant.faded:
        effectiveColor = color ?? theme.colorScheme.primary.withValues(alpha: 0.1);
        effectiveTextColor = textColor ?? theme.colorScheme.primary;
      case ButtonVariant.outline:
        effectiveColor = color ?? Colors.transparent;
        effectiveTextColor = textColor ?? theme.colorScheme.onSurface;
        effectiveBorderColor ??= theme.colorScheme.outline;
      case ButtonVariant.primary:
        effectiveColor = color ?? theme.colorScheme.primary;
        effectiveTextColor = textColor ?? theme.colorScheme.onPrimary;
    }

    return SizedBox(
      width: width,
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: effectiveColor,
          foregroundColor: effectiveTextColor,
          elevation: 0,
          shadowColor: Colors.transparent,
          surfaceTintColor: Colors.transparent,
          // Height is driven by minimumSize, not by padding. Padding alone
          // made the height a by-product of font metrics — it rendered at
          // 59, above both Android's 48dp and iOS's 44pt norms.
          minimumSize: const Size.fromHeight(kButtonHeight),
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 24),
          // A stadium is always exactly half the height, so the pill holds
          // whatever the button's size ends up being.
          shape: StadiumBorder(
            side: effectiveBorderColor != null
                ? BorderSide(color: effectiveBorderColor)
                : BorderSide.none,
          ),
        ).copyWith(
          elevation: WidgetStateProperty.all(0),
          shadowColor: WidgetStateProperty.all(Colors.transparent),
          overlayColor: WidgetStateProperty.resolveWith<Color?>(
            (Set<WidgetState> states) {
              if (states.contains(WidgetState.pressed)) {
                return Colors.black.withValues(alpha: 0.1);
              }
              return null;
            },
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: width != null ? MainAxisSize.max : MainAxisSize.min,
          children: [
            if (icon != null) icon!,
            if (icon != null) const SizedBox(width: 10),
            Flexible(
              child: Text(
                text,
                overflow: TextOverflow.ellipsis,
                softWrap: false,
                style: theme.textTheme.labelLarge?.copyWith(
                  color: effectiveTextColor,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

