import 'package:flutter/material.dart';
import '../core/theme/app_theme.dart';

class SectionPresentation extends InheritedWidget {
  const SectionPresentation({
    super.key,
    required this.layout,
    required super.child,
  });
  final String layout;

  static String of(BuildContext context) =>
      context
          .dependOnInheritedWidgetOfExactType<SectionPresentation>()
          ?.layout ??
      'default';

  static double width(BuildContext context, double standard) =>
      of(context) == 'wide' ? 1440 : standard;

  @override
  bool updateShouldNotify(SectionPresentation oldWidget) =>
      layout != oldWidget.layout;
}

class SectionHeading extends StatelessWidget {
  final String title;
  final String description;
  final bool centered;

  const SectionHeading({
    super.key,
    required this.title,
    this.description = '',
    this.centered = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = PortfolioTheme.of(context);
    final alignCenter =
        centered || SectionPresentation.of(context) == 'centered';
    return Column(
      crossAxisAlignment: alignCenter
          ? CrossAxisAlignment.center
          : CrossAxisAlignment.start,
      children: [
        Text(
          title,
          textAlign: alignCenter ? TextAlign.center : TextAlign.start,
          style: Theme.of(context).textTheme.displayMedium,
        ),
        const SizedBox(height: 12),
        Container(
          width: 60,
          height: 3,
          decoration: BoxDecoration(
            gradient: LinearGradient(colors: [theme.primary, theme.secondary]),
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        if (description.isNotEmpty) ...[
          const SizedBox(height: 16),
          Text(
            description,
            textAlign: alignCenter ? TextAlign.center : TextAlign.start,
            style: Theme.of(context).textTheme.bodyLarge,
          ),
        ],
      ],
    );
  }
}
