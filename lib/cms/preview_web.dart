import 'dart:convert';
import 'dart:js_interop';
import 'package:web/web.dart' as web;
import 'content.dart';

PortfolioContent? initialWebContent() {
  final snapshot = web.document
      .getElementById('portfolio-snapshot')
      ?.textContent;
  if (snapshot == null || snapshot.isEmpty) return null;
  return PortfolioContent.fromSnapshot(snapshot);
}

void Function() listenForPreview(void Function(PortfolioContent) onUpdate) {
  final listener = ((web.Event event) {
    final detail = (event as web.CustomEvent).detail;
    if (detail == null || !detail.typeofEquals('string')) return;
    final input = jsonDecode((detail as JSString).toDart) as Json;
    if (input['schemaVersion'] == 1) onUpdate(PortfolioContent(input));
  }).toJS;
  web.window.addEventListener('portfolio-preview', listener);
  web.window.parent?.postMessage(
    'portfolio-ready'.toJS,
    web.window.location.origin.toJS,
  );
  return () => web.window.removeEventListener('portfolio-preview', listener);
}
