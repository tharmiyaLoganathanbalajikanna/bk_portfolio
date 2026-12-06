import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import '../core/theme/app_theme.dart';

class ScrollReveal extends StatefulWidget {
  const ScrollReveal({super.key, required this.child, this.enabled = true});
  final Widget child;
  final bool enabled;
  @override
  State<ScrollReveal> createState() => _ScrollRevealState();
}

class _ScrollRevealState extends State<ScrollReveal> {
  ScrollPosition? position;
  bool revealed = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final next = Scrollable.maybeOf(context)?.position;
    if (next == position) return;
    position?.removeListener(check);
    position = next;
    if (!revealed) {
      next?.addListener(check);
      WidgetsBinding.instance.addPostFrameCallback((_) => check());
    }
  }

  void check() {
    if (!mounted || revealed) return;
    final scroll = position;
    final object = context.findRenderObject();
    final viewport = RenderAbstractViewport.maybeOf(object);
    if (scroll == null ||
        !scroll.hasContentDimensions ||
        object == null ||
        !object.attached ||
        viewport == null) {
      return;
    }
    final offset = viewport.getOffsetToReveal(object, 0).offset;
    if (offset <= scroll.pixels + scroll.viewportDimension * .86) {
      scroll.removeListener(check);
      setState(() => revealed = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = PortfolioTheme.of(context);
    if (!widget.enabled ||
        !theme.animated ||
        MediaQuery.disableAnimationsOf(context) ||
        position == null) {
      return widget.child;
    }
    return AnimatedSlide(
      offset: revealed ? Offset.zero : const Offset(0, .025),
      duration: theme.duration(420),
      curve: Curves.easeOutCubic,
      child: AnimatedOpacity(
        opacity: revealed ? 1 : 0,
        duration: theme.duration(420),
        child: widget.child,
      ),
    );
  }

  @override
  void dispose() {
    position?.removeListener(check);
    super.dispose();
  }
}
