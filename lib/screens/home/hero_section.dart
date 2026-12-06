import 'package:animated_text_kit/animated_text_kit.dart';
import 'package:flutter/material.dart';
import '../../cms/content.dart';
import '../../core/theme/app_theme.dart';
import '../../widgets/animated_hover_button.dart';
import '../../widgets/glass_container.dart';
import '../../widgets/portfolio_media.dart';

class HeroSection extends StatelessWidget {
  const HeroSection({
    super.key,
    required this.content,
    required this.section,
    this.onContact,
    this.onWork,
    this.centered = false,
  });
  final PortfolioContent content;
  final Json section;
  final VoidCallback? onContact;
  final VoidCallback? onWork;
  final bool centered;

  @override
  Widget build(BuildContext context) {
    final theme = PortfolioTheme.of(context);
    final typography = Theme.of(context).textTheme;
    final profile = content.group('profile');
    final hero = content.group('hero');
    final layout = theme.settings.text('hero');
    final alignCenter = centered || layout == 'centered';
    final name = profile.text('name');
    final photo = profile.text('photo');
    final resume = profile.text('resume');
    final titles = profile.strings('titles');
    final animate = theme.animated && !MediaQuery.disableAnimationsOf(context);
    final color = theme.readable(theme.secondary);
    final isFull = layout == 'full width';
    return LayoutBuilder(
      builder: (context, constraints) {
        final mobile = constraints.maxWidth <= 650;
        final split =
            layout == 'split' && !alignCenter && constraints.maxWidth >= 746;
        final align = alignCenter ? TextAlign.center : TextAlign.start;
        final headingSize =
            typography.displayLarge!.fontSize! * (mobile ? .63 : .94);
        final designationStyle = typography.displayMedium!.copyWith(
          color: theme.readable(theme.primary),
          fontSize: typography.displayMedium!.fontSize! * (mobile ? .65 : .83),
          letterSpacing: -.6,
        );
        final text = Column(
          crossAxisAlignment: alignCenter
              ? CrossAxisAlignment.center
              : CrossAxisAlignment.start,
          children: [
            if (photo.isNotEmpty && !split) ...[
              SizedBox(
                width: 110,
                height: 110,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(theme.radius),
                  child: PortfolioImage(photo, label: name),
                ),
              ),
              const SizedBox(height: 18),
            ],
            if (section.text('title') != 'Hero')
              Text(
                section.text('title'),
                style: typography.titleMedium,
                textAlign: align,
              ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.circle, size: 8, color: color),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    hero.text('greeting'),
                    style: typography.labelLarge?.copyWith(color: color),
                    textAlign: align,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 17),
            Text(
              name,
              textAlign: align,
              style: typography.displayLarge?.copyWith(
                fontSize: headingSize,
                height: .99,
                letterSpacing: mobile ? -1.7 : -3.4,
              ),
            ),
            if (titles.isNotEmpty) ...[
              const SizedBox(height: 16),
              if (animate)
                AnimatedTextKit(
                  key: ValueKey(titles.join('|')),
                  repeatForever: true,
                  animatedTexts: titles
                      .map(
                        (title) => TypewriterAnimatedText(
                          title,
                          textAlign: align,
                          textStyle: designationStyle,
                          speed: theme.duration(85),
                        ),
                      )
                      .toList(),
                )
              else
                Text(
                  titles.join(' / '),
                  textAlign: align,
                  style: designationStyle,
                ),
            ],
            const SizedBox(height: 19),
            Text(
              hero.text('description'),
              style: typography.bodyLarge,
              textAlign: align,
            ),
            if (section.text('description').isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(section.text('description'), textAlign: align),
              ),
            const SizedBox(height: 26),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              alignment: alignCenter
                  ? WrapAlignment.center
                  : WrapAlignment.start,
              children: [
                if (onWork != null)
                  AnimatedHoverButton(
                    text: 'Explore my work',
                    icon: Icons.arrow_outward,
                    onPressed: onWork!,
                  ),
                if (resume.isNotEmpty)
                  AnimatedHoverButton(
                    text: hero.text('resumeLabel'),
                    icon: Icons.download_outlined,
                    isPrimary: onWork == null,
                    onPressed: () => openPortfolioLink(context, resume),
                  ),
                if (onContact != null)
                  AnimatedHoverButton(
                    text: hero.text('contactLabel'),
                    isPrimary: onWork == null && resume.isEmpty,
                    onPressed: onContact!,
                  ),
              ],
            ),
          ],
        );
        final identity = _IdentityTile(content: content);
        final main = isFull
            ? GlassContainer(
                padding: EdgeInsets.all(mobile ? 22 : 52),
                enableHover: false,
                child: text,
              )
            : text;
        return Padding(
          padding: EdgeInsets.fromLTRB(
            mobile ? 20 : 40,
            mobile ? 40 : 60,
            mobile ? 20 : 40,
            mobile ? 28 : 45,
          ),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: isFull
                  ? 1370
                  : split
                  ? 1250
                  : 840,
            ),
            child: split
                ? Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(flex: 7, child: main),
                      SizedBox(width: constraints.maxWidth >= 1100 ? 52 : 28),
                      Expanded(flex: 4, child: identity),
                    ],
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      main,
                      if (layout == 'split' &&
                          !alignCenter &&
                          photo.isEmpty) ...[
                        const SizedBox(height: 30),
                        identity,
                      ],
                    ],
                  ),
          ),
        );
      },
    );
  }
}

class _IdentityTile extends StatelessWidget {
  const _IdentityTile({required this.content});
  final PortfolioContent content;
  @override
  Widget build(BuildContext context) {
    final theme = PortfolioTheme.of(context);
    final type = Theme.of(context).textTheme;
    final profile = content.group('profile');
    final photo = profile.text('photo');
    final visible = content
        .visible('sections')
        .map((section) => section.text('id'))
        .toSet();
    final location = visible.contains('contact')
        ? content.group('contact').text('location')
        : '';
    final projects = visible.contains('projects')
        ? content.visible('projects').length
        : 0;
    final area = theme.card;
    return GlassContainer(
      enableHover: false,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(theme.radius * .66),
            child: AspectRatio(
              aspectRatio: 1.42,
              child: photo.isNotEmpty
                  ? PortfolioImage(photo, label: profile.text('name'))
                  : DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            Color.alphaBlend(
                              theme.primary.withValues(alpha: .24),
                              area,
                            ),
                            area,
                          ],
                        ),
                      ),
                      child: Center(
                        child: Semantics(
                          label: profile.text('name'),
                          excludeSemantics: true,
                          child: Text(
                            profile.text('brand'),
                            style: type.displayLarge?.copyWith(
                              color: theme.heading,
                              height: 1,
                              letterSpacing: -6,
                            ),
                          ),
                        ),
                      ),
                    ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 14, 4, 3),
            child: Wrap(
              spacing: 14,
              runSpacing: 8,
              alignment: WrapAlignment.spaceBetween,
              children: [
                if (location.isNotEmpty)
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.location_on_outlined,
                        size: 16,
                        color: theme.readable(theme.secondary),
                      ),
                      const SizedBox(width: 5),
                      Flexible(child: Text(location, style: type.bodyMedium)),
                    ],
                  ),
                if (projects > 0)
                  Text(
                    '$projects projects',
                    style: type.bodyMedium?.copyWith(
                      color: theme.readable(theme.primary),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
