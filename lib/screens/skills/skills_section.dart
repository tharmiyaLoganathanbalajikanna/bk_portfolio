import 'package:flutter/material.dart';
import '../../cms/content.dart';
import '../../core/theme/app_theme.dart';
import '../../widgets/section_heading.dart';
import '../../widgets/glass_container.dart';
import 'package:flutter_staggered_animations/flutter_staggered_animations.dart';

class SkillsSection extends StatelessWidget {
  const SkillsSection({
    super.key,
    required this.content,
    required this.section,
  });
  final PortfolioContent content;
  final Json section;

  @override
  Widget build(BuildContext context) {
    final theme = PortfolioTheme.of(context);
    final skills = content.visible('skills');
    final categories = content.visible('skillCategories');
    final allowedCategories = categories.map((item) => item.text('id')).toSet();
    final visibleSkills = skills
        .where(
          (item) =>
              item.text('category').isEmpty ||
              allowedCategories.contains(item.text('category')),
        )
        .toList();
    final grid = theme.settings.text('skillsLayout') == 'grid';
    Widget pills(String category) {
      final children = [
        for (final item in skills.where(
          (item) => item.text('category') == category,
        ))
          SkillPill(skill: item.text('name')),
      ];
      return Wrap(
        spacing: 16,
        runSpacing: 16,
        children: !theme.animated || MediaQuery.disableAnimationsOf(context)
            ? children
            : AnimationConfiguration.toStaggeredList(
                duration: theme.duration(500),
                childAnimationBuilder: (child) => SlideAnimation(
                  horizontalOffset: 40,
                  child: FadeInAnimation(child: child),
                ),
                children: children,
              ),
      );
    }

    return Padding(
      padding: EdgeInsets.symmetric(vertical: theme.spacing, horizontal: 20),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: SectionPresentation.width(context, 1000),
        ),
        child: AnimationLimiter(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SectionHeading(
                title: section.text('title'),
                description: section.text('description'),
              ),
              const SizedBox(height: 28),
              if (grid)
                LayoutBuilder(
                  builder: (context, bounds) {
                    final columns = (bounds.maxWidth / 156).floor().clamp(1, 6);
                    return Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: [
                        for (final skill in visibleSkills)
                          SizedBox(
                            width:
                                (bounds.maxWidth - (columns - 1) * 10) /
                                columns,
                            child: GlassContainer(
                              padding: const EdgeInsets.all(15),
                              child: Text(
                                skill.text('name'),
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                            ),
                          ),
                      ],
                    );
                  },
                )
              else
                pills(''),
              if (!grid)
                for (final category in categories.where(
                  (category) => skills.any(
                    (item) => item.text('category') == category.text('id'),
                  ),
                )) ...[
                  const SizedBox(height: 24),
                  Text(
                    category.text('name'),
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 16),
                  pills(category.text('id')),
                ],
            ],
          ),
        ),
      ),
    );
  }
}

class SkillPill extends StatefulWidget {
  const SkillPill({super.key, required this.skill});
  final String skill;
  @override
  State<SkillPill> createState() => _SkillPillState();
}

class _SkillPillState extends State<SkillPill> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final theme = PortfolioTheme.of(context);
    final onPrimary =
        ThemeData.estimateBrightnessForColor(theme.primary) == Brightness.dark
        ? Colors.white
        : Colors.black;
    return MouseRegion(
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: AnimatedContainer(
        duration: theme.duration(200),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        decoration: BoxDecoration(
          color: _hover ? theme.primary : theme.glass,
          borderRadius: BorderRadius.circular(theme.radius),
          border: Border.all(color: _hover ? theme.secondary : theme.border),
        ),
        child: Text(
          widget.skill,
          style: Theme.of(context).textTheme.bodyLarge?.copyWith(
            color: _hover ? onPrimary : theme.text,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}
