import 'dart:convert';
import 'package:http/http.dart' as http;

typedef Json = Map<String, dynamic>;

class PortfolioContent {
  const PortfolioContent(this.data, {this.connected = false, this.version});
  final Json data;
  final bool connected;
  final Object? version;

  Json group(String key) => data[key] as Json;
  List<Json> rows(String key) => List<Json>.from(data[key] as List);
  List<Json> visible(String key) =>
      rows(key).where((item) => item['visible'] == true).toList();

  factory PortfolioContent.fromSnapshot(String json) {
    final snapshot = jsonDecode(json) as Json;
    return PortfolioContent(
      snapshot['content'] as Json,
      connected: snapshot['connected'] == true,
      version: (snapshot['version'] as Json?)?['id'],
    );
  }

  static Future<PortfolioContent> load({required bool preview}) async {
    final route = preview ? 'preview' : 'public';
    final response = await http
        .get(Uri.base.resolve('/api/cms/$route'))
        .timeout(const Duration(seconds: 10));
    if (response.statusCode != 200) throw StateError('Portfolio unavailable.');
    return PortfolioContent.fromSnapshot(response.body);
  }

  static Future<void> enquire(Json data) async {
    final response = await http
        .post(
          Uri.base.resolve('/api/cms/contact'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode(data),
        )
        .timeout(const Duration(seconds: 20));
    if (response.statusCode == 429) {
      throw StateError('Too many messages. Please try again later.');
    }
    if (response.statusCode != 204) {
      throw StateError('Message could not be sent. Please try again.');
    }
  }
}

extension ContentFields on Json {
  String text(String key) => (this[key] as String?) ?? '';
  List<String> strings(String key) =>
      List<String>.from(this[key] as List? ?? []);
}
