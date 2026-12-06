import 'dart:ui';
import 'package:flutter/material.dart';
import '../core/theme/app_theme.dart';

class GlassContainer extends StatefulWidget {
  final Widget child;
  final double? width;
  final double? height;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final double? borderRadius;
  final bool enableHover;

  const GlassContainer({
    super.key,
    required this.child,
    this.width,
    this.height,
    this.padding,
    this.margin,
    this.borderRadius,
    this.enableHover = true,
  });

  @override
  State<GlassContainer> createState() => _GlassContainerState();
}

class _GlassContainerState extends State<GlassContainer> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    final theme = PortfolioTheme.of(context);
    final radius = BorderRadius.circular(widget.borderRadius ?? theme.radius);
    final effects = theme.animated && !MediaQuery.disableAnimationsOf(context);
    return MouseRegion(
      onEnter: (_) =>
          widget.enableHover ? setState(() => _isHovered = true) : null,
      onExit: (_) =>
          widget.enableHover ? setState(() => _isHovered = false) : null,
      child: AnimatedContainer(
        duration: effects ? theme.duration() : Duration.zero,
        curve: Curves.easeOutCubic,
        transform: Matrix4.translationValues(
          0,
          effects && _isHovered ? -8 : 0,
          0,
        ),
        width: widget.width,
        height: widget.height,
        margin: widget.margin,
        decoration: BoxDecoration(
          borderRadius: radius,
          boxShadow: !theme.shadows
              ? []
              : _isHovered
              ? [
                  BoxShadow(
                    color: theme.primary.withValues(alpha: .3),
                    blurRadius: 30,
                    spreadRadius: 2,
                    offset: const Offset(0, 10),
                  ),
                ]
              : [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: .2),
                    blurRadius: 15,
                    offset: const Offset(0, 8),
                  ),
                ],
        ),
        child: ClipRRect(
          borderRadius: radius,
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 18.0, sigmaY: 18.0),
            child: Container(
              padding: widget.padding,
              decoration: BoxDecoration(
                color: theme.glass,
                borderRadius: radius,
                border: Border.all(color: theme.border, width: 1.0),
              ),
              child: widget.child,
            ),
          ),
        ),
      ),
    );
  }
}
