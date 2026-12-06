import 'package:flutter/material.dart';
import '../cms/content.dart';
import '../widgets/portfolio_media.dart';
import 'studio_api.dart';
import 'studio_controller.dart';
import 'studio_editors.dart';
import 'studio_library.dart';
import 'studio_routes.dart';
import 'studio_widgets.dart';

class StudioShell extends StatefulWidget {
  const StudioShell({
    super.key,
    required this.controller,
    required this.page,
    required this.dark,
    required this.onTheme,
    required this.onRoute,
    required this.onSignOut,
    required this.compact,
    required this.onCompact,
  });
  final StudioController controller;
  final StudioPage page;
  final bool dark;
  final VoidCallback onTheme;
  final ValueChanged<String> onRoute;
  final VoidCallback onSignOut;
  final bool compact;
  final VoidCallback onCompact;
  @override
  State<StudioShell> createState() => StudioShellState();
}

class StudioShellState extends State<StudioShell> {
  bool get compact => widget.compact;
  StudioController get controller => widget.controller;
  StudioPage get page => widget.page;

  Future<void> publish({required bool save}) async {
    if (!save &&
        !await studioConfirm(
          context,
          'Publish changes?',
          'This updates the live portfolio with your current draft.',
          'Publish',
        )) {
      return;
    }
    if (!mounted) return;
    try {
      await controller.transition(save ? 'save' : 'publish');
      if (mounted) {
        studioNotice(context, save ? 'Draft saved.' : 'Portfolio published.');
      }
    } on StudioException catch (error) {
      if (!mounted) return;
      if (error.status == 409 &&
          await studioConfirm(
            context,
            'The draft changed',
            error.message,
            'Reload draft',
          )) {
        try {
          await controller.reload();
        } catch (error) {
          if (mounted) studioNotice(context, error.toString());
        }
      } else if (mounted) {
        studioNotice(context, error.message);
      }
    }
  }

