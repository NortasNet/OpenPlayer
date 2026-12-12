import 'package:material_ui/material_ui.dart';
import 'theme_config.dart';

class ThemeBuilder {
  static Brightness resolveBrightness(
    ThemeConfig config,
    Brightness platformBrightness,
  ) {
    return switch (config.mode) {
      ThemeModeX.light => Brightness.light,
      ThemeModeX.dark || ThemeModeX.amoled => Brightness.dark,
      ThemeModeX.system => platformBrightness,
    };
  }

  static DynamicSchemeVariant _mapVariant(SchemeVariant variant) {
    return switch (variant) {
      SchemeVariant.tonalSpot => DynamicSchemeVariant.tonalSpot,
      SchemeVariant.vibrant => DynamicSchemeVariant.vibrant,
      SchemeVariant.expressive => DynamicSchemeVariant.expressive,
      SchemeVariant.fidelity => DynamicSchemeVariant.fidelity,
      SchemeVariant.monochrome => DynamicSchemeVariant.monochrome,
    };
  }

  static ColorScheme buildColorScheme({
    required ThemeConfig config,
    required Brightness brightness,
    ColorScheme? wallpaperScheme,
    Color? coverSeed,
  }) {
    if (config.colorSource == ColorSource.wallpaper && wallpaperScheme != null) {
      return config.mode == ThemeModeX.amoled
          ? _amoledify(wallpaperScheme)
          : wallpaperScheme;
    }

    final seedColor = (config.colorSource == ColorSource.cover && coverSeed != null)
        ? coverSeed
        : config.seed;

    var scheme = ColorScheme.fromSeed(
      seedColor: seedColor,
      brightness: brightness,
      dynamicSchemeVariant: _mapVariant(config.variant),
    );

    if (config.colorSource == ColorSource.custom) {
      scheme = scheme.copyWith(secondary: config.accent);
    }

    if (config.mode == ThemeModeX.amoled && brightness == Brightness.dark) {
      scheme = _amoledify(scheme);
    }
    return scheme;
  }

  static ColorScheme _amoledify(ColorScheme s) {
    return s.copyWith(
      surface: Colors.black,
      surfaceContainerLowest: Colors.black,
      surfaceContainerLow: const Color(0xFF0A0A0C),
      surfaceContainer: const Color(0xFF111216),
      surfaceContainerHigh: const Color(0xFF171920),
      surfaceContainerHighest: const Color(0xFF1E212B),
    );
  }

  static ThemeData buildThemeData({
    required ThemeConfig config,
    required Brightness brightness,
    ColorScheme? wallpaperScheme,
    Color? coverSeed,
  }) {
    final scheme = buildColorScheme(
      config: config,
      brightness: brightness,
      wallpaperScheme: wallpaperScheme,
      coverSeed: coverSeed,
    );

    final baseTheme = ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      fontFamily: config.fontFamily,
      brightness: brightness,
    );

    final scaledText = _scaleTextTheme(baseTheme.textTheme, config.fontScale);
    final radius = config.cornerRadius;
    final cardShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(radius),
    );

    final visualDensity = switch (config.density) {
      ListDensity.compact => VisualDensity.compact,
      ListDensity.comfortable => VisualDensity.standard,
      ListDensity.spacious => VisualDensity.comfortable,
    };

    return baseTheme.copyWith(
      textTheme: scaledText,
      visualDensity: visualDensity,
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: _NoFadePageTransitionsBuilder(),
          TargetPlatform.iOS: _NoFadePageTransitionsBuilder(),
        },
      ),
      scaffoldBackgroundColor: config.mode == ThemeModeX.amoled
          ? Colors.black
          : scheme.surface,
      cardTheme: CardThemeData(
        shape: cardShape,
        color: config.glassPanels
            ? scheme.surfaceContainerHigh.withValues(alpha: 0.72)
            : scheme.surfaceContainer,
      ),
      dialogTheme: DialogThemeData(shape: cardShape),
      bottomSheetTheme: BottomSheetThemeData(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(radius + 6)),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular((radius * 0.85).clamp(4, 28)),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular((radius * 0.85).clamp(4, 28)),
          ),
        ),
      ),
      listTileTheme: ListTileThemeData(
        contentPadding: EdgeInsets.symmetric(
          horizontal: 16,
          vertical: switch (config.density) {
            ListDensity.compact => 0,
            ListDensity.comfortable => 3,
            ListDensity.spacious => 8,
          },
        ),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: config.mode == ThemeModeX.amoled
            ? Colors.black
            : scheme.surface,
        surfaceTintColor: Colors.transparent,
      ),
    );
  }

  static TextTheme _scaleTextTheme(TextTheme base, double scale) {
    if ((scale - 1.0).abs() < 0.01) return base;
    TextStyle? sc(TextStyle? s) =>
        s?.copyWith(fontSize: s.fontSize != null ? s.fontSize! * scale : null);
    return base.copyWith(
      displayLarge: sc(base.displayLarge),
      displayMedium: sc(base.displayMedium),
      displaySmall: sc(base.displaySmall),
      headlineLarge: sc(base.headlineLarge),
      headlineMedium: sc(base.headlineMedium),
      headlineSmall: sc(base.headlineSmall),
      titleLarge: sc(base.titleLarge),
      titleMedium: sc(base.titleMedium),
      titleSmall: sc(base.titleSmall),
      bodyLarge: sc(base.bodyLarge),
      bodyMedium: sc(base.bodyMedium),
      bodySmall: sc(base.bodySmall),
      labelLarge: sc(base.labelLarge),
      labelMedium: sc(base.labelMedium),
      labelSmall: sc(base.labelSmall),
    );
  }
}

class _NoFadePageTransitionsBuilder extends PageTransitionsBuilder {
  const _NoFadePageTransitionsBuilder();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    return child;
  }
}
