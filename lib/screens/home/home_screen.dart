import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:responsive_framework/responsive_framework.dart';
import '../../cms/content.dart';
import '../../core/theme/app_theme.dart';
import '../../widgets/aurora_background.dart';
import '../../widgets/glass_container.dart';
import '../../widgets/portfolio_media.dart';
import '../../widgets/section_heading.dart';
import '../../widgets/scroll_reveal.dart';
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

    final width = MediaQuery.sizeOf(context).width;
    final sidebar =
        width >= 1050 &&
        (theme.settings.text('navPosition') == 'sidebar' ||
            theme.settings.text('siteLayout') == 'sidebar');
    final collapsed =
        width < 860 ||
        nav.length > 7 ||
        nav.any((item) => item.text('label').length > 18);
    final navbar = theme.settings.text('navbar');
    final logo = theme.settings.text('logo');
    final brand = Text(
      content.group('profile').text('brand'),
      style: Theme.of(
        context,
      ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
    );
    final mark = logo.isEmpty
        ? brand
        : SizedBox(
            width: 100,
            height: 38,
            child: PortfolioImage(
              logo,
              label: 'Website logo',
              fit: BoxFit.contain,
            ),
          );
    const barHeight = 62.0;
    final navLinks = [
      for (final item in nav)
        TextButton(
          onPressed: () => _navigate(item),
          child: Text(
            item.text('label'),
            style: TextStyle(color: theme.heading, fontWeight: FontWeight.w500),
          ),
        ),
    ];
    final menu = _PortfolioDrawer(items: nav, onNavigate: _navigate);
    final bar = AppBar(
      toolbarHeight: barHeight,
      backgroundColor: navbar == 'solid'
          ? theme.surface
          : theme.background.withValues(alpha: navbar == 'glass' ? .73 : .92),
      elevation: 0,
      scrolledUnderElevation: 0,
      foregroundColor: theme.heading,
      title: mark,
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(1),
        child: Divider(height: 1, color: theme.border),
      ),
      actions: collapsed ? null : [...navLinks, const SizedBox(width: 14)],
    );
    final body = AuroraBackground(
      child: SingleChildScrollView(
        child: Column(
          children: [
            if (!sidebar) const SizedBox(height: barHeight + 1),
            for (final section in sections)
              _layout(
                section,
                responsive,
                ids.contains('contact') ? () => _scroll('contact') : null,
                ids.contains('projects') ? () => _scroll('projects') : null,
              ),
          ],
        ),
      ),
    );
    return Scaffold(
      extendBodyBehindAppBar: !sidebar,
      appBar: sidebar
          ? null
          : PreferredSize(
              preferredSize: const Size.fromHeight(barHeight + 1),
              child: navbar == 'glass'
                  ? ClipRect(
                      child: BackdropFilter(
                        filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                        child: bar,
                      ),
                    )
                  : bar,
            ),
      drawer: !sidebar && collapsed && nav.isNotEmpty
          ? Drawer(
              backgroundColor: theme.surface,
              child: SafeArea(child: menu),
            )
          : null,
      body: sidebar
          ? Row(
              children: [
                SizedBox(
                  width: 210,
                  child: Material(
                    color: theme.surface,
                    shape: Border(right: BorderSide(color: theme.border)),
                    child: SafeArea(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Padding(
                            padding: const EdgeInsets.fromLTRB(20, 22, 16, 16),
                            child: Align(
                              alignment: Alignment.centerLeft,
                              child: mark,
                            ),
                          ),
                          Expanded(
                            child: ListView(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                              ),
                              children: [
                                for (final item in nav)
                                  ListTile(
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    title: Text(item.text('label')),
                                    trailing: const Icon(
                                      Icons.arrow_outward,
                                      size: 15,
                                    ),
                                    onTap: () => _navigate(item),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                Expanded(child: body),
              ],
            )
          : body,
    );
  }

  Widget _layout(
    Json section,
    ResponsiveBreakpointsData responsive,
    VoidCallback? contact,
    VoidCallback? work,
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
        onWork: work,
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
            _ => themeLayoutWidth(context, id),
          },
        ),
        child: SectionPresentation(
          layout: layout,
          child: ScrollReveal(
            key: ValueKey(id),
            enabled: id != 'hero' && !widget.preview,
            child: child,
          ),
        ),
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
    final hasContact = content
        .visible('sections')
        .any((section) => section.text('id') == 'contact');
    final email = hasContact ? content.group('contact').text('email') : '';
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

class _PortfolioDrawer extends StatelessWidget {
  const _PortfolioDrawer({required this.items, required this.onNavigate});
  final List<Json> items;
  final ValueChanged<Json> onNavigate;
  @override
  Widget build(BuildContext context) => ListView(
    children: [
      const ListTile(title: Text('Navigation')),
      for (final item in items)
        ListTile(
          title: Text(item.text('label')),
          onTap: () {
            Navigator.of(context).pop();
            onNavigate(item);
          },
        ),
    ],
  );
}

double themeLayoutWidth(BuildContext context, String section) {
  final layout = PortfolioTheme.of(context).settings.text('siteLayout');
  if (section == 'hero' || section == 'footer') return double.infinity;
  return layout == 'classic' ? 1090 : 1440;
}
