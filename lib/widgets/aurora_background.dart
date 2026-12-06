import 'package:flutter/material.dart';
import '../cms/content.dart';
import '../core/theme/app_theme.dart';

class AuroraBackground extends StatelessWidget {
  const AuroraBackground({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = PortfolioTheme.of(context);
    return ColoredBox(
      color: theme.background,
      child: CustomPaint(
        painter: _Atmosphere(
          theme.settings.text('pattern'),
          theme.heading,
          theme.gradient ? theme.color('glowStart') : null,
          theme.gradient ? theme.color('glowEnd') : null,
        ),
        child: child,
      ),
    );
  }
}

class _Atmosphere extends CustomPainter {
  const _Atmosphere(this.pattern, this.ink, this.first, this.second);
  final String pattern;
  final Color ink;
  final Color? first;
  final Color? second;

  @override
  void paint(Canvas canvas, Size size) {
    final bounds = Offset.zero & size;
    if (first != null && second != null) {
      canvas.drawRect(
        bounds,
        Paint()
          ..shader = RadialGradient(
            center: const Alignment(-.75, -.85),
            radius: .85,
            colors: [
              first!.withValues(alpha: .53),
              first!.withValues(alpha: 0),
            ],
          ).createShader(bounds),
      );
      canvas.drawRect(
        bounds,
        Paint()
          ..shader = RadialGradient(
            center: const Alignment(.99, .05),
            radius: .82,
            colors: [
              second!.withValues(alpha: .42),
              second!.withValues(alpha: 0),
            ],
          ).createShader(bounds),
      );
    }
    if (pattern == 'none' || pattern.isEmpty) return;
    final paint = Paint()..color = ink.withValues(alpha: .065);
    const step = 37.0;
    if (pattern == 'grid') {
      for (var x = step; x < size.width; x += step) {
        canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
      }
      for (var y = step; y < size.height; y += step) {
        canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
      }
    } else {
      for (var x = step; x < size.width; x += step) {
        for (var y = step; y < size.height; y += step) {
          canvas.drawCircle(Offset(x, y), 1.1, paint);
        }
      }
    }
  }

  @override
  bool shouldRepaint(_Atmosphere oldDelegate) =>
      pattern != oldDelegate.pattern ||
      ink != oldDelegate.ink ||
      first != oldDelegate.first ||
      second != oldDelegate.second;
}
