import 'dart:convert';
import 'dart:io';

import 'package:bk_portfolio/cms/content.dart';
import 'package:bk_portfolio/core/theme/app_theme.dart';
import 'package:bk_portfolio/main.dart';
import 'package:bk_portfolio/screens/contact/contact_section.dart';
import 'package:bk_portfolio/screens/home/home_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

PortfolioContent content() {
  final data =
      jsonDecode(File('assets/portfolio.json').readAsStringSync()) as Json;
  final theme = data['theme'] as Json;
  theme['animations'] = false;
  theme['font'] = 'System';
  return PortfolioContent(data);
}

void main() {
  for (final width in [390.0, 768.0, 1512.0]) {
    testWidgets('published portfolio renders at width $width', (tester) async {
      await tester.binding.setSurfaceSize(Size(width, 850));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(MyApp(initialContent: content()));
      await tester.pumpAndSettle();
      expect(find.text('Balaji Kanna T L'), findsOneWidget);
      expect(find.text('Veromatic'), findsWidgets);
      expect(find.text('Download Resume'), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('contact details are centered on one row and wrap on mobile', (
    tester,
  ) async {
    const desktop = Size(1280, 850);
    const mobile = Size(390, 850);
    await tester.binding.setSurfaceSize(desktop);
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final draft = content();
    final details = draft.group('contact');
    details.addAll({
      'email': 'dev@site.test',
      'phone': '+1 555 0100',
      'location': 'Bangalore',
    });
    await tester.pumpWidget(MyApp(initialContent: draft));
    await tester.pumpAndSettle();

    Finder label(String key) => find.descendant(
      of: find.byType(ContactSection),
      matching: find.text(details.text(key)),
    );

    double centerY(Finder finder) => tester.getCenter(finder).dy;

    final email = label('email');
    final phone = label('phone');
    final location = label('location');
    expect(centerY(phone), closeTo(centerY(email), 0.5));
    expect(centerY(location), closeTo(centerY(email), 0.5));

    await tester.binding.setSurfaceSize(mobile);
    await tester.pumpAndSettle();
    expect(centerY(location), greaterThan(centerY(email)));
    for (final finder in [email, phone, location]) {
      final rect = tester.getRect(finder);
      expect(rect.left, greaterThanOrEqualTo(0));
      expect(rect.right, lessThanOrEqualTo(mobile.width));
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('section order and visibility use the draft and theme palette', (
    tester,
  ) async {
    final draft = content();
    final theme = draft.group('theme');
    theme['mode'] = 'light';
    theme['radius'] = 14;
    final sections = draft.data['sections'] as List;
    final about = sections.firstWhere((item) => item['id'] == 'about') as Json;
    about['visible'] = false;
    final projects = sections.removeAt(
      sections.indexWhere((item) => item['id'] == 'projects'),
    );
    projects['title'] = 'Selected projects';
    sections.insert(0, projects);

    await tester.pumpWidget(MyApp(initialContent: draft));
    await tester.pumpAndSettle();

    expect(find.text('About Me'), findsNothing);
    expect(
      tester.getTopLeft(find.text('Selected projects')).dy,
      lessThan(tester.getTopLeft(find.text('Balaji Kanna T L')).dy),
    );
    final context = tester.element(find.byType(HomeScreen));
    expect(Theme.of(context).brightness, Brightness.light);
    expect(PortfolioTheme.of(context).radius, 14);
    expect(tester.takeException(), isNull);
  });
}
