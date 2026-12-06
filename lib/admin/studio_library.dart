import 'package:flutter/material.dart';
import '../cms/content.dart';
import '../widgets/portfolio_media.dart';
import 'studio_controller.dart';
import 'studio_widgets.dart';

String versionTitle(Json row) =>
    'Version ${row['id']} · ${switch (row.text('reason')) {
      'migration' => 'Portfolio migration',
      'restore' => 'Restored version',
      _ => 'Published',
    }}';

String studioDate(String value) {
  final date = DateTime.tryParse(value)?.toLocal();
  if (date == null) return '';
  String pad(int value) => value.toString().padLeft(2, '0');
  return '${pad(date.day)}/${pad(date.month)}/${date.year} · ${pad(date.hour)}:${pad(date.minute)}';
}

class StudioLibrary extends StatefulWidget {
  const StudioLibrary(this.controller, this.group, {super.key});
  final StudioController controller;
  final String group;
  @override
  State<StudioLibrary> createState() => _StudioLibraryState();
}

class _StudioLibraryState extends State<StudioLibrary> {
  String filter = '';
  String kind = 'All';
  String order = 'Newest';
  int page = 0;
  bool loading = false;
  StudioController get controller => widget.controller;
  String get group => widget.group;
  String title(Json item) =>
      group == 'versions' ? versionTitle(item) : item.text('name');

