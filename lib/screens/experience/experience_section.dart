import 'package:flutter/material.dart';
import '../../cms/content.dart';
import '../../core/theme/app_theme.dart';
import '../../widgets/section_heading.dart';
import '../../widgets/glass_container.dart';
import '../../models/experience.dart';
import 'package:flutter_staggered_animations/flutter_staggered_animations.dart';

class ExperienceSection extends StatelessWidget {
  const ExperienceSection({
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
    final timeline = theme.settings.text('experienceLayout') != 'cards';
    return Container(
      padding: EdgeInsets.symmetric(vertical: theme.spacing, horizontal: 20),
      child: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: wide || !timeline ? 1210 : 900),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SectionHeading(
                title: section.text('title'),
                description: section.text('description'),
              ),
              const SizedBox(height: 32),
              if (!timeline)
                LayoutBuilder(
                  builder: (context, bounds) {
                    final columns = bounds.maxWidth >= 760 ? 2 : 1;
                    return Wrap(
                      spacing: 14,
                      runSpacing: 14,
                      children: [
                        for (final value in items)
                          SizedBox(
                            width:
                                (bounds.maxWidth - 14 * (columns - 1)) /
                                columns,
                            child: _TimelineItem(
                              exp: Experience.fromJson(value),
                              timeline: false,
                            ),
                          ),
                      ],
                    );
                  },
                )
              else
                AnimationLimiter(
                  child: ListView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: items.length,
                    itemBuilder: (context, index) {
                      final item = _TimelineItem(
                        exp: Experience.fromJson(items[index]),
                        isLast: index == items.length - 1,
                      );
                      if (!theme.animated ||
                          MediaQuery.disableAnimationsOf(context)) {
                        return item;
                      }
                      return AnimationConfiguration.staggeredList(
                        position: index,
                        duration: theme.duration(600),
                        child: SlideAnimation(
                          verticalOffset: 60.0,
                          child: FadeInAnimation(child: item),
                        ),
                      );
                    },
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TimelineItem extends StatelessWidget {
  final Experience exp;
  final bool isLast;
  final bool timeline;
  const _TimelineItem({
    required this.exp,
    this.isLast = false,
    this.timeline = true,
  });

  @override
  Widget build(BuildContext context) {
    final theme = PortfolioTheme.of(context);
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (timeline)
            Column(
              children: [
                // Glowing dot
                Container(
                  width: 16,
                  height: 16,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: theme.readable(theme.primary),
                    boxShadow: [
                      BoxShadow(
                        color: theme.primary.withValues(alpha: 0.5),
                        blurRadius: 12,
                        spreadRadius: 3,
                      ),
                    ],
                  ),
                ),
                if (!isLast)
                  Expanded(
                    child: Container(
                      width: 2,
                      margin: const EdgeInsets.symmetric(vertical: 4),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            theme.primary.withValues(alpha: 0.8),
                            theme.accent.withValues(alpha: 0.2),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          if (timeline) const SizedBox(width: 16),
          // Card content
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: timeline ? 22 : 0),
              child: GlassContainer(
                padding: const EdgeInsets.all(23),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      exp.duration,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: theme.readable(theme.secondary),
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      exp.role,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      exp.company,
                      style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        color: theme.readable(theme.accent),
                      ),
                    ),
                    if (exp.projects.isNotEmpty) ...[
                      const SizedBox(height: 20),
                      Text(
                        'Projects:',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: theme.text,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: exp.projects
                            .map(
                              (p) => Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: theme.primary.withValues(alpha: 0.15),
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(
                                    color: theme.primary.withValues(alpha: 0.3),
                                  ),
                                ),
                                child: Text(
                                  p,
                                  style: TextStyle(
                                    color: theme.readable(theme.primary),
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            )
                            .toList(),
                      ),
                    ],
                    if (exp.achievements.isNotEmpty) ...[
                      const SizedBox(height: 20),
                      ...exp.achievements.map(
                        (a) => Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(
                                Icons.arrow_forward_ios,
                                color: theme.readable(theme.primary),
                                size: 14,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  a,
                                  style: Theme.of(context).textTheme.bodyMedium,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                    if (exp.responsibilities.isNotEmpty) ...[
                      const SizedBox(height: 20),
                      Text(
                        'Responsibilities:',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: theme.text,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: exp.responsibilities
                            .map(
                              (r) => Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: theme.accent.withValues(alpha: 0.1),
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(
                                    color: theme.accent.withValues(alpha: 0.3),
                                  ),
                                ),
                                child: Text(
                                  r,
                                  style: TextStyle(
                                    color: theme.readable(theme.accent),
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            )
                            .toList(),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
