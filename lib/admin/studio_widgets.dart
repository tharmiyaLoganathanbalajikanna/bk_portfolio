import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import '../cms/content.dart';
import '../widgets/portfolio_media.dart';
import 'studio_controller.dart';

Future<bool> studioConfirm(
  BuildContext context,
  String title,
  String explanation,
  String action,
) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(explanation),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(action),
          ),
        ],
      ),
    ) ??
    false;

void studioNotice(BuildContext context, String message) {
  if (!context.mounted) return;
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

class StudioPanel extends StatelessWidget {
  const StudioPanel({
    super.key,
    this.title,
    required this.child,
    this.action,
    this.padding = 22,
  });
  final String? title;
  final Widget child;
  final Widget? action;
  final double padding;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: theme.colorScheme.surface,
      shape: RoundedRectangleBorder(
        side: BorderSide(color: theme.colorScheme.outlineVariant),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Padding(
        padding: EdgeInsets.all(padding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (title != null || action != null) ...[
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 14,
                runSpacing: 10,
                children: [
                  if (title != null)
                    Text(title!, style: theme.textTheme.titleLarge),
                  ?action,
                ],
              ),
              const SizedBox(height: 17),
            ],
            child,
          ],
        ),
      ),
    );
  }
}

class StudioEmpty extends StatelessWidget {
  const StudioEmpty(
    this.message, {
    super.key,
    this.icon = Icons.inbox_outlined,
  });
  final String message;
  final IconData icon;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 30, horizontal: 12),
    child: Column(
      children: [
        Icon(icon, size: 34, color: Theme.of(context).colorScheme.primary),
        const SizedBox(height: 10),
        Text(message, textAlign: TextAlign.center),
      ],
    ),
  );
}

Future<Json?> studioUpload(
  BuildContext context,
  StudioController controller, {
  String kind = 'document',
}) async {
  const images = XTypeGroup(
    label: 'Images',
    extensions: ['png', 'jpg', 'jpeg', 'webp', 'gif', 'ico'],
    mimeTypes: [
      'image/png',
      'image/jpeg',
      'image/webp',
      'image/gif',
      'image/x-icon',
    ],
  );
  const pdf = XTypeGroup(
    label: 'PDF',
    extensions: ['pdf'],
    mimeTypes: ['application/pdf'],
  );
  try {
    final file = await openFile(
      acceptedTypeGroups: [
        if (kind != 'pdf') images,
        if (kind == 'pdf' || kind == 'document') pdf,
      ],
    );
    if (file == null) return null;
    final saved = await controller.upload(file);
    if (context.mounted) studioNotice(context, 'File uploaded.');
    return saved;
  } catch (error) {
    if (context.mounted) studioNotice(context, error.toString());
    return null;
  }
}

class StudioFields extends StatelessWidget {
  const StudioFields({
    super.key,
    required this.controller,
    required this.fields,
    required this.record,
  });
  final StudioController controller;
  final List<StudioField> fields;
  final Json record;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final narrow = constraints.maxWidth < 490;
      return Wrap(
        spacing: 14,
        runSpacing: 14,
        children: [
          for (final field in fields)
            SizedBox(
              width:
                  narrow ||
                      [
                        'long',
                        'lines',
                        'image',
                        'images',
                        'document',
                        'pdf',
                      ].contains(field.type)
                  ? constraints.maxWidth
                  : (constraints.maxWidth - 14) / 2,
              child: StudioInput(
                key: ValueKey(field.name),
                controller: controller,
                field: field,
                record: record,
              ),
            ),
        ],
      );
    },
  );
}

class StudioInput extends StatefulWidget {
  const StudioInput({
    super.key,
    required this.controller,
    required this.field,
    required this.record,
  });
  final StudioController controller;
  final StudioField field;
  final Json record;
  @override
  State<StudioInput> createState() => _StudioInputState();
}

class _StudioInputState extends State<StudioInput> {
  StudioField get field => widget.field;
  Object get value => widget.record[field.name] as Object? ?? field.initial;
  bool uploading = false;

