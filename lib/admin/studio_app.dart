import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import '../cms/preview.dart';
import 'studio_api.dart';
import 'studio_auth.dart';
import 'studio_controller.dart';
import 'studio_routes.dart';
import 'studio_shell.dart';

class StudioApp extends StatefulWidget {
  const StudioApp({super.key, required this.initialUri, this.controller});
  final Uri initialUri;
  final StudioController? controller;
  @override
  State<StudioApp> createState() => _StudioAppState();
}

class _StudioAppState extends State<StudioApp> {
  late final controller = widget.controller ?? StudioController(StudioApi());
  late bool dark = readStudioTheme() == 'dark';
  bool railCollapsed = false;
  SemanticsHandle? semantics;
  VoidCallback? stopUnloadWarning;
  late final router = _StudioRouter(widget.initialUri, _screen);
  late final provider = PlatformRouteInformationProvider(
    initialRouteInformation: RouteInformation(
      uri: Uri(path: widget.initialUri.path),
    ),
  );

  @override
  void initState() {
    super.initState();
    controller.addListener(_sync);
    semantics = SemanticsBinding.instance.ensureSemantics();
    stopUnloadWarning = warnAboutUnsavedDraft(() => controller.dirty);
    if (controller.draft == null &&
        !['/admin/forgot', '/admin/reset'].contains(widget.initialUri.path)) {
      controller.open();
    }
  }

  void _sync() {
    router.refresh();
  }

  void _theme() => setState(() {
    dark = !dark;
    saveStudioTheme(dark ? 'dark' : 'light');
  });

  void _go(BuildContext context, String path, {bool replace = false}) {
    if (replace) {
      Router.neglect(context, () => router.go(path));
    } else {
      Router.navigate(context, () => router.go(path));
    }
  }

  Widget _screen(BuildContext context, String path) {
    if (path == '/admin/forgot' || path == '/admin/reset') {
      return StudioAuthScreen(
        controller: controller,
        path: path,
        recoveryToken: widget.initialUri.queryParameters['token_hash'] ?? '',
        onRoute: (next) => _go(context, next, replace: true),
      );
    }
    if (controller.draft == null) {
      if (controller.loading) return const _StudioLoading();
      if (controller.startupError != null && path != '/admin/login') {
        return Scaffold(
          body: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(controller.startupError!, textAlign: TextAlign.center),
                FilledButton(
                  onPressed: controller.open,
                  child: const Text('Try again'),
                ),
                TextButton(
                  onPressed: () => _go(context, '/admin/login', replace: true),
                  child: const Text('Go to sign in'),
                ),
              ],
            ),
          ),
        );
      }
      return StudioAuthScreen(
        controller: controller,
        path: '/admin/login',
        onRoute: (next) => _go(context, next, replace: true),
      );
    }
    if (path == '/admin/login' || path == '/admin') {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted && router.route.path == path) {
          _go(context, StudioPage.dashboard.path, replace: true);
        }
      });
    }
    return StudioShell(
      controller: controller,
      page: StudioPage.at(path),
      dark: dark,
      onTheme: _theme,
      compact: railCollapsed,
      onCompact: () => setState(() => railCollapsed = !railCollapsed),
      onRoute: (next) => _go(context, next),
      onSignOut: () => _go(context, '/admin/login', replace: true),
    );
  }

  @override
  Widget build(BuildContext context) => MaterialApp.router(
    title: 'Portfolio Studio',
    debugShowCheckedModeBanner: false,
    routeInformationProvider: provider,
    routeInformationParser: const _StudioParser(),
    routerDelegate: router,
    theme: _studioTheme(Brightness.light),
    darkTheme: _studioTheme(Brightness.dark),
    themeMode: dark ? ThemeMode.dark : ThemeMode.light,
  );

  @override
  void dispose() {
    controller.removeListener(_sync);
    stopUnloadWarning?.call();
    semantics?.dispose();
    if (widget.controller == null) controller.dispose();
    provider.dispose();
    router.dispose();
    super.dispose();
  }
}

ThemeData _studioTheme(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  final scheme = ColorScheme.fromSeed(
    seedColor: const Color(0xff6554d9),
    brightness: brightness,
    primary: dark ? const Color(0xffc1b8ff) : const Color(0xff5245bf),
    surface: dark ? const Color(0xff1a2033) : Colors.white,
    surfaceContainerLow: dark
        ? const Color(0xff151b2c)
        : const Color(0xfff5f6fb),
    outlineVariant: dark ? const Color(0xff39435c) : const Color(0xffdbdfeb),
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: dark
        ? const Color(0xff101526)
        : const Color(0xfff2f4fa),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: scheme.surface,
      contentPadding: const EdgeInsets.symmetric(vertical: 13, horizontal: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: scheme.outlineVariant),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: scheme.outlineVariant),
      ),
    ),
  );
}

class _StudioParser extends RouteInformationParser<Uri> {
  const _StudioParser();
  @override
  Future<Uri> parseRouteInformation(RouteInformation routeInformation) async =>
      routeInformation.uri;
  @override
  RouteInformation restoreRouteInformation(Uri configuration) =>
      RouteInformation(uri: configuration);
}

class _StudioRouter extends RouterDelegate<Uri>
    with ChangeNotifier, PopNavigatorRouterDelegateMixin<Uri> {
  _StudioRouter(Uri initial, this.builder) : route = Uri(path: initial.path);
  Uri route;
  final Widget Function(BuildContext, String) builder;
  @override
  final navigatorKey = GlobalKey<NavigatorState>();
  @override
  Uri get currentConfiguration => route;
  void go(String path) => setNewRoutePath(Uri(path: path));
  void refresh() => notifyListeners();
  @override
  Future<void> setNewRoutePath(Uri configuration) async {
    if (!configuration.path.startsWith('/admin')) return;
    final next = Uri(path: configuration.path.replaceFirst(RegExp(r'/$'), ''));
    if (next == route) return;
    route = next;
    notifyListeners();
  }

  @override
  Widget build(BuildContext context) => Navigator(
    key: navigatorKey,
    onDidRemovePage: (_) {},
    pages: [
      MaterialPage(
        key: ValueKey(route.path),
        name: route.path,
        child: Builder(builder: (context) => builder(context, route.path)),
      ),
    ],
  );
}

class _StudioLoading extends StatelessWidget {
  const _StudioLoading();
  @override
  Widget build(BuildContext context) => Scaffold(
    body: Padding(
      padding: const EdgeInsets.all(26),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const LinearProgressIndicator(
            semanticsLabel: 'Loading Portfolio Studio',
          ),
          const SizedBox(height: 28),
          for (final width in [180.0, 320.0, 260.0])
            Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: SizedBox(
                width: width,
                height: 26,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: Theme.of(
                      context,
                    ).colorScheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(6),
                  ),
                ),
              ),
            ),
        ],
      ),
    ),
  );
}
