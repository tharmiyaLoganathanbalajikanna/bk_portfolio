import 'dart:convert';
import 'dart:math';
import 'package:file_selector/file_selector.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import '../cms/content.dart';
import 'studio_api.dart';

class StudioField {
  StudioField(Json schema)
    : name = schema.text('key'),
      label = schema.text('label'),
      type = schema.text('type'),
      choices = List<Object>.from(schema['options'] as List);

  StudioField.custom(
    this.name,
    this.label,
    this.type, [
    this.choices = const [],
  ]);
  final String name;
  final String label;
  final String type;
  final List<Object> choices;

  Object get initial => switch (type) {
    'toggle' => false,
    'lines' || 'images' => <String>[],
    'number' || 'select' => choices.first,
    _ => '',
  };
}

class StudioSchema {
  StudioSchema(this.data);
  final Json data;
  Json get defaultTheme =>
      Map<String, dynamic>.from(data['defaultTheme'] as Json);
  Json get presets => data['presets'] as Json;
  Json get sections => data['sections'] as Json;
  List<StudioField> fields(String module, [String? group]) => List<Json>.from(
    group == null
        ? data[module] as List
        : (data[module] as Json)[group] as List,
  ).map(StudioField.new).toList();

  static Future<StudioSchema> load() async => StudioSchema(
    jsonDecode(await rootBundle.loadString('assets/studio/schema.json'))
        as Json,
  );
}

class StudioController extends ChangeNotifier {
  StudioController(this.api);
  final StudioApi api;
  final updates = ValueNotifier<int>(0);
  final libraryUpdates = ValueNotifier<int>(0);
  final lists = <String, List<Json>>{
    'media': [],
    'versions': [],
    'enquiries': [],
  };
  final more = <String, bool>{};
  final listErrors = <String, String>{};
  StudioSchema? schema;
  Json? draft;
  String? email;
  String? startupError;
  bool loading = false;
  bool busy = false;
  bool dirty = false;
  int revision = 0;
  int currentVersion = 0;
  int documentGeneration = 0;
  String lastSaved = '';
  bool _disposed = false;
  int _sessionGeneration = 0;

  Future<void> open() async {
    if (loading) return;
    loading = true;
    startupError = null;
    _notify();
    try {
      final user = await api.object('auth/session');
      await _openDocument(user.text('email'));
    } on StudioException catch (error) {
      if (error.status != 401) startupError = error.message;
    } catch (_) {
      startupError = 'The studio could not be loaded. Try again.';
    } finally {
      loading = false;
      _notify();
    }
  }

  Future<void> login(String address, String password) async {
    final user = await api.object(
      'auth/login',
      method: 'POST',
      data: {'email': address, 'password': password},
    );
    await _openDocument(user.text('email'));
    _notify();
  }

  Future<void> _openDocument(String address) async {
    schema ??= await StudioSchema.load();
    final state = await api.object('admin/content');
    if (_disposed) return;
    email = address;
    final session = ++_sessionGeneration;
    _takeState(state);
    await Future.wait(
      lists.keys.map((group) => loadList(group, session: session)),
    );
  }

  void changed() {
    final first = !dirty;
    dirty = true;
    updates.value++;
    if (first) _notify();
  }

  void _takeState(Json state) {
    draft = state['draft'] as Json;
    revision = state['revision'] as int;
    currentVersion = state['published_id'] as int;
    lastSaved = state.text('draft_updated_at');
    dirty = false;
    documentGeneration++;
  }

  Future<void> reload() async {
    _takeState(await api.object('admin/content'));
    _notify();
  }

  Future<void> transition(String action, {int? version}) async {
    if (busy) return;
    busy = true;
    _notify();
    try {
      final state = await api.object(
        'admin/content',
        method: 'POST',
        data: {
          'action': action,
          'revision': revision,
          'version': ?version,
          if (action == 'save' || action == 'publish') 'content': draft,
        },
      );
      _takeState(state);
      if (action == 'publish' || action == 'restore') {
        await loadList('versions', notify: false);
      }
    } finally {
      busy = false;
      _notify();
    }
  }

  Future<void> loadList(
    String group, {
    bool append = false,
    bool notify = true,
    int? session,
  }) async {
    final requestedSession = session ?? _sessionGeneration;
    try {
      final next = await api.page(group, append ? lists[group]!.length : 0);
      if (_disposed || requestedSession != _sessionGeneration) return;
      lists[group] = append ? [...lists[group]!, ...next] : next;
      more[group] = next.length == 50;
      listErrors.remove(group);
    } on StudioException catch (error) {
      if (_disposed || requestedSession != _sessionGeneration) return;
      listErrors[group] = error.message;
    }
    if (group == 'media' && !_disposed) libraryUpdates.value++;
    if (notify) _notify();
  }

  Future<Json> upload(XFile file) async {
    final row = await api.object('admin/media', method: 'POST', file: file);
    // Restart at the first server page so future offsets include the new record.
    await loadList('media');
    return row;
  }

  Future<void> deleteMedia(String id) async {
    await api.request('admin/media/$id', method: 'DELETE');
    await loadList('media');
  }

  Future<void> updateEnquiry(Json item, {bool remove = false}) async {
    await api.request(
      'admin/enquiries/${item.text('id')}',
      method: remove ? 'DELETE' : 'PATCH',
      data: remove ? null : {'read': item['read'] != true},
    );
    await loadList('enquiries');
  }

  Future<void> logout() async {
    await api.request('auth/logout', method: 'POST');
    _sessionGeneration++;
    email = null;
    draft = null;
    dirty = false;
    for (final group in lists.keys) {
      lists[group] = [];
    }
    _notify();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    updates.dispose();
    libraryUpdates.dispose();
    api.close();
    super.dispose();
  }
}

String newStudioId() {
  final random = Random.secure();
  final bytes = List<int>.generate(16, (_) => random.nextInt(256));
  bytes[6] = (bytes[6] & 0xf) | 0x40;
  bytes[8] = (bytes[8] & 0x3f) | 0x80;
  final hex = bytes
      .map((byte) => byte.toRadixString(16).padLeft(2, '0'))
      .join();
  return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
}