  void change(Object next, {bool rebuild = true}) {
    widget.record[field.name] = next;
    widget.controller.changed();
    if (rebuild) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final label = field.label;
    switch (field.type) {
      case 'toggle':
        return SwitchListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 4),
          title: Text(label),
          value: value == true,
          onChanged: change,
        );
      case 'select':
      case 'category':
        final entries = <String, String>{
          if (field.type == 'category') ...{
            '': 'Uncategorized',
            for (final row in List<Json>.from(
              widget.controller.draft!['skillCategories'] as List,
            ))
              row.text('id'): row.text('name'),
          } else
            for (final option in field.choices.cast<String>())
              option:
                  widget.controller.schema!.sections[option] as String? ??
                  (option.isEmpty
                      ? 'None'
                      : option[0].toUpperCase() +
                            option.substring(1).replaceAll('_', ' ')),
        };
        return DropdownButtonFormField<String>(
          key: ValueKey(value),
          initialValue: entries.containsKey(value) ? value as String : null,
          isExpanded: true,
          decoration: InputDecoration(labelText: label),
          items: entries.entries
              .map(
                (item) => DropdownMenuItem(
                  value: item.key,
                  child: Text(item.value, overflow: TextOverflow.ellipsis),
                ),
              )
              .toList(),
          onChanged: (next) {
            if (next != null) change(next);
          },
        );
      case 'number':
        final min = field.choices.first as int;
        final max = field.choices.last as int;
        final number = (value as num).toInt();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('$label · $number'),
            Row(
              children: [
                Expanded(
                  child: Slider(
                    value: number.clamp(min, max).toDouble(),
                    min: min.toDouble(),
                    max: max.toDouble(),
                    divisions: max - min,
                    label: '$number',
                    semanticFormatterCallback: (value) =>
                        '$label ${value.round()}',
                    onChanged: (value) => change(value.round()),
                  ),
                ),
                IconButton(
                  tooltip: 'Decrease $label',
                  onPressed: number <= min ? null : () => change(number - 1),
                  icon: const Icon(Icons.remove),
                ),
                IconButton(
                  tooltip: 'Increase $label',
                  onPressed: number >= max ? null : () => change(number + 1),
                  icon: const Icon(Icons.add),
                ),
              ],
            ),
          ],
        );
      case 'color':
        final hex = value as String;
        final color = int.tryParse(hex.replaceFirst('#', ''), radix: 16);
        return TextFormField(
          key: ValueKey('color-${field.name}-$hex'),
          initialValue: hex,
          maxLength: 7,
          textCapitalization: TextCapitalization.characters,
          decoration: InputDecoration(
            labelText: label,
            counterText: '',
            suffixIcon: IconButton(
              tooltip: 'Pick $label',
              onPressed: () async {
                final selected = await showDialog<String>(
                  context: context,
                  builder: (context) =>
                      _ColorDialog(label, Color(0xff000000 | (color ?? 0))),
                );
                if (mounted && selected != null) change(selected);
              },
              icon: Icon(
                Icons.circle,
                color: color == null ? null : Color(0xff000000 | color),
              ),
            ),
          ),
          onChanged: (next) {
            if (RegExp(r'^#[0-9a-fA-F]{6}$').hasMatch(next)) {
              change(next.toLowerCase(), rebuild: false);
            }
          },
          autovalidateMode: AutovalidateMode.onUserInteraction,
          validator: (text) => RegExp(r'^#[0-9a-fA-F]{6}$').hasMatch(text ?? '')
              ? null
              : 'Enter a six-digit hex color.',
        );
      case 'image':
      case 'images':
      case 'document':
      case 'pdf':
        return _attachments(context);
      default:
        final lines = field.type == 'lines';
        final long = field.type == 'long';
        return TextFormField(
          initialValue: lines ? (value as List).join('\n') : value as String,
          decoration: InputDecoration(
            labelText: label,
            alignLabelWithHint: long || lines,
            helperText: lines ? 'One per line' : null,
            counterText: '',
          ),
          minLines: long
              ? 4
              : lines
              ? 3
              : 1,
          maxLines: long || lines ? 9 : 1,
          maxLength: long || lines ? 10000 : 500,
          keyboardType: field.type == 'email'
              ? TextInputType.emailAddress
              : field.type == 'link'
              ? TextInputType.url
              : TextInputType.text,
          autovalidateMode: AutovalidateMode.onUserInteraction,
          validator: (text) {
            if ((text ?? '').trim().isEmpty) return null;
            if (field.type == 'link' &&
                Uri.tryParse(text!)?.scheme != 'https') {
              return 'Use an HTTPS URL.';
            }
            if (field.type == 'email' &&
                !RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(text!)) {
              return 'Enter a valid email address.';
            }
            return null;
          },
          onChanged: (next) => change(
            lines
                ? next
                      .split('\n')
                      .map((line) => line.trim())
                      .where((line) => line.isNotEmpty)
                      .toList()
                : next,
            rebuild: false,
          ),
        );
    }
  }

  Widget _attachments(BuildContext context) {
    final multiple = field.type == 'images';
    final urls = multiple
        ? List<String>.from(value as List)
        : value == ''
        ? <String>[]
        : [value as String];
    bool accepts(Json row) {
      if (row['deleting'] == true) return false;
      return switch (field.type) {
        'pdf' => row.text('mime') == 'application/pdf',
        'document' => true,
        _ => row.text('mime').startsWith('image/'),
      };
    }

    void attach(String url) {
      change(multiple ? {...urls, url}.toList() : url);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(field.label, style: Theme.of(context).textTheme.titleSmall),
        const SizedBox(height: 8),
        for (var index = 0; index < urls.length; index++)
          Row(
            children: [
              Expanded(
                child: TextButton.icon(
                  onPressed: () => openPortfolioLink(context, urls[index]),
                  icon: const Icon(Icons.description_outlined),
                  label: Text(
                    _attachmentLabel(urls[index], index),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
              if (index > 0)
                IconButton(
                  tooltip: 'Move attachment up',
                  icon: const Icon(Icons.arrow_upward),
                  onPressed: () {
                    final moved = urls.removeAt(index);
                    urls.insert(index - 1, moved);
                    change(urls);
                  },
                ),
              IconButton(
                tooltip: 'Remove attachment',
                icon: const Icon(Icons.close),
                onPressed: () =>
                    change(multiple ? (urls..removeAt(index)) : ''),
              ),
            ],
          ),
        if (!multiple || urls.length < 12)
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton.icon(
                onPressed: uploading
                    ? null
                    : () async {
                        setState(() => uploading = true);
                        final file = await studioUpload(
                          context,
                          widget.controller,
                          kind: field.type,
                        );
                        if (!mounted) return;
                        setState(() => uploading = false);
                        if (file != null) attach('/media/${file.text('id')}');
                      },
                icon: const Icon(Icons.upload_file_outlined),
                label: Text(uploading ? 'Uploading…' : 'Upload'),
              ),
              TextButton.icon(
                onPressed: () async {
                  final selected = await showDialog<String>(
                    context: context,
                    builder: (context) =>
                        _MediaPicker(widget.controller, accepts),
                  );
                  if (mounted && selected != null) attach(selected);
                },
                icon: const Icon(Icons.perm_media_outlined),
                label: const Text('Media library'),
              ),
            ],
          ),
      ],
    );
  }

  String _attachmentLabel(String url, int index) {
    for (final file in widget.controller.lists['media']!) {
      if ('/media/${file.text('id')}' == url) return file.text('name');
    }
    return '${field.label} ${index + 1}';
  }
}

