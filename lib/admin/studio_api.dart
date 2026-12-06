import 'dart:convert';
import 'package:file_selector/file_selector.dart';
import 'package:http/http.dart' as http;
import '../cms/content.dart';

class StudioException implements Exception {
  const StudioException(this.status, this.message);
  final int status;
  final String message;
  @override
  String toString() => message;
}

class StudioApi {
  StudioApi({http.Client? client, Uri? origin})
    : _client = client ?? http.Client(),
      _origin = origin ?? Uri.base;

  final http.Client _client;
  final Uri _origin;
  Future<Object?>? _refresh;

  Future<Object?> request(
    String path, {
    String method = 'GET',
    Json? data,
    XFile? file,
    bool retry = true,
  }) async {
    final request = http.Request(method, _origin.resolve('/api/cms/$path'));
    if (data != null) {
      request.headers['content-type'] = 'application/json';
      request.bodyBytes = utf8.encode(jsonEncode(data));
    }
    if (file != null) {
      if (await file.length() > 4 * 1024 * 1024) {
        throw const StudioException(413, 'Choose a file of 4 MiB or less.');
      }
      const types = {
        'png': 'image/png',
        'jpg': 'image/jpeg',
        'jpeg': 'image/jpeg',
        'webp': 'image/webp',
        'gif': 'image/gif',
        'ico': 'image/x-icon',
        'pdf': 'application/pdf',
      };
      request.headers['content-type'] =
          types[file.name.split('.').last.toLowerCase()] ??
          'application/octet-stream';
      request.headers['x-file-name'] = Uri.encodeComponent(file.name);
      request.bodyBytes = await file.readAsBytes();
    }
    final http.Response response;
    try {
      response = await _client
          .send(request)
          .then(http.Response.fromStream)
          .timeout(const Duration(seconds: 25));
    } catch (_) {
      throw const StudioException(
        0,
        'The portfolio service is unreachable. Try again.',
      );
    }
    if (response.statusCode == 204) return null;
    Object? body;
    try {
      body = jsonDecode(utf8.decode(response.bodyBytes));
    } on FormatException {
      body = null;
    }
    if (response.statusCode == 401 &&
        retry &&
        (path.startsWith('admin/') || path == 'auth/session')) {
      await (_refresh ??= this
          .request('auth/refresh', method: 'POST', data: {}, retry: false)
          .whenComplete(() => _refresh = null));
      return this.request(
        path,
        method: method,
        data: data,
        file: file,
        retry: false,
      );
    }
    if (response.statusCode < 200 || response.statusCode > 299) {
      throw StudioException(
        response.statusCode,
        body is Json
            ? body.text('error')
            : 'The portfolio service could not complete the request.',
      );
    }
    return body;
  }

  Future<Json> object(
    String path, {
    String method = 'GET',
    Json? data,
    XFile? file,
  }) async =>
      await request(path, method: method, data: data, file: file) as Json;

  Future<List<Json>> page(String group, int offset) async =>
      List<Json>.from(await request('admin/$group?offset=$offset') as List);

  void close() => _client.close();
}
