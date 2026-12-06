import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:responsive_framework/responsive_framework.dart';
import '../cms/content.dart';
import '../core/constants/breakpoints.dart';
import '../core/theme/app_theme.dart';
import '../screens/home/home_screen.dart';
import '../widgets/portfolio_media.dart';
import 'studio_controller.dart';
import 'studio_widgets.dart';

class StudioSingle extends StatelessWidget {
  const StudioSingle(
    this.controller,
    this.group,
    this.title, {
    super.key,
    this.include,
    this.exclude = const {},
  });
  final StudioController controller;
  final String group;
  final String title;
  final Set<String>? include;
  final Set<String> exclude;
  @override
  Widget build(BuildContext context) => StudioPanel(
    title: title,
    child: StudioFields(
      controller: controller,
      record: controller.draft![group] as Json,
      fields: controller.schema!
          .fields('single', group)
          .where(
            (field) =>
                (include == null || include!.contains(field.name)) &&
                !exclude.contains(field.name),
          )
          .toList(),
    ),
  );
}

class StudioRecords extends StatefulWidget {
  const StudioRecords(this.controller, this.group, this.title, {super.key});
  final StudioController controller;
  final String group;
  final String title;
  @override
  State<StudioRecords> createState() => _StudioRecordsState();
}

class _StudioRecordsState extends State<StudioRecords> {
  String? added;
  StudioController get controller => widget.controller;
  bool get section => widget.group == 'sections';
  List get rows => controller.draft![widget.group] as List;
  List<StudioField> get fields => section
      ? [
          ...controller.schema!.fields('sectionFields'),
          for (final device in ['mobile', 'tablet', 'desktop'])
            StudioField.custom(
              device,
              '${device[0].toUpperCase()}${device.substring(1)} layout',
              'select',
              ['default', 'wide', 'compact', 'centered'],
            ),
        ]
      : controller.schema!.fields('collections', widget.group);

  void move(int from, int to) {
    if (from < 0 || to < 0 || to >= rows.length || from == to) return;
    setState(() => rows.insert(to, rows.removeAt(from)));
    controller.changed();
  }