  Future<void> signOut() async {
    if (controller.dirty &&
        !await studioConfirm(
          context,
          'Sign out?',
          'Unsaved edits will be discarded.',
          'Sign out',
        )) {
      return;
    }
    if (!mounted) return;
    try {
      await controller.logout();
      widget.onSignOut();
    } catch (error) {
      if (mounted) studioNotice(context, error.toString());
    }
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, bounds) {
      final wide = bounds.maxWidth >= 1000;
      return Scaffold(
        drawer: wide
            ? null
            : Drawer(
                backgroundColor: const Color(0xff12182d),
                child: _sidebar(false, drawer: true),
              ),
        body: Row(
          children: [
            if (wide)
              SizedBox(width: compact ? 69 : 224, child: _sidebar(compact)),
            Expanded(
              child: Column(
                children: [
                  Builder(builder: (context) => _toolbar(wide, context)),
                  if (controller.busy)
                    const LinearProgressIndicator(minHeight: 2),
                  Expanded(
                    child: AbsorbPointer(
                      absorbing: controller.busy,
                      child: SingleChildScrollView(
                        key: PageStorageKey(page.path),
                        padding: EdgeInsets.fromLTRB(
                          wide ? 30 : 14,
                          24,
                          wide ? 30 : 14,
                          30,
                        ),
                        child: Align(
                          alignment: Alignment.topCenter,
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 1500),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Text(
                                  page.label,
                                  style: Theme.of(context)
                                      .textTheme
                                      .headlineMedium
                                      ?.copyWith(
                                        fontWeight: FontWeight.w800,
                                        letterSpacing: -.9,
                                      ),
                                ),
                                const SizedBox(height: 15),
                                KeyedSubtree(
                                  key: ValueKey(
                                    '${page.name}-${controller.documentGeneration}',
                                  ),
                                  child: _content(),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    },
  );

  Widget _sidebar(bool compact, {bool drawer = false}) => ColoredBox(
    color: const Color(0xff12182d),
    child: SafeArea(
      child: Column(
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(compact ? 14 : 15, 14, 10, 15),
            child: StudioMark(rail: true, compact: compact),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              children: [
                for (final group in [
                  'Workspace',
                  'Content',
                  'Design studio',
                ]) ...[
                  if (!compact)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(11, 15, 7, 6),
                      child: Text(
                        group.toUpperCase(),
                        style: const TextStyle(
                          color: Color(0xffa7abc6),
                          fontSize: 10.5,
                          letterSpacing: 1.4,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    )
                  else
                    const Divider(color: Color(0xff303753)),
                  for (final item in StudioPage.values.where(
                    (item) => item.group == group,
                  ))
                    Tooltip(
                      message: item.label,
                      excludeFromSemantics: true,
                      child: Material(
                        color: item == page
                            ? const Color(0xff2d3056)
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(9),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(9),
                          onTap: () {
                            if (drawer) Navigator.of(context).pop();
                            widget.onRoute(item.path);
                          },
                          child: Semantics(
                            selected: item == page,
                            label: compact ? item.label : null,
                            child: Padding(
                              padding: EdgeInsets.symmetric(
                                horizontal: compact ? 0 : 10,
                                vertical: 11,
                              ),
                              child: Row(
                                mainAxisAlignment: compact
                                    ? MainAxisAlignment.center
                                    : MainAxisAlignment.start,
                                children: [
                                  Icon(
                                    item.icon,
                                    size: 19,
                                    color: item == page
                                        ? const Color(0xffd7ccff)
                                        : const Color(0xffacb5d4),
                                  ),
                                  if (!compact) ...[
                                    const SizedBox(width: 9),
                                    Expanded(
                                      child: Text(
                                        item.label,
                                        style: const TextStyle(
                                          color: Color(0xffe4e6f6),
                                          fontSize: 13,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ],
            ),
          ),
          const Divider(height: 1, color: Color(0xff303753)),
          TextButton.icon(
            onPressed: () => openPortfolioLink(context, '/'),
            icon: const Icon(
              Icons.open_in_new,
              size: 16,
              color: Color(0xffc1b8ff),
            ),
            label: Text(
              compact ? '' : 'View public portfolio',
              style: const TextStyle(color: Color(0xffe4e6f6)),
            ),
          ),
        ],
      ),
    ),
  );

  Widget _toolbar(bool wide, BuildContext scaffoldContext) {
    final scheme = Theme.of(context).colorScheme;
    final compactToolbar = MediaQuery.sizeOf(context).width < 660;
    final search = IconButton(
      tooltip: 'Search studio',
      icon: const Icon(Icons.search),
      onPressed: _search,
    );
    return Material(
      color: scheme.surface,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 6),
        child: Row(
          children: [
            IconButton(
              tooltip: 'Toggle navigation',
              icon: const Icon(Icons.menu_open),
              onPressed: () {
                if (wide) {
                  widget.onCompact();
                } else {
                  Scaffold.of(scaffoldContext).openDrawer();
                }
              },
            ),
            if (!compactToolbar)
              Expanded(
                child: Text(
                  '${page.group}  /  ${page.label}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: scheme.onSurfaceVariant),
                ),
              ),
            if (compactToolbar) const Spacer(),
            if (!compactToolbar)
              Padding(
                padding: const EdgeInsets.only(right: 7),
                child: Text(
                  controller.dirty ? 'Unsaved changes' : 'Draft saved',
                  style: Theme.of(context).textTheme.labelMedium,
                ),
              ),
            search,
            if (compactToolbar)
              IconButton(
                tooltip: 'Save draft',
                onPressed: controller.busy ? null : () => publish(save: true),
                icon: const Icon(Icons.save_outlined),
              )
            else
              TextButton(
                onPressed: controller.busy ? null : () => publish(save: true),
                child: const Text('Save draft'),
              ),
            const SizedBox(width: 4),
            FilledButton(
              onPressed: controller.busy ? null : () => publish(save: false),
              child: const Text('Publish'),
            ),
            PopupMenuButton<String>(
              tooltip: 'Admin account',
              icon: const Icon(Icons.account_circle_outlined),
              onSelected: (action) {
                if (action == 'theme') widget.onTheme();
                if (action == 'logout') signOut();
                if (action == 'history') {
                  widget.onRoute(StudioPage.history.path);
                }
              },
              itemBuilder: (context) => [
                PopupMenuItem(
                  enabled: false,
                  child: Text(controller.email ?? ''),
                ),
                PopupMenuItem(
                  value: 'theme',
                  child: Text(
                    widget.dark ? 'Light dashboard' : 'Dark dashboard',
                  ),
                ),
                const PopupMenuItem(
                  value: 'history',
                  child: Text('Version history'),
                ),
                const PopupMenuItem(value: 'logout', child: Text('Sign out')),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _search() async {
    final target = await showDialog<String>(
      context: context,
      builder: (context) => _StudioSearch(controller.draft!),
    );
    if (mounted && target != null) widget.onRoute(target);
  }

  Widget _content() => switch (page) {
    StudioPage.dashboard => _overview(),
    StudioPage.profile => _group([
      StudioSingle(
        controller,
        'profile',
        'Profile details',
        exclude: const {'resume'},
      ),
      StudioSingle(controller, 'hero', 'Hero content'),
    ]),
    StudioPage.about => _group([
      StudioSingle(controller, 'about', 'Biography'),
      StudioRecords(controller, 'stats', 'Portfolio statistics'),
    ]),
    StudioPage.skills => _group([
      StudioRecords(controller, 'skillCategories', 'Skill categories'),
      StudioRecords(controller, 'skills', 'Technical skills'),
    ]),
    StudioPage.contact => _group([
      StudioSingle(controller, 'contact', 'Contact details'),
      StudioLibrary(controller, 'enquiries'),
    ]),
    StudioPage.resume => StudioSingle(
      controller,
      'profile',
      'Resume PDF',
      include: const {'resume'},
    ),
    StudioPage.appearance => AppearanceStudio(controller),
    StudioPage.layout => AppearanceStudio(controller, layout: true),
    StudioPage.media => StudioLibrary(controller, 'media'),
    StudioPage.history => StudioLibrary(controller, 'versions'),
    StudioPage.seo => StudioSingle(controller, 'seo', 'Search and sharing'),
    StudioPage.settings => _group([
      StudioPanel(
        title: 'Studio preferences',
        child: SwitchListTile(
          title: const Text('Dark dashboard'),
          value: widget.dark,
          onChanged: (_) => widget.onTheme(),
        ),
      ),
      StudioRecords(controller, 'navigation', 'Navigation links'),
      StudioRecords(controller, 'socials', 'Social links'),
      StudioSingle(controller, 'footer', 'Footer'),
    ]),
    _ => StudioRecords(controller, page.name, page.label),
  };

  Widget _group(List<Widget> children) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (final child in children)
        Padding(padding: const EdgeInsets.only(bottom: 14), child: child),
    ],
  );

  Widget _overview() {
    final doc = PortfolioContent(controller.draft!);
    final stats = [
      (
        'Projects',
        doc.rows('projects').length,
        Icons.grid_view,
        StudioPage.projects,
      ),
      (
        'Visible sections',
        doc.visible('sections').length,
        Icons.view_quilt_outlined,
        StudioPage.layout,
      ),
      (
        'Skills',
        doc.rows('skills').length,
        Icons.bolt_outlined,
        StudioPage.skills,
      ),
      (
        'Unread enquiries loaded',
        controller.lists['enquiries']!
            .where((item) => item['read'] != true)
            .length,
        Icons.mark_email_unread_outlined,
        StudioPage.contact,
      ),
    ];
    final theme = Theme.of(context);
    return _group([
      DecoratedBox(
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xff211b4b), Color(0xff493aa5)],
          ),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Padding(
          padding: const EdgeInsets.all(23),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                doc.group('profile').text('name'),
                style: theme.textTheme.headlineSmall?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                'Draft updated ${studioDate(controller.lastSaved)}',
                style: const TextStyle(color: Color(0xffe0dbff)),
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 9,
                runSpacing: 8,
                children: [
                  FilledButton.tonalIcon(
                    onPressed: () => widget.onRoute(StudioPage.appearance.path),
                    icon: const Icon(Icons.palette_outlined),
                    label: const Text('Appearance Studio'),
                  ),
                  FilledButton.tonalIcon(
                    onPressed: () => openPortfolioLink(context, '/'),
                    icon: const Icon(Icons.open_in_new),
                    label: const Text('View portfolio'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
      LayoutBuilder(
        builder: (context, bounds) {
          final columns = bounds.maxWidth >= 870
              ? 4
              : bounds.maxWidth >= 460
              ? 2
              : 1;
          const gap = 12.0;
          return Wrap(
            spacing: gap,
            runSpacing: gap,
            children: [
              for (final (label, count, icon, target) in stats)
                SizedBox(
                  width: (bounds.maxWidth - gap * (columns - 1)) / columns,
                  child: StudioPanel(
                    padding: 15,
                    child: InkWell(
                      onTap: () => widget.onRoute(target.path),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(icon, color: theme.colorScheme.primary),
                          const SizedBox(height: 10),
                          Text(
                            '$count',
                            style: theme.textTheme.headlineSmall?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          Text(label, style: theme.textTheme.bodySmall),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
      StudioPanel(
        title: 'Recent publishing activity',
        action: TextButton(
          onPressed: () => widget.onRoute(StudioPage.history.path),
          child: const Text('View history'),
        ),
        child: controller.lists['versions']!.isEmpty
            ? const StudioEmpty('No publishing activity yet.')
            : Column(
                children: [
                  for (final item in controller.lists['versions']!.take(5))
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: CircleAvatar(
                        backgroundColor: theme.colorScheme.primaryContainer,
                        child: const Icon(Icons.history),
                      ),
                      title: Text(versionTitle(item)),
                      subtitle: Text(studioDate(item.text('created_at'))),
                    ),
                ],
              ),
      ),
    ]);
  }
}

class _StudioSearch extends StatefulWidget {
  const _StudioSearch(this.draft);
  final Json draft;
  @override
  State<_StudioSearch> createState() => _StudioSearchState();
}

class _StudioSearchState extends State<_StudioSearch> {
  String term = '';
  @override
  Widget build(BuildContext context) {
    final results = <(String, StudioPage)>[
      for (final page in StudioPage.values) (page.label, page),
      for (final (group, field, page) in [
        ('projects', 'title', StudioPage.projects),
        ('skills', 'name', StudioPage.skills),
        ('experience', 'company', StudioPage.experience),
        ('education', 'title', StudioPage.education),
        ('certifications', 'title', StudioPage.certifications),
      ])
        if (term.isNotEmpty)
          for (final row in List<Json>.from(widget.draft[group] as List))
            (row.text(field), page),
    ].where((row) => row.$1.toLowerCase().contains(term)).take(20).toList();
    return AlertDialog(
      title: const Text('Search Portfolio Studio'),
      content: SizedBox(
        width: 470,
        height: 390,
        child: Column(
          children: [
            TextField(
              autofocus: true,
              decoration: const InputDecoration(
                labelText: 'Search pages and content',
                prefixIcon: Icon(Icons.search),
              ),
              onChanged: (value) =>
                  setState(() => term = value.trim().toLowerCase()),
              onSubmitted: (_) {
                if (results.isNotEmpty) {
                  Navigator.pop(context, results.first.$2.path);
                }
              },
            ),
            const SizedBox(height: 8),
            Expanded(
              child: results.isEmpty
                  ? const StudioEmpty('No matches found.')
                  : ListView(
                      children: [
                        for (final (label, page) in results)
                          ListTile(
                            leading: Icon(page.icon),
                            title: Text(label),
                            subtitle: label == page.label
                                ? null
                                : Text(page.label),
                            onTap: () => Navigator.pop(context, page.path),
                          ),
                      ],
                    ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Close'),
        ),
      ],
    );
  }
}
