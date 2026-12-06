import 'package:animated_text_kit/animated_text_kit.dart';
import 'package:flutter/material.dart';
import '../../cms/content.dart';
import '../../core/theme/app_theme.dart';
import '../../widgets/animated_hover_button.dart';
import '../../widgets/portfolio_media.dart';

class HeroSection extends StatelessWidget {
  const HeroSection({
    super.key,
    required this.content,
    required this.section,
    this.onContact,
    this.centered = false,
  });
  final PortfolioContent content;
  final Json section;
  final VoidCallback? onContact;
  final bool centered;

  @override
  Widget build(BuildContext context) {
    final theme = PortfolioTheme.of(context);
    final typography = Theme.of(context).textTheme;
    final profile = content.group('profile');
    final hero = content.group('hero');
    final layout = theme.settings.text('hero');
    final alignCenter = centered || layout == 'centered';
    final photo = profile.text('photo');
    final resume = profile.text('resume');
    final titles = profile.strings('titles');
    final animate = theme.animated && !MediaQuery.disableAnimationsOf(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final mobile = constraints.maxWidth <= 600;
        final split =
            layout == 'split' &&
            !alignCenter &&
            photo.isNotEmpty &&
            constraints.maxWidth >= 860;
        final avatar = SizedBox(
          width: split ? 260 : 124,
          height: split ? 260 : 124,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(theme.radius),
            child: PortfolioImage(photo, label: profile.text('name')),
          ),
        );
        final text = Column(
          crossAxisAlignment: alignCenter
              ? CrossAxisAlignment.center
              : CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (photo.isNotEmpty && !split) ...[
              avatar,
              const SizedBox(height: 24),
            ],
            if (section.text('title') != 'Hero')
              Text(section.text('title'), style: typography.titleMedium),
            Text(
              hero.text('greeting'),
              style: typography.titleLarge?.copyWith(
                color: theme.readable(theme.secondary),
                fontWeight: FontWeight.w400,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              profile.text('name').toUpperCase(),
              textAlign: alignCenter ? TextAlign.center : TextAlign.start,
              style: typography.displayLarge?.copyWith(
                fontSize:
                    typography.displayLarge!.fontSize! * (mobile ? .72 : 1),
              ),
            ),
            const SizedBox(height: 16),
            if (titles.isNotEmpty)
              animate
                  ? AnimatedTextKit(
                      key: ValueKey(titles.join('|')),
                      repeatForever: true,
                      animatedTexts: titles
                          .map(
                            (title) => TypewriterAnimatedText(
                              title,
                              textAlign: alignCenter
                                  ? TextAlign.center
                                  : TextAlign.start,
                              textStyle: typography.displayMedium!.copyWith(
                                color: theme.readable(theme.primary),
                              ),
                              speed: theme.duration(100),
                            ),
                          )
                          .toList(),
                    )
                  : Text(
                      titles.join(' / '),
                      textAlign: alignCenter
                          ? TextAlign.center
                          : TextAlign.start,
                      style: typography.displayMedium?.copyWith(
                        color: theme.readable(theme.primary),
                      ),
                    ),
            const SizedBox(height: 24),
            Text(
              hero.text('description'),
              style: typography.bodyLarge,
              textAlign: alignCenter ? TextAlign.center : TextAlign.start,
            ),
            if (section.text('description').isNotEmpty)
              Text(section.text('description'), style: typography.bodyMedium),
            const SizedBox(height: 40),
            Wrap(
              spacing: 16,
              runSpacing: 16,
              alignment: alignCenter
                  ? WrapAlignment.center
                  : WrapAlignment.start,
              children: [
                if (resume.isNotEmpty)
                  AnimatedHoverButton(
                    text: hero.text('resumeLabel'),
                    icon: Icons.download,
                    onPressed: () => openPortfolioLink(context, resume),
                  ),
                if (onContact != null)
                  AnimatedHoverButton(
                    text: hero.text('contactLabel'),
                    isPrimary: false,
                    onPressed: onContact!,
                  ),
              ],
            ),
          ],
        );
        return Container(
          constraints: BoxConstraints(minHeight: mobile ? 570 : 730),
          padding: EdgeInsets.symmetric(
            horizontal: mobile ? 20 : 48,
            vertical: theme.spacing * .8,
          ),
          child: Center(
            child: split
                ? ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 1000),
                    child: Row(
                      children: [
                        Expanded(child: text),
                        const SizedBox(width: 40),
                        avatar,
                      ],
                    ),
                  )
                : ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 740),
                    child: text,
                  ),
          ),
        );
      },
    );
  }
}
