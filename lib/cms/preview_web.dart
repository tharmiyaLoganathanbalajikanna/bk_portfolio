import 'dart:js_interop';
import 'package:flutter_web_plugins/url_strategy.dart';
import 'package:web/web.dart' as web;
import 'content.dart';

PortfolioContent? initialWebContent() {
  final snapshot = web.document
      .getElementById('portfolio-snapshot')
      ?.textContent;
  return snapshot == null || snapshot.isEmpty
      ? null
      : PortfolioContent.fromSnapshot(snapshot);
}

Uri configureWebRouting() {
  final initial = Uri.base;
  if (initial.path == '/admin/reset' && initial.hasQuery) {
    web.window.history.replaceState(null, '', '/admin/reset');
  }
  usePathUrlStrategy();
  return initial;
}

String? readStudioTheme() =>
    web.window.localStorage.getItem('portfolio-admin-theme');
void saveStudioTheme(String mode) =>
    web.window.localStorage.setItem('portfolio-admin-theme', mode);

void Function() warnAboutUnsavedDraft(bool Function() dirty) {
  final listener = ((web.Event event) {
    if (!dirty()) return;
    event.preventDefault();
    (event as web.BeforeUnloadEvent).returnValue = '';
  }).toJS;
  web.window.addEventListener('beforeunload', listener);
  return () => web.window.removeEventListener('beforeunload', listener);
}