  @override
  Widget build(BuildContext context) {
    final fields = this.fields;
    final theme = Theme.of(context);
    return StudioPanel(
      title: widget.title,
      action: section
          ? null
          : FilledButton.tonalIcon(
              onPressed: rows.length >= 100
                  ? null
                  : () {
                      final id = newStudioId();
                      setState(() {
                        added = id;
                        rows.add({
                          'id': id,
                          'visible': true,
                          for (final field in fields) field.name: field.initial,
                        });
                      });
                      controller.changed();
                    },
              icon: const Icon(Icons.add),
              label: const Text('Add item'),
            ),
      child: rows.isEmpty
          ? const StudioEmpty('No items yet.')
          : ReorderableListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              buildDefaultDragHandles: false,
              itemCount: rows.length,
              onReorderItem: move,
              itemBuilder: (context, index) {
                final item = rows[index] as Json;
                final id = item.text('id');
                final name = section
                    ? controller.schema!.sections.text(id)
                    : item.text(fields.first.name);
                final title = name.isEmpty ? 'New item' : name;
                return Padding(
                  key: ValueKey(id),
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Material(
                    color: theme.colorScheme.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(12),
                    child: ExpansionTile(
                      key: PageStorageKey(id),
                      initiallyExpanded: id == added,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      collapsedShape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      leading: ReorderableDragStartListener(
                        index: index,
                        child: Tooltip(
                          message: 'Drag to reorder $title',
                          child: const SizedBox(
                            width: 34,
                            height: 44,
                            child: Icon(Icons.drag_indicator),
                          ),
                        ),
                      ),
                      title: Text(title),
                      subtitle: item['visible'] == true
                          ? null
                          : const Text('Hidden from portfolio'),
                      childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
                      children: [
                        Wrap(
                          alignment: WrapAlignment.start,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: 4,
                          runSpacing: 4,
                          children: [
                            IconButton(
                              tooltip: 'Move $title up',
                              onPressed: index > 0
                                  ? () => move(index, index - 1)
                                  : null,
                              icon: const Icon(Icons.arrow_upward),
                            ),
                            IconButton(
                              tooltip: 'Move $title down',
                              onPressed: index + 1 < rows.length
                                  ? () => move(index, index + 1)
                                  : null,
                              icon: const Icon(Icons.arrow_downward),
                            ),
                            FilterChip(
                              label: const Text('Visible'),
                              selected: item['visible'] == true,
                              onSelected: (visible) {
                                setState(() => item['visible'] = visible);
                                controller.changed();
                              },
                            ),
                            if (!section)
                              TextButton.icon(
                                onPressed: () async {
                                  if (!await studioConfirm(
                                        context,
                                        'Delete $title?',
                                        'This removes the item from your draft.',
                                        'Delete',
                                      ) ||
                                      !mounted) {
                                    return;
                                  }
                                  setState(() {
                                    rows.remove(item);
                                    if (widget.group == 'skillCategories') {
                                      for (final skill
                                          in controller.draft!['skills']
                                              as List) {
                                        if (skill['category'] == id) {
                                          skill['category'] = '';
                                        }
                                      }
                                    }
                                  });
                                  controller.changed();
                                },
                                icon: const Icon(Icons.delete_outline),
                                label: const Text('Delete'),
                              ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        StudioFields(
                          controller: controller,
                          fields: fields,
                          record: item,
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }
}

const studioLayoutFields = {
  'siteLayout',
  'navPosition',
  'navbar',
  'hero',
  'projectLayout',
  'experienceLayout',
  'skillsLayout',
  'mobileColumns',
  'tabletColumns',
  'desktopColumns',
};

class AppearanceStudio extends StatefulWidget {
  const AppearanceStudio(this.controller, {super.key, this.layout = false});
  final StudioController controller;
  final bool layout;
  @override
  State<AppearanceStudio> createState() => _AppearanceStudioState();
}

class _AppearanceStudioState extends State<AppearanceStudio> {
  int device = 0;
  int editor = 0;
  int generation = 0;
  StudioController get controller => widget.controller;
  Json get draft => controller.draft!;
  Json get theme => draft['theme'] as Json;
  List<Json> get saved => (draft['savedThemes'] as List).cast<Json>();

  void apply(Json replacement) {
    setState(() {
      draft['theme'] = replacement;
      generation++;
    });
    controller.changed();
  }

  Future<void> saveTheme() async {
    final name = await showDialog<String>(
      context: context,
      builder: (context) => const _ThemeName(),
    );
    if (!mounted || name == null) return;
    final index = saved.indexWhere((item) => item.text('name') == name);
    if (index < 0 && saved.length >= 20) {
      studioNotice(context, 'You can save up to 20 custom themes.');
      return;
    }
    if (index >= 0 &&
        !await studioConfirm(
          context,
          'Replace $name?',
          'This updates that saved theme in the draft.',
          'Replace',
        )) {
      return;
    }
    if (!mounted) return;
    final entry = {'name': name, 'theme': Map<String, dynamic>.from(theme)};
    setState(() {
      if (index < 0) {
        saved.add(entry);
      } else {
        saved[index] = entry;
      }
    });
    controller.changed();
    studioNotice(context, 'Theme saved in the working draft.');
  }

  @override
  Widget build(BuildContext context) {
    final schema = controller.schema!;
    final fields = schema
        .fields('themeFields')
        .where(
          (field) => studioLayoutFields.contains(field.name) == widget.layout,
        )
        .toList();
    return LayoutBuilder(
      builder: (context, constraints) {
        final split = constraints.maxWidth >= 840;
        final controls = Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (!widget.layout) ...[
              StudioPanel(
                title: 'Theme presets',
                padding: 17,
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final entry in schema.presets.entries)
                      ActionChip(
                        avatar: CircleAvatar(
                          backgroundColor: _presetColor(
                            schema.defaultTheme,
                            entry.value as Json,
                          ),
                          radius: 6,
                        ),
                        label: Text(entry.key),
                        onPressed: () => apply({
                          ...schema.defaultTheme,
                          ...entry.value as Json,
                          'logo': theme['logo'],
                        }),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              StudioPanel(
                title: 'Custom themes',
                padding: 17,
                action: TextButton.icon(
                  onPressed: saveTheme,
                  icon: const Icon(Icons.bookmark_add_outlined),
                  label: const Text('Save theme'),
                ),
                child: saved.isEmpty
                    ? const Text('Your saved themes will appear here.')
                    : Column(
                        children: [
                          for (final item in saved)
                            ListTile(
                              contentPadding: EdgeInsets.zero,
                              title: Text(item.text('name')),
                              onTap: () => apply(
                                Map<String, dynamic>.from(
                                  item['theme'] as Json,
                                ),
                              ),
                              trailing: IconButton(
                                tooltip: 'Delete ${item.text('name')}',
                                icon: const Icon(Icons.delete_outline),
                                onPressed: () async {
                                  if (!await studioConfirm(
                                        context,
                                        'Delete ${item.text('name')}?',
                                        'The theme will be removed from your draft.',
                                        'Delete',
                                      ) ||
                                      !mounted) {
                                    return;
                                  }
                                  setState(() => saved.remove(item));
                                  controller.changed();
                                },
                              ),
                            ),
                        ],
                      ),
              ),
              const SizedBox(height: 14),
            ],
            StudioPanel(
              title: widget.layout ? 'Page structure' : 'Design controls',
              padding: 17,
              action: widget.layout
                  ? null
                  : TextButton.icon(
                      onPressed: () => apply(schema.defaultTheme),
                      icon: const Icon(Icons.restart_alt),
                      label: const Text('Reset'),
                    ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  StudioFields(
                    key: ValueKey('fields-$generation'),
                    controller: controller,
                    fields: fields,
                    record: theme,
                  ),
                  if (!widget.layout) ...[
                    const Divider(height: 30),
                    StudioInput(
                      controller: controller,
                      field: schema
                          .fields('single', 'seo')
                          .firstWhere((field) => field.name == 'favicon'),
                      record: draft['seo'] as Json,
                    ),
                  ],
                ],
              ),
            ),
            if (widget.layout) ...[
              const SizedBox(height: 14),
              StudioRecords(
                controller,
                'sections',
                'Section order and visibility',
              ),
            ],
          ],
        );
        final preview = StudioPanel(
          title: 'Live portfolio',
          padding: 16,
          action: TextButton.icon(
            onPressed: () => openPortfolioLink(context, '/admin/preview'),
            icon: const Icon(Icons.open_in_new),
            label: const Text('Saved preview'),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final (index, label) in [
                    'Desktop',
                    'Tablet',
                    'Mobile',
                  ].indexed)
                    ChoiceChip(
                      label: Text(label),
                      selected: device == index,
                      onSelected: (_) => setState(() => device = index),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              ValueListenableBuilder(
                valueListenable: controller.updates,
                builder: (context, _, child) => _PortfolioPreview(
                  content: PortfolioContent(draft),
                  device: device,
                ),
              ),
            ],
          ),
        );
        if (!split) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                spacing: 8,
                children: [
                  ChoiceChip(
                    label: const Text('Controls'),
                    selected: editor == 0,
                    onSelected: (_) => setState(() => editor = 0),
                  ),
                  ChoiceChip(
                    label: const Text('Live preview'),
                    selected: editor == 1,
                    onSelected: (_) => setState(() => editor = 1),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              editor == 0 ? controls : preview,
            ],
          );
        }
        return SizedBox(
          height: (MediaQuery.sizeOf(context).height - 154).clamp(430, 1100),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: (constraints.maxWidth * .43).clamp(360, 560),
                child: SingleChildScrollView(primary: false, child: controls),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: SingleChildScrollView(primary: false, child: preview),
              ),
            ],
          ),
        );
      },
    );
  }

  Color _presetColor(Json defaults, Json preset) => Color(
    0xff000000 |
        int.parse(
          (preset['primary'] as String? ?? defaults.text('primary')).substring(
            1,
          ),
          radix: 16,
        ),
  );
}

class _ThemeName extends StatefulWidget {
  const _ThemeName();
  @override
  State<_ThemeName> createState() => _ThemeNameState();
}

class _ThemeNameState extends State<_ThemeName> {
  String name = '';
  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Save custom theme'),
    content: TextField(
      autofocus: true,
      maxLength: 70,
      onChanged: (value) => setState(() => name = value.trim()),
      decoration: const InputDecoration(labelText: 'Theme name'),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancel'),
      ),
      FilledButton(
        onPressed: name.isEmpty ? null : () => Navigator.pop(context, name),
        child: const Text('Save'),
      ),
    ],
  );
}

class _PortfolioPreview extends StatelessWidget {
  const _PortfolioPreview({required this.content, required this.device});
  final PortfolioContent content;
  final int device;
  @override
  Widget build(BuildContext context) {
    final settings = content.group('theme');
    final brightness = switch (settings.text('mode')) {
      'light' => Brightness.light,
      'system' => MediaQuery.platformBrightnessOf(context),
      _ => Brightness.dark,
    };
    final (width, height) = [
      (1440.0, 1000.0),
      (768.0, 1000.0),
      (390.0, 760.0),
    ][device];
    final favicon = content.group('seo').text('favicon');
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(9),
        child: Column(
          children: [
            Row(
              children: [
                const Icon(Icons.language, size: 16),
                const SizedBox(width: 7),
                if (favicon.isNotEmpty)
                  SizedBox(
                    width: 18,
                    height: 18,
                    child: PortfolioImage(favicon, label: 'Draft favicon'),
                  ),
                const SizedBox(width: 5),
                Expanded(
                  child: Text(
                    content.group('seo').text('title'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Text(
                  '${width.round()} px',
                  style: Theme.of(context).textTheme.labelSmall,
                ),
              ],
            ),
            const SizedBox(height: 8),
            LayoutBuilder(
              builder: (context, constraints) {
                final scale = (constraints.maxWidth / width).clamp(.12, 1.0);
                return Align(
                  alignment: Alignment.topCenter,
                  child: SizedBox(
                    width: width * scale,
                    height: height * scale,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: FittedBox(
                        alignment: Alignment.topLeft,
                        child: SizedBox(
                          width: width,
                          height: height,
                          child: MediaQuery(
                            data: MediaQuery.of(
                              context,
                            ).copyWith(size: Size(width, height)),
                            child: Theme(
                              data: PortfolioTheme(
                                settings,
                                brightness,
                              ).materialTheme(),
                              child: ResponsiveBreakpoints.builder(
                                breakpoints: AppBreakpoints.ranges,
                                child: ExcludeSemantics(
                                  child: HomeScreen(
                                    content: _draftView(content),
                                    live: false,
                                    preview: true,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  PortfolioContent _draftView(PortfolioContent original) {
    // The public renderer receives a copy so editable collections can change in place.
    return PortfolioContent(jsonDecode(jsonEncode(original.data)) as Json);
  }
}