class _MediaPicker extends StatelessWidget {
  const _MediaPicker(this.controller, this.accepts);
  final StudioController controller;
  final bool Function(Json) accepts;
  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Choose a file'),
    content: SizedBox(
      width: 400,
      height: 320,
      child: ValueListenableBuilder(
        valueListenable: controller.libraryUpdates,
        builder: (context, _, child) {
          final items = controller.lists['media']!.where(accepts).toList();
          return ListView(
            children: [
              if (items.isEmpty)
                const StudioEmpty('No compatible files on this page.'),
              for (final file in items)
                ListTile(
                  title: Text(file.text('name')),
                  leading: Icon(
                    file.text('mime').startsWith('image/')
                        ? Icons.image_outlined
                        : Icons.picture_as_pdf_outlined,
                  ),
                  onTap: () =>
                      Navigator.pop(context, '/media/${file.text('id')}'),
                ),
              if (controller.more['media'] == true)
                TextButton(
                  onPressed: () => controller.loadList('media', append: true),
                  child: const Text('Load more files'),
                ),
            ],
          );
        },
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

class _ColorDialog extends StatefulWidget {
  const _ColorDialog(this.label, this.color);
  final String label;
  final Color color;
  @override
  State<_ColorDialog> createState() => _ColorDialogState();
}

class _ColorDialogState extends State<_ColorDialog> {
  late Color color = widget.color;
  String get hex =>
      '#${(color.toARGB32() & 0xffffff).toRadixString(16).padLeft(6, '0')}';
  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.label),
    content: SizedBox(
      width: 320,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(8),
            ),
            child: const SizedBox(height: 44, width: double.infinity),
          ),
          const SizedBox(height: 6),
          Text(hex),
          for (final (index, label) in ['Red', 'Green', 'Blue'].indexed)
            Row(
              children: [
                SizedBox(width: 52, child: Text(label)),
                Expanded(
                  child: Slider(
                    value: [color.r, color.g, color.b][index] * 255,
                    max: 255,
                    divisions: 255,
                    semanticFormatterCallback: (value) =>
                        '$label ${value.round()}',
                    onChanged: (value) => setState(() {
                      color = color.withValues(
                        red: index == 0 ? value / 255 : null,
                        green: index == 1 ? value / 255 : null,
                        blue: index == 2 ? value / 255 : null,
                      );
                    }),
                  ),
                ),
              ],
            ),
        ],
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancel'),
      ),
      FilledButton(
        onPressed: () => Navigator.pop(context, hex),
        child: const Text('Apply color'),
      ),
    ],
  );
}

class StudioMark extends StatelessWidget {
  const StudioMark({super.key, this.rail = false, this.compact = false});
  final bool rail;
  final bool compact;
  @override
  Widget build(BuildContext context) => Row(
    children: [
      Container(
        width: 39,
        height: 39,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: const Color(0xff6054cf),
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Text(
          'BK',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800),
        ),
      ),
      if (!compact) ...[
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            'Portfolio Studio',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              color: rail ? Colors.white : null,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ],
    ],
  );
}
