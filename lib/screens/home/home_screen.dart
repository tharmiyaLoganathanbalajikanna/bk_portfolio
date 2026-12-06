import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:responsive_framework/responsive_framework.dart';
import '../../cms/content.dart';
import '../../core/theme/app_theme.dart';
import '../../widgets/aurora_background.dart';
import '../../widgets/glass_container.dart';
import '../../widgets/portfolio_media.dart';
import '../../widgets/section_heading.dart';
import '../about/about_section.dart';
import '../contact/contact_section.dart';
import '../experience/experience_section.dart';
import '../projects/projects_section.dart';
import '../skills/skills_section.dart';
import 'hero_section.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.content,
    required this.live,
    required this.preview,
  });
  final PortfolioContent content;
  final bool live;
  final bool preview;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _keys = <String, GlobalKey>{};

  void _scroll(String id) {
    final target = _keys[id]?.currentContext;
    if (target != null) {
      Scrollable.ensureVisible(
        target,
        duration: PortfolioTheme.of(context).duration(800),
        curve: Curves.easeInOut,
      );
    }
  }

  void _navigate(Json item) {
    if (item.text('target').isNotEmpty) {
      _scroll(item.text('target'));
    } else {
      openPortfolioLink(context, item.text('url'));
    }
  }

  @override
  Widget build(BuildContext context) {
    final content = widget.content;
    final theme = PortfolioTheme.of(context);
    final responsive = ResponsiveBreakpoints.of(context);
    final sections = content.visible('sections');
    final ids = sections.map((section) => section.text('id')).toSet();
    final nav = content
        .visible('navigation')
        .where(
          (item) =>
              item.text('target').isEmpty || ids.contains(item.text('target')),
        )
        .toList();
    final collapsed =
        MediaQuery.sizeOf(context).width < 900 ||
        nav.length > 7 ||
        nav.any((item) => item.text('label').length > 18);
    final navbar = theme.settings.text('navbar');
    final logo = theme.settings.text('logo');
    final bar = AppBar(
      backgroundColor: navbar == 'solid'
          ? theme.surface
          : theme.background.withValues(alpha: navbar == 'glass' ? .60 : .90),
      elevation: 0,
      scrolledUnderElevation: 0,
      foregroundColor: theme.heading,
      title: Padding(
        padding: const EdgeInsets.only(left: 20),
        child: logo.isEmpty
            ? Text(
                content.group('profile').text('brand'),
                style: Theme.of(context).textTheme.titleLarge,
              )
            : SizedBox(
                width: 106,
                height: 48,
                child: PortfolioImage(
                  logo,
                  label: 'Website logo',
                  fit: BoxFit.contain,
                ),
              ),
      ),
      actions: collapsed
          ? null
          : [
              for (final item in nav)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 5),
                  child: TextButton(
                    onPressed: () => _navigate(item),
                    child: Text(
                      item.text('label'),
                      style: TextStyle(color: theme.text),
                    ),
                  ),
                ),
              const SizedBox(width: 35),
            ],
    );
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(70),
        child: navbar == 'glass'
            ? ClipRect(
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
                  child: bar,
                ),
              )
            : bar,
      ),
      drawer: !collapsed || nav.isEmpty
          ? null
          : Drawer(
              backgroundColor: theme.surface,
              child: SafeArea(
                child: ListView(
                  children: [
                    const ListTile(title: Text('Navigation')),
                    for (final item in nav)
                      ListTile(
                        title: Text(item.text('label')),
                        onTap: () {
                          Navigator.of(context).pop();
                          _navigate(item);
                        },
                      ),
                  ],
                ),
              ),
            ),
      body: AuroraBackground(
        child: SingleChildScrollView(
          child: Column(
            children: [
              const SizedBox(height: 70),
              for (final section in sections)
                _layout(
                  section,
                  responsive,
                  ids.contains('contact') ? () => _scroll('contact') : null,
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _layout(
    Json section,
    ResponsiveBreakpointsData responsive,
    VoidCallback? contact,
  ) {
    final content = widget.content;
    final id = section.text('id');
    final device = responsive.isMobile
        ? 'mobile'
        : responsive.isTablet
        ? 'tablet'
        : 'desktop';
    final deviceLayout = section.text(device);
    final layout = deviceLayout == 'default'
        ? section.text('layout')
        : deviceLayout;
    final Widget child = switch (id) {
      'hero' => HeroSection(
        content: content,
        section: section,
        onContact: contact,
        centered: layout == 'centered',
      ),
      'about' => AboutSection(content: content, section: section),
      'experience' => ExperienceSection(
        items: content.visible(id),
        section: section,
        wide: layout == 'wide',
      ),
      'projects' => ProjectsSection(
        items: content.visible(id),
        section: section,
        wide: layout == 'wide',
      ),
      'skills' => SkillsSection(content: content, section: section),
      'contact' => ContactSection(
        details: content.group(id),
        section: section,
        live: widget.live,
        preview: widget.preview,
      ),
      'footer' => _footer(section),
      _ => _info(section, content.visible(id), wide: layout == 'wide'),
    };
    return Container(
      key: _keys.putIfAbsent(id, GlobalKey.new),
      width: double.infinity,
      alignment: Alignment.center,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: switch (layout) {
            'compact' =>
              MediaQuery.sizeOf(context).width < 760
                  ? MediaQuery.sizeOf(context).width * .9
                  : 760,
            'centered' => 940,
            'wide' => 1440,
            _ => double.infinity,
          },
        ),
        child: SectionPresentation(layout: layout, child: child),
      ),
    );
  }

  Widget _info(Json section, List<Json> rows, {required bool wide}) {
    final theme = PortfolioTheme.of(context);
    return Padding(
      padding: EdgeInsets.symmetric(vertical: theme.spacing, horizontal: 20),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: wide ? 1440 : 1000),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SectionHeading(
              title: section.text('title'),
              description: section.text('description'),
            ),
            const SizedBox(height: 40),
            for (final item in rows)
              Padding(
                padding: const EdgeInsets.only(bottom: 20),
                child: GlassContainer(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.text('title'),
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      if (item.text('subtitle').isNotEmpty)
                        Text(item.text('subtitle')),
                      if (item.text('date').isNotEmpty)
                        Text(
                          item.text('date'),
                          style: TextStyle(color: theme.secondary),
                        ),
                      if (item.text('description').isNotEmpty)
                        Text(item.text('description')),
                      Wrap(
                        spacing: 12,
                        children: [
                          if (item.text('url').isNotEmpty)
                            TextButton(
                              onPressed: () =>
                                  openPortfolioLink(context, item.text('url')),
                              child: const Text('Open link'),
                            ),
                          if (item.text('certificate').isNotEmpty)
                            TextButton(
                              onPressed: () => openPortfolioLink(
                                context,
                                item.text('certificate'),
                              ),
                              child: const Text('Open certificate'),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _footer(Json section) {
    final content = widget.content;
    final theme = PortfolioTheme.of(context);
    final footer = content.group('footer');
    final email = content.group('contact').text('email');
    final resume = content.group('profile').text('resume');
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(
        vertical: theme.spacing * .6,
        horizontal: 20,
      ),
      color: Color.alphaBlend(
        theme.primary.withValues(alpha: .32),
        theme.surface,
      ),
      child: Column(
        children: [
          if (section.text('title') != 'Footer')
            Text(
              section.text('title'),
              style: Theme.of(context).textTheme.titleMedium,
            ),
          Text(
            footer.text('message'),
            style: Theme.of(context).textTheme.titleLarge,
            textAlign: TextAlign.center,
          ),
          if (section.text('description').isNotEmpty)
            Text(section.text('description'), textAlign: TextAlign.center),
          const SizedBox(height: 24),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 16,
            children: [
              if (email.isNotEmpty)
                _footerLink(
                  email,
                  Uri(scheme: 'mailto', path: email).toString(),
                ),
              for (final link in content.visible('socials'))
                _footerLink(link.text('label'), link.text('url')),
              if (resume.isNotEmpty)
                _footerLink(footer.text('resumeLabel'), resume),
            ],
          ),
          const SizedBox(height: 24),
          Text(footer.text('copyright')),
        ],
      ),
    );
  }

  Widget _footerLink(String label, String url) => TextButton(
    onPressed: () => openPortfolioLink(context, url),
    child: Text(
      label,
      style: TextStyle(color: PortfolioTheme.of(context).heading),
    ),
  );
}
