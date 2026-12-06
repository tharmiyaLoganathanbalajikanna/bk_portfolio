import 'package:flutter/material.dart';
import '../../cms/content.dart';
import '../../core/theme/app_theme.dart';
import '../../widgets/section_heading.dart';
import '../../widgets/glass_container.dart';

class AboutSection extends StatelessWidget {
  const AboutSection({super.key, required this.content, required this.section});
  final PortfolioContent content;
  final Json section;

  @override
  Widget build(BuildContext context) {
    final theme = PortfolioTheme.of(context);
    final typography = Theme.of(context).textTheme;
    final about = content.group('about');
    return Padding(
      padding: EdgeInsets.symmetric(vertical: theme.spacing, horizontal: 20),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: SectionPresentation.width(context, 1000),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SectionHeading(
              title: section.text('title'),
              description: section.text('description'),
            ),
            const SizedBox(height: 60),
            GlassContainer(
              padding: const EdgeInsets.all(32),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    about.text('intro'),
                    style: typography.titleLarge?.copyWith(
                      color: theme.readable(theme.primary),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(about.text('bio'), style: typography.bodyLarge),
                  const SizedBox(height: 32),
                  Wrap(
                    spacing: 40,
                    runSpacing: 20,
                    children: [
                      for (final stat in content.visible('stats'))
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            ShaderMask(
                              shaderCallback: (bounds) => LinearGradient(
                                colors: [theme.primary, theme.secondary],
                              ).createShader(bounds),
                              child: Text(
                                stat.text('value'),
                                style: typography.displayMedium?.copyWith(
                                  color: Colors.white,
                                ),
                              ),
                            ),
                            Text(
                              stat.text('label'),
                              style: typography.bodyLarge,
                            ),
                          ],
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
