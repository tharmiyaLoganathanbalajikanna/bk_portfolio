import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:responsive_framework/responsive_framework.dart';
import 'admin/studio_app.dart';
import 'cms/content.dart';
import 'cms/preview.dart';
import 'core/constants/breakpoints.dart';
import 'core/theme/app_theme.dart';
import 'screens/home/home_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final initial = configureWebRouting();
  final path = initial.path.replaceFirst(RegExp(r'/$'), '');
  final admin =
      (path == '/admin' || path.startsWith('/admin/')) &&
      path != '/admin/preview';
  runApp(
    admin ? StudioApp(initialUri: initial.replace(path: path)) : const MyApp(),
  );
}

class MyApp extends StatefulWidget {
  const MyApp({super.key, this.initialContent});
  final PortfolioContent? initialContent;
  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  PortfolioContent? _content;
  bool _failed = false;
  bool _preview = false;
  Timer? _refresh;

  @override
  void initState() {
    super.initState();
    _content = widget.initialContent ?? initialWebContent();
    _preview =
        kIsWeb &&
        Uri.base.path.replaceFirst(RegExp(r'/$'), '') == '/admin/preview';
    if (widget.initialContent != null) return;
    if (_content == null) _load();
    if (!_preview && kIsWeb) {
      _refresh = Timer.periodic(const Duration(seconds: 60), (_) => _load());
    }
  }

  Future<void> _load() async {
    if (_failed) setState(() => _failed = false);
    try {
      final content = await PortfolioContent.load(preview: _preview);
      if (mounted &&
          (_content == null ||
              content.version != _content?.version ||
              content.connected != _content?.connected)) {
        setState(() => _content = content);
      }
    } catch (_) {
      if (mounted && _content == null) setState(() => _failed = true);
    }
  }

  @override
  void dispose() {
    _refresh?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final content = _content;
    if (content == null) {
      return MaterialApp(
        debugShowCheckedModeBanner: false,
        home: Scaffold(
          body: Center(
            child: _failed
                ? Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        _preview
                            ? 'Unable to load the draft.'
                            : 'Unable to load the portfolio.',
                      ),
                      TextButton(onPressed: _load, child: const Text('Retry')),
                    ],
                  )
                : const CircularProgressIndicator(
                    semanticsLabel: 'Loading portfolio',
                  ),
          ),
        ),
      );
    }
    final theme = content.group('theme');
    return MaterialApp(
      title: content.group('seo').text('title'),
      debugShowCheckedModeBanner: false,
      theme: PortfolioTheme(theme, Brightness.light).materialTheme(),
      darkTheme: PortfolioTheme(theme, Brightness.dark).materialTheme(),
      themeMode: switch (theme.text('mode')) {
        'light' => ThemeMode.light,
        'system' => ThemeMode.system,
        _ => ThemeMode.dark,
      },
      builder: (context, child) => ResponsiveBreakpoints.builder(
        child: child!,
        breakpoints: AppBreakpoints.ranges,
      ),
      home: HomeScreen(
        content: content,
        live: content.connected && !_preview,
        preview: _preview,
      ),
    );
  }
}
