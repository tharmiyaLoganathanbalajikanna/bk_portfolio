import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../cms/content.dart';

class PortfolioTheme extends ThemeExtension<PortfolioTheme> {
  const PortfolioTheme(this.settings, this.brightness);
  final Json settings;
  final Brightness brightness;

  static PortfolioTheme of(BuildContext context) =>
      Theme.of(context).extension<PortfolioTheme>()!;

  bool get isLight => brightness == Brightness.light;
  Color color(String key) =>
      Color(0xff000000 | int.parse(settings.text(key).substring(1), radix: 16));
  Color get primary => color('primary');
  Color get secondary => color('secondary');
  Color get accent => color('accent');
  Color get background => color(isLight ? 'lightBackground' : 'background');
  Color get surface => color(isLight ? 'lightSurface' : 'surface');
  Color get card => color(isLight ? 'lightCard' : 'card');
  Color get heading => color(isLight ? 'lightHeading' : 'heading');
  Color get text => color(isLight ? 'lightText' : 'text');
  Color get glass => switch (settings.text('cardStyle')) {
    'solid' => card,
    'outlined' => background.withValues(alpha: .25),
    _ => isLight ? card.withValues(alpha: .80) : card.withValues(alpha: .74),
  };
  Color get border => heading.withValues(alpha: isLight ? .22 : .10);
  Color readable(Color color) {
    final base = background.computeLuminance();
    bool hasContrast(Color foreground) {
      final ink = foreground.computeLuminance();
      final lighter = ink > base ? ink : base;
      final darker = ink > base ? base : ink;
      return (lighter + .05) / (darker + .05) >= 4.5;
    }

    for (var step = 0; step < 8; step++) {
      final candidate = Color.lerp(color, heading, step / 8)!;
      if (hasContrast(candidate)) return candidate;
    }
    return hasContrast(heading)
        ? heading
        : base > .179
        ? Colors.black
        : Colors.white;
  }

  double get radius => (settings['radius'] as num).toDouble();
  double get spacing => (settings['spacing'] as num).toDouble();
  double get lineHeight => (settings['lineHeight'] as num) / 100;
  bool get shadows => settings['shadow'] == true;
  double get shadowIntensity =>
      ((settings['shadowIntensity'] as num?) ?? 32) / 100;
  bool get gradient => settings['gradient'] == true;
  bool get animated => settings['animations'] == true;
  Duration duration([int original = 300]) => Duration(
    milliseconds: animated
        ? ((settings['duration'] as num) * original / 300).round()
        : 0,
  );

  @override
  PortfolioTheme copyWith() => this;

  @override
  PortfolioTheme lerp(covariant PortfolioTheme? other, double t) =>
      t < .5 || other == null ? this : other;

  ThemeData materialTheme() {
    final weight =
        FontWeight.values[int.parse(settings.text('headingWeight')) ~/ 100 - 1];
    final bodyWeight =
        FontWeight.values[int.parse(settings.text('bodyWeight')) ~/ 100 - 1];
    final headingScale = (settings['headingScale'] as num) / 100;
    final scale = (settings['fontScale'] as num) / 100;
    TextStyle font(
      String original,
      Color ink,
      FontWeight weight,
      double size, {
      double? spacing,
    }) {
      final family = settings.text('font') == 'original'
          ? original
          : settings.text('font');
      final style = TextStyle(
        color: ink,
        fontWeight: weight,
        fontSize: size,
        letterSpacing: spacing,
      );
      if (family == 'System') return style;
      if (family == 'Georgia' || family == 'Courier New') {
        return style.copyWith(fontFamily: family);
      }
      return GoogleFonts.getFont(family, textStyle: style);
    }

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      scaffoldBackgroundColor: background,
      colorScheme: ColorScheme.fromSeed(
        seedColor: primary,
        brightness: brightness,
        primary: primary,
        secondary: secondary,
        tertiary: accent,
        surface: surface,
        onSurface: heading,
      ),
      extensions: [this],
      textTheme: TextTheme(
        displayLarge: font(
          'Sora',
          heading,
          weight,
          72 * headingScale,
          spacing: -2,
        ),
        displayMedium: font(
          'Space Grotesk',
          heading,
          weight,
          42 * headingScale,
        ),
        bodyLarge: font(
          'Inter',
          text,
          bodyWeight,
          18 * scale,
        ).copyWith(height: lineHeight),
        bodyMedium: font(
          'Inter',
          text,
          bodyWeight,
          16 * scale,
        ).copyWith(height: lineHeight),
        titleLarge: font('Space Grotesk', heading, weight, 24 * headingScale),
        titleMedium: font('Inter', heading, FontWeight.w600, 18 * scale),
        labelLarge: font('Inter', heading, FontWeight.w600, 17 * scale),
      ),
      cardTheme: CardThemeData(
        color: card,
        elevation: shadows ? 2 : 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radius),
        ),
      ),
    );
  }
}