  Future<void> action(Future<void> Function() operation, String message) async {
    if (loading) return;
    setState(() => loading = true);
    try {
      await operation();
      if (mounted && message.isNotEmpty) studioNotice(context, message);
    } catch (error) {
      if (mounted) studioNotice(context, error.toString());
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final filters = switch (group) {
      'media' => ['All', 'Images', 'PDF'],
      'enquiries' => ['All', 'Unread', 'Read'],
      _ => ['All', 'Published', 'Restored'],
    };
    final records = controller.lists[group]!.where((item) {
      if (!'${title(item)} ${item.text('email')} ${item.text('message')}'
          .toLowerCase()
          .contains(filter)) {
        return false;
      }
      return switch (kind) {
        'Images' => item.text('mime').startsWith('image/'),
        'PDF' => item.text('mime') == 'application/pdf',
        'Unread' => item['read'] != true,
        'Read' => item['read'] == true,
        'Published' => item.text('reason') == 'publish',
        'Restored' => item.text('reason') == 'restore',
        _ => true,
      };
    }).toList();
    records.sort(
      (a, b) => switch (order) {
        'Oldest' => a.text('created_at').compareTo(b.text('created_at')),
        'Name' => title(a).toLowerCase().compareTo(title(b).toLowerCase()),
        _ => b.text('created_at').compareTo(a.text('created_at')),
      },
    );
    const pageSize = 8;
    final current = page.clamp(
      0,
      records.isEmpty ? 0 : (records.length - 1) ~/ pageSize,
    );
    final visible = records.skip(current * pageSize).take(pageSize);
    final heading = switch (group) {
      'media' => 'Uploaded files',
      'enquiries' => 'Inbox',
      _ => 'Published versions',
    };
    return StudioPanel(
      title: heading,
      action: group == 'media'
          ? FilledButton.icon(
              onPressed: loading
                  ? null
                  : () => action(() async {
                      await studioUpload(context, controller);
                    }, ''),
              icon: const Icon(Icons.upload_outlined),
              label: const Text('Upload file'),
            )
          : group == 'versions'
          ? TextButton(
              onPressed: loading
                  ? null
                  : () async {
                      if (!await studioConfirm(
                            context,
                            'Discard the draft?',
                            'The published portfolio will replace your working draft.',
                            'Discard draft',
                          ) ||
                          !mounted) {
                        return;
                      }
                      await action(
                        () => controller.transition('discard'),
                        'Draft discarded.',
                      );
                    },
              child: const Text('Discard draft'),
            )
          : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: 10,
            runSpacing: 12,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              SizedBox(
                width: 240,
                child: TextField(
                  decoration: InputDecoration(
                    labelText: 'Search $group',
                    prefixIcon: const Icon(Icons.search),
                  ),
                  onChanged: (text) => setState(() {
                    filter = text.toLowerCase().trim();
                    page = 0;
                  }),
                ),
              ),
              SizedBox(
                width: 140,
                child: DropdownButtonFormField(
                  initialValue: order,
                  decoration: const InputDecoration(labelText: 'Sort by'),
                  items: ['Newest', 'Oldest', 'Name']
                      .map(
                        (option) => DropdownMenuItem(
                          value: option,
                          child: Text(option),
                        ),
                      )
                      .toList(),
                  onChanged: (value) => setState(() {
                    order = value!;
                    page = 0;
                  }),
                ),
              ),
              for (final option in filters)
                FilterChip(
                  label: Text(option),
                  selected: kind == option,
                  onSelected: (_) => setState(() {
                    kind = option;
                    page = 0;
                  }),
                ),
            ],
          ),
          const SizedBox(height: 15),
          if (loading) const LinearProgressIndicator(minHeight: 2),
          if (controller.listErrors[group] case final error?)
            Row(
              children: [
                Expanded(child: Text(error)),
                TextButton(
                  onPressed: loading
                      ? null
                      : () => action(() => controller.loadList(group), ''),
                  child: const Text('Retry'),
                ),
              ],
            ),
          if (records.isEmpty) const StudioEmpty('No matching records.'),
          for (final item in visible) ...[
            _row(context, item),
            const Divider(height: 12),
          ],
          const SizedBox(height: 10),
          Wrap(
            spacing: 5,
            runSpacing: 8,
            alignment: WrapAlignment.end,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (records.isNotEmpty)
                Text(
                  '${current * pageSize + 1}–${((current + 1) * pageSize).clamp(0, records.length)} of ${records.length} loaded',
                ),
              IconButton(
                tooltip: 'Previous page',
                onPressed: current == 0
                    ? null
                    : () => setState(() => page = current - 1),
                icon: const Icon(Icons.chevron_left),
              ),
              IconButton(
                tooltip: 'Next page',
                onPressed: (current + 1) * pageSize >= records.length
                    ? null
                    : () => setState(() => page = current + 1),
                icon: const Icon(Icons.chevron_right),
              ),
              if (controller.more[group] == true)
                TextButton(
                  onPressed: loading
                      ? null
                      : () => action(
                          () => controller.loadList(group, append: true),
                          '',
                        ),
                  child: const Text('Load more'),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _row(BuildContext context, Json item) {
    final id = item.text('id');
    final date = studioDate(item.text('created_at'));
    final label = title(item);
    final actions = <Widget>[];
    Widget? detail;
    if (group == 'media') {
      actions.addAll([
        if (item['deleting'] != true)
          TextButton(
            onPressed: () => openPortfolioLink(context, '/media/$id'),
            child: const Text('Open'),
          ),
        IconButton(
          tooltip: 'Delete $label',
          onPressed: loading
              ? null
              : () async {
                  if (!await studioConfirm(
                        context,
                        'Delete $label?',
                        'Files referenced by saved versions remain in the library.',
                        'Delete',
                      ) ||
                      !mounted) {
                    return;
                  }
                  await action(
                    () => controller.deleteMedia(id),
                    'File deleted.',
                  );
                },
          icon: const Icon(Icons.delete_outline),
        ),
      ]);
      if (item.text('mime').startsWith('image/') && item['deleting'] != true) {
        detail = SizedBox(
          width: 42,
          height: 42,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: PortfolioImage('/media/$id', label: label),
          ),
        );
      }
    } else if (group == 'enquiries') {
      actions.addAll([
        TextButton(
          onPressed: loading
              ? null
              : () => action(
                  () => controller.updateEnquiry(item),
                  'Enquiry updated.',
                ),
          child: Text(item['read'] == true ? 'Mark unread' : 'Mark read'),
        ),
        IconButton(
          tooltip: 'Delete enquiry',
          onPressed: loading
              ? null
              : () async {
                  if (!await studioConfirm(
                        context,
                        'Delete this enquiry?',
                        'The message will be removed from your inbox.',
                        'Delete',
                      ) ||
                      !mounted) {
                    return;
                  }
                  await action(
                    () => controller.updateEnquiry(item, remove: true),
                    'Enquiry deleted.',
                  );
                },
          icon: const Icon(Icons.delete_outline),
        ),
      ]);
    } else if (item['id'] == controller.currentVersion) {
      actions.add(const Chip(label: Text('Live')));
    } else {
      actions.add(
        TextButton(
          onPressed: loading
              ? null
              : () async {
                  if (!await studioConfirm(
                        context,
                        'Restore $label?',
                        'This publishes the selected snapshot and replaces your draft.',
                        'Restore and publish',
                      ) ||
                      !mounted) {
                    return;
                  }
                  await action(
                    () => controller.transition(
                      'restore',
                      version: item['id'] as int,
                    ),
                    'Version restored and published.',
                  );
                },
          child: const Text('Restore'),
        ),
      );
    }
    return LayoutBuilder(
      builder: (context, bounds) {
        final text = Row(
          children: [
            if (detail != null) ...[detail, const SizedBox(width: 10)],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: Theme.of(context).textTheme.titleSmall),
                  Text(
                    group == 'media'
                        ? '${((item['size'] as num) / 1024).toStringAsFixed(1)} KiB · $date'
                        : date,
                  ),
                  if (group == 'enquiries') ...[
                    TextButton(
                      onPressed: () => openPortfolioLink(
                        context,
                        Uri(
                          scheme: 'mailto',
                          path: item.text('email'),
                        ).toString(),
                      ),
                      child: Text(item.text('email')),
                    ),
                    SelectableText(item.text('message')),
                  ],
                ],
              ),
            ),
          ],
        );
        final buttons = Wrap(
          spacing: 4,
          runSpacing: 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: actions,
        );
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 5),
          child: bounds.maxWidth < 570
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [text, buttons],
                )
              : Row(
                  children: [
                    Expanded(child: text),
                    const SizedBox(width: 10),
                    buttons,
                  ],
                ),
        );
      },
    );
  }
}
