import 'package:flutter/material.dart';
import '../core/theme/app_theme.dart';

class AnimatedHoverButton extends StatelessWidget {
  const AnimatedHoverButton({
    super.key,
    required this.text,
    required this.onPressed,
    this.isPrimary = true,
    this.icon,
  });
  final String text;
  final VoidCallback onPressed;
  final bool isPrimary;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final theme = PortfolioTheme.of(context);
    final button = theme.settings['button'];
    final filled = isPrimary && button != 'outline';
    final contrast =
        ThemeData.estimateBrightnessForColor(theme.primary) == Brightness.dark
        ? Colors.white
        : Colors.black;
    final gradient = filled && button == 'gradient';
    final foreground = gradient
        ? Colors.black
        : filled
        ? contrast
        : theme.heading;
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(theme.radius),
    );
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(theme.radius),
        gradient: gradient
            ? LinearGradient(
                colors: [
                  Color.alphaBlend(
                    Colors.white.withValues(alpha: .28),
                    theme.primary,
                  ),
                  Color.alphaBlend(
                    Colors.white.withValues(alpha: .28),
                    theme.secondary,
                  ),
                ],
              )
            : null,
      ),
      child: OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          shape: shape,
          foregroundColor: foreground,
          backgroundColor: filled && !gradient
              ? theme.primary
              : Colors.transparent,
          side: BorderSide(color: filled ? Colors.transparent : theme.border),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          animationDuration: MediaQuery.disableAnimationsOf(context)
              ? Duration.zero
              : theme.duration(),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 20),
              const SizedBox(width: 8),
            ],
            Flexible(child: Text(text)),
          ],
        ),
      ),
    );
  }
}
