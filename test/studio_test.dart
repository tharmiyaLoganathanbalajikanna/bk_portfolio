import 'dart:convert';
import 'dart:io';

import 'package:bk_portfolio/admin/studio_api.dart';
import 'package:bk_portfolio/admin/studio_app.dart';
import 'package:bk_portfolio/admin/studio_controller.dart';
import 'package:bk_portfolio/cms/content.dart';
import 'package:bk_portfolio/screens/home/home_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

StudioController studio() {
  final draft =
      jsonDecode(File('assets/portfolio.json').readAsStringSync()) as Json;
  final theme = draft.group('theme');
  theme['font'] = 'System';
  theme['animations'] = false;
  draft['savedThemes'] = [];
  final controller = StudioController(
    StudioApi(
      origin: Uri.parse('https://portfolio.test'),
      client: MockClient((request) async {
        final result = switch (request.url.path) {
          '/api/cms/auth/session' => {'email': 'admin@example.com'},
          '/api/cms/admin/content' => {
            'revision': 1,
            'published_id': 1,
            'draft': draft,
            'draft_updated_at': '2026-12-06T10:00:00Z',
          },
          _ => [],
        };
        return http.Response(
          jsonEncode(result),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }),
    ),
  );
  controller.schema = StudioSchema(
    jsonDecode(File('assets/studio/schema.json').readAsStringSync()) as Json,
  );
  return controller;
}

void main() {
  testWidgets('desktop Appearance Studio previews a preset immediately', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1440, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final controller = studio();
    addTearDown(controller.dispose);
    await tester.runAsync(controller.open);
    expect(controller.draft, isNotNull, reason: controller.startupError);
    await tester.pumpWidget(
      StudioApp(
        initialUri: Uri.parse('https://portfolio.test/admin/appearance'),
        controller: controller,
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find.text('Theme presets'),
      findsOneWidget,
      reason:
          'Loaded studio: ${controller.startupError}; ${tester.widgetList<Text>(find.byType(Text)).map((item) => item.data).join(', ')}',
    );
    expect(find.byType(HomeScreen), findsOneWidget);
    await tester.tap(find.text('Luxury Dark'));
    await tester.pumpAndSettle();
    expect(controller.draft!.group('theme')['primary'], '#e6c687');
    expect(controller.dirty, isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('mobile Studio opens a project route through the drawer', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 840);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final controller = studio();
    addTearDown(controller.dispose);
    await tester.runAsync(controller.open);
    expect(controller.draft, isNotNull, reason: controller.startupError);
    await tester.pumpWidget(
      StudioApp(
        initialUri: Uri.parse('https://portfolio.test/admin/dashboard'),
        controller: controller,
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Toggle navigation'));
    await tester.pumpAndSettle();
    final rail = find.byType(Drawer);
    await tester.tap(
      find.descendant(of: rail, matching: find.text('Projects')),
    );
    await tester.pumpAndSettle();
    expect(find.text('Veromatic'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

extension on Json {
  Json group(String key) => this[key] as Json;
}
