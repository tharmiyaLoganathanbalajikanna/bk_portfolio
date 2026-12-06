import 'package:flutter/material.dart';
import 'package:responsive_framework/responsive_framework.dart';
import '../../cms/content.dart';
import '../../core/theme/app_theme.dart';
import '../../widgets/glass_container.dart';
import '../../widgets/portfolio_media.dart';
import '../../widgets/section_heading.dart';

class ProjectsSection extends StatelessWidget {
  const ProjectsSection({
    super.key,
    required this.items,
    required this.section,
    required this.wide,
  });
  final List<Json> items;
  final Json section;
  final bool wide;

  @override
  Widget build(BuildContext context) {
    final theme = PortfolioTheme.of(context);
    final device = ResponsiveBreakpoints.of(context);
    final key = device.isMobile
        ? 'mobileColumns'
        : !device.isDesktop
        ? 'tabletColumns'
        : 'desktopColumns';
    final preferred = theme.settings[key] as int;
    final ordered = [
      ...items.where((item) => item['featured'] == true),
      ...items.where((item) => item['featured'] != true),
    ];
    return Padding(
      padding: EdgeInsets.symmetric(vertical: theme.spacing, horizontal: 20),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: wide ? 1420 : 1200),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SectionHeading(
              title: section.text('title'),
              description: section.text('description'),
            ),
            const SizedBox(height: 54),
            LayoutBuilder(
              builder: (context, constraints) {
                const gap = 24.0;
                final count = preferred.clamp(
                  1,
                  ((constraints.maxWidth + gap) / 185).floor().clamp(1, 4),
                );
                final width =
                    (constraints.maxWidth - gap * (count - 1)) / count;
                return Wrap(
                  spacing: gap,
                  runSpacing: gap,
                  children: [
                    for (final project in ordered)
                      SizedBox(
                        width: width,
                        child: _ProjectCard(
                          key: ValueKey(project.text('id')),
                          project: project,
                        ),
                      ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _ProjectCard extends StatelessWidget {
  const _ProjectCard({super.key, required this.project});
  final Json project;

  @override
  Widget build(BuildContext context) {
    final theme = PortfolioTheme.of(context);
    final title = project.text('title');
    final screenshots = project.strings('screenshots');
    final demo = project.text('demo');
    final github = project.text('github');
    return GlassContainer(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AspectRatio(
            aspectRatio: 1.55,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(theme.radius * .7),
              child: ColoredBox(
                color: theme.surface,
                child: PortfolioImage(
                  screenshots.isEmpty ? '' : screenshots.first,
                  label: '$title screenshot',
                ),
              ),
            ),
          ),
          const SizedBox(height: 20),
          if (project['featured'] == true)
            Text(
              'Featured',
              style: TextStyle(
                color: theme.readable(theme.accent),
                fontWeight: FontWeight.w600,
              ),
            ),
          Text(title, style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              for (final technology in project.strings('technologies'))
                Text(
                  technology,
                  style: TextStyle(
                    color: theme.readable(theme.primary),
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            project.text('description'),
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          if (project.strings('features').isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              project.strings('features').join(' · '),
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ],
          if (screenshots.isNotEmpty || demo.isNotEmpty || github.isNotEmpty)
            Wrap(
              spacing: 6,
              children: [
                if (screenshots.isNotEmpty)
                  TextButton(
                    onPressed: () => _gallery(context, title, screenshots),
                    child: const Text('Screenshots'),
                  ),
                if (demo.isNotEmpty)
                  TextButton(
                    onPressed: () => openPortfolioLink(context, demo),
                    child: const Text('Live Demo'),
                  ),
                if (github.isNotEmpty)
                  TextButton(
                    onPressed: () => openPortfolioLink(context, github),
                    child: const Text('Source Code'),
                  ),
              ],
            ),
        ],
      ),
    );
  }

  void _gallery(BuildContext context, String title, List<String> screenshots) {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: SizedBox(
          width: 620,
          child: ListView.separated(
            shrinkWrap: true,
            itemCount: screenshots.length,
            separatorBuilder: (context, index) => const SizedBox(height: 12),
            itemBuilder: (context, index) => AspectRatio(
              aspectRatio: 1.5,
              child: PortfolioImage(
                screenshots[index],
                label: '$title screenshot ${index + 1}',
                fit: BoxFit.contain,
              ),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }
}
