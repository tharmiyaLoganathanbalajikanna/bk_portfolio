import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:responsive_framework/responsive_framework.dart';
import 'cms/content.dart';
import 'cms/preview.dart';
import 'core/constants/breakpoints.dart';
import 'core/theme/app_theme.dart';
import 'screens/home/home_screen.dart';

void main() => runApp(const MyApp());

class MyApp extends StatefulWidget {
  const MyApp({super.key, this.initialContent});
  final PortfolioContent? initialContent;

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  PortfolioContent? _content;
  bool _failed = false;
  bool _live = false;
  bool _preview = false;
  VoidCallback? _stopPreview;

  @override
  void initState() {
    super.initState();
    _content = widget.initialContent ?? initialWebContent();
    _live = _content?.connected ?? false;
    if (_content != null) return;
    _preview =
        kIsWeb &&
        Uri.base.path.replaceFirst(RegExp(r'/$'), '') == '/admin/preview';
    if (_preview) {
      _stopPreview = listenForPreview((draft) {
        if (mounted) setState(() => _content = draft);
      });
    }
    _load();
  }

  Future<void> _load() async {
    setState(() => _failed = false);
    try {
      final content = await PortfolioContent.load(preview: _preview);
      if (mounted) {
        setState(() {
          if (!_preview || _content == null) _content = content;
          _live = content.connected;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    }
  }

  @override
  void dispose() {
    _stopPreview?.call();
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
        breakpoints: const [
          Breakpoint(start: 0, end: AppBreakpoints.mobile, name: MOBILE),
          Breakpoint(
            start: AppBreakpoints.mobile + 1,
            end: AppBreakpoints.tablet,
            name: TABLET,
          ),
          Breakpoint(
            start: AppBreakpoints.tablet + 1,
            end: AppBreakpoints.laptop,
            name: 'LAPTOP',
          ),
          Breakpoint(
            start: AppBreakpoints.laptop + 1,
            end: AppBreakpoints.desktop,
            name: DESKTOP,
          ),
        ],
      ),
      home: HomeScreen(
        content: content,
        live: _live && !_preview,
        preview: _preview,
      ),
    );
  }
}
