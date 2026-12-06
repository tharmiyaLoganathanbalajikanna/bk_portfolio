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
        : device.isTablet
        ? 'tabletColumns'
        : 'desktopColumns';
    final layout = theme.settings.text('projectLayout');
    final preferred = layout == 'list' ? 1 : theme.settings[key] as int;
    final ordered = [
      ...items.where((item) => item['featured'] == true),
      ...items.where((item) => item['featured'] != true),
    ];
    return Padding(
      padding: EdgeInsets.symmetric(
        vertical: theme.spacing * .75,
        horizontal: 20,
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: wide ? 1420 : 1210),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SectionHeading(
              title: section.text('title'),
              description: section.text('description'),
            ),
            const SizedBox(height: 28),
            LayoutBuilder(
              builder: (context, bounds) {
                const gap = 15.0;
                final count = preferred.clamp(
                  1,
                  ((bounds.maxWidth + gap) / 215).floor().clamp(1, 4),
                );
                final width = (bounds.maxWidth - gap * (count - 1)) / count;
                final bento =
                    layout == 'bento' && count > 1 && items.length > 1;
                return Wrap(
                  spacing: gap,
                  runSpacing: gap,
                  children: [
                    for (final (index, project) in ordered.indexed)
                      SizedBox(
                        width: bento && index == 0 ? width * 2 + gap : width,
                        child: _ProjectCard(
                          key: ValueKey(project.text('id')),
                          project: project,
                          wide: bento && index == 0,
                          list: layout == 'list',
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
  const _ProjectCard({
    super.key,
    required this.project,
    required this.wide,
    required this.list,
  });
  final Json project;
  final bool wide;
  final bool list;

  @override
  Widget build(BuildContext context) {
    final theme = PortfolioTheme.of(context);
    final type = Theme.of(context).textTheme;
    final title = project.text('title');
    final screenshots = project.strings('screenshots');
    final tech = project.strings('technologies');
    final cover = ClipRRect(
      borderRadius: BorderRadius.circular(theme.radius * .65),
      child: SizedBox(
        height: wide ? 182 : 152,
        width: double.infinity,
        child: screenshots.isNotEmpty
            ? PortfolioImage(screenshots.first, label: '$title screenshot')
            : DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Color.alphaBlend(
                        theme.accent.withValues(alpha: wide ? .31 : .19),
                        theme.card,
                      ),
                      theme.surface,
                    ],
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Icon(
                        Icons.layers_outlined,
                        size: 23,
                        color: theme.readable(theme.primary),
                      ),
                      Flexible(
                        child: Align(
                          alignment: Alignment.bottomLeft,
                          child: Text(
                            tech.isEmpty ? title : tech.first,
                            style: type.titleLarge?.copyWith(
                              color: theme.heading,
                              fontWeight: FontWeight.w700,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
      ),
    );
    final description = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (project['featured'] == true)
          Padding(
            padding: const EdgeInsets.only(bottom: 7),
            child: Text(
              'Featured project',
              style: type.labelSmall?.copyWith(
                color: theme.readable(theme.accent),
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        Text(title, style: type.titleLarge),
        const SizedBox(height: 5),
        Text(
          project.text('description'),
          style: type.bodyMedium,
          maxLines: 3,
          overflow: TextOverflow.ellipsis,
        ),
        if (tech.isNotEmpty) ...[
          const SizedBox(height: 10),
          Wrap(
            spacing: 7,
            runSpacing: 6,
            children: [
              for (final term in tech.take(5))
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: theme.primary.withValues(alpha: .10),
                    borderRadius: BorderRadius.circular(7),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    child: Text(
                      term,
                      style: type.labelSmall?.copyWith(
                        color: theme.readable(theme.primary),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
        const SizedBox(height: 8),
        TextButton.icon(
          onPressed: () => _details(context),
          icon: const Icon(Icons.arrow_outward, size: 17),
          label: const Text('Project details'),
        ),
      ],
    );
    return GlassContainer(
      padding: const EdgeInsets.all(13),
      child: LayoutBuilder(
        builder: (context, bounds) {
          if (list && bounds.maxWidth >= 530) {
            return Row(
              children: [
                SizedBox(width: 230, child: cover),
                const SizedBox(width: 16),
                Expanded(child: description),
              ],
            );
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              cover,
              Padding(
                padding: const EdgeInsets.fromLTRB(3, 14, 3, 0),
                child: description,
              ),
            ],
          );
        },
      ),
    );
  }

  void _details(BuildContext context) {
    final title = project.text('title');
    final imageUrls = project.strings('screenshots');
    final links = [
      (project.text('demo'), 'Live demo'),
      (project.text('github'), 'Source code'),
    ];
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(title),
        scrollable: true,
        content: SizedBox(
          width: 650,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(project.text('description')),
              if (project.strings('technologies').isNotEmpty) ...[
                const SizedBox(height: 10),
                Text(project.strings('technologies').join(' · ')),
              ],
              if (project.strings('features').isNotEmpty) ...[
                const SizedBox(height: 15),
                for (final feature in project.strings('features'))
                  Padding(
                    padding: const EdgeInsets.only(bottom: 5),
                    child: Text('• $feature'),
                  ),
              ],
              if (imageUrls.isNotEmpty) ...[
                const SizedBox(height: 16),
                Text(
                  'Screenshots',
                  style: Theme.of(dialogContext).textTheme.titleMedium,
                ),
                for (final (index, url) in imageUrls.indexed)
                  Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: AspectRatio(
                      aspectRatio: 1.55,
                      child: PortfolioImage(
                        url,
                        label: '$title screenshot ${index + 1}',
                        fit: BoxFit.contain,
                      ),
                    ),
                  ),
              ],
              Wrap(
                spacing: 8,
                children: [
                  for (final (url, label) in links)
                    if (url.isNotEmpty)
                      TextButton.icon(
                        onPressed: () => openPortfolioLink(dialogContext, url),
                        icon: const Icon(Icons.open_in_new, size: 16),
                        label: Text(label),
                      ),
                ],
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }
}
