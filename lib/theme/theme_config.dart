import 'dart:convert';
import 'package:material_ui/material_ui.dart';

enum ThemeModeX { light, dark, amoled, system }

enum ColorSource { wallpaper, cover, custom }

enum SchemeVariant { tonalSpot, vibrant, expressive, fidelity, monochrome }

enum PlayerStyle { classic, bigCover, vinyl, minimal, cards }

enum BackgroundStyle { blurredCover, gradient, customImage, solid }

enum WallpaperFit { cover, contain, fill, fitWidth, fitHeight }

enum ProgressStyle { line, wavy, thin, segmented }

enum CoverShape { square, rounded, circle, squircle }

enum ListDensity { compact, comfortable, spacious }

enum NavStyle { tabs, bottomBar }

enum VisualizerStyle { bars, wave, circle }

enum NoCoverStyle { wallpaperOrGradient, gradient, solid, icon }

enum WidgetStyle { artworkCard, glassCompact, minimalDark, iosCard, splitCover }

@immutable
class ThemeConfig {
  const ThemeConfig({
    this.mode = ThemeModeX.amoled,
    this.colorSource = ColorSource.custom,
    this.seed = const Color(0xFF00E5A3),
    this.accent = const Color(0xFF38BDF8),
    this.variant = SchemeVariant.vibrant,
    this.fontFamily = 'Manrope',
    this.fontScale = 1.0,
    this.cornerRadius = 18.0,
    this.playerStyle = PlayerStyle.classic,
    this.bg = BackgroundStyle.blurredCover,
    this.customBgImagePath,
    this.bgFit = WallpaperFit.cover,
    this.blur = 24.0,
    this.bgDim = 0.55,
    this.progress = ProgressStyle.wavy,
    this.coverShape = CoverShape.rounded,
    this.animationSpeed = 1.0,
    this.density = ListDensity.comfortable,
    this.nav = NavStyle.tabs,
    this.glassPanels = true,
    this.showVisualizer = true,
    this.visualizerStyle = VisualizerStyle.bars,
    this.playerNote = '',
    this.hideCoverWhenWallpaper = true,
    this.noCoverStyle = NoCoverStyle.wallpaperOrGradient,
    this.widgetStyle = WidgetStyle.artworkCard,
    this.widgetOpacity = 0.84,
    this.widgetShowFavorite = true,
    this.swipeCoverToSkip = true,
    this.shakeToSkip = false,
    this.shakeSensitivity = 2.0,
  });

  static const List<String> availableFonts = [
    'Inter',
    'Manrope',
    'Unbounded',
    'JetBrainsMono',
    'Rubik',
    'Comfortaa',
  ];

  final ThemeModeX mode;
  final ColorSource colorSource;
  final Color seed;
  final Color accent;
  final SchemeVariant variant;
  final String fontFamily;
  final double fontScale;
  final double cornerRadius;
  final PlayerStyle playerStyle;
  final BackgroundStyle bg;
  final String? customBgImagePath;
  final WallpaperFit bgFit;
  final double blur;
  final double bgDim;
  final ProgressStyle progress;
  final CoverShape coverShape;
  final double animationSpeed;
  final ListDensity density;
  final NavStyle nav;
  final bool glassPanels;
  final bool showVisualizer;
  final VisualizerStyle visualizerStyle;
  final String playerNote;
  final bool hideCoverWhenWallpaper;
  final NoCoverStyle noCoverStyle;
  final WidgetStyle widgetStyle;
  final double widgetOpacity;
  final bool widgetShowFavorite;
  final bool swipeCoverToSkip;
  final bool shakeToSkip;
  final double shakeSensitivity;

  BoxFit get boxFit => toBoxFit(bgFit);

  static BoxFit toBoxFit(WallpaperFit fit) {
    return switch (fit) {
      WallpaperFit.cover => BoxFit.cover,
      WallpaperFit.contain => BoxFit.contain,
      WallpaperFit.fill => BoxFit.fill,
      WallpaperFit.fitWidth => BoxFit.fitWidth,
      WallpaperFit.fitHeight => BoxFit.fitHeight,
    };
  }

  static WallpaperFit parseFit(String? raw, [WallpaperFit fallback = WallpaperFit.cover]) {
    if (raw == null) return fallback;
    for (final v in WallpaperFit.values) {
      if (v.name == raw) return v;
    }
    return fallback;
  }

  static bool isVideoPath(String? path) {
    if (path == null) return false;
    final lower = path.toLowerCase();
    return lower.endsWith('.mp4') ||
        lower.endsWith('.mov') ||
        lower.endsWith('.m4v') ||
        lower.endsWith('.webm') ||
        lower.endsWith('.mkv') ||
        lower.endsWith('.3gp');
  }

  Duration animDuration(Duration base) {
    if (animationSpeed <= 0.01) return Duration.zero;
    return Duration(
      milliseconds: (base.inMilliseconds / animationSpeed).round().clamp(40, 2000),
    );
  }

  ThemeConfig copyWith({
    ThemeModeX? mode,
    ColorSource? colorSource,
    Color? seed,
    Color? accent,
    SchemeVariant? variant,
    String? fontFamily,
    double? fontScale,
    double? cornerRadius,
    PlayerStyle? playerStyle,
    BackgroundStyle? bg,
    String? customBgImagePath,
    bool clearCustomBgImage = false,
    WallpaperFit? bgFit,
    double? blur,
    double? bgDim,
    ProgressStyle? progress,
    CoverShape? coverShape,
    double? animationSpeed,
    ListDensity? density,
    NavStyle? nav,
    bool? glassPanels,
    bool? showVisualizer,
    VisualizerStyle? visualizerStyle,
    String? playerNote,
    bool? hideCoverWhenWallpaper,
    NoCoverStyle? noCoverStyle,
    WidgetStyle? widgetStyle,
    double? widgetOpacity,
    bool? widgetShowFavorite,
    bool? swipeCoverToSkip,
    bool? shakeToSkip,
    double? shakeSensitivity,
  }) {
    return ThemeConfig(
      mode: mode ?? this.mode,
      colorSource: colorSource ?? this.colorSource,
      seed: seed ?? this.seed,
      accent: accent ?? this.accent,
      variant: variant ?? this.variant,
      fontFamily: fontFamily ?? this.fontFamily,
      fontScale: fontScale ?? this.fontScale,
      cornerRadius: cornerRadius ?? this.cornerRadius,
      playerStyle: playerStyle ?? this.playerStyle,
      bg: bg ?? this.bg,
      customBgImagePath: clearCustomBgImage
          ? null
          : (customBgImagePath ?? this.customBgImagePath),
      bgFit: bgFit ?? this.bgFit,
      blur: blur ?? this.blur,
      bgDim: bgDim ?? this.bgDim,
      progress: progress ?? this.progress,
      coverShape: coverShape ?? this.coverShape,
      animationSpeed: animationSpeed ?? this.animationSpeed,
      density: density ?? this.density,
      nav: nav ?? this.nav,
      glassPanels: glassPanels ?? this.glassPanels,
      showVisualizer: showVisualizer ?? this.showVisualizer,
      visualizerStyle: visualizerStyle ?? this.visualizerStyle,
      playerNote: playerNote ?? this.playerNote,
      hideCoverWhenWallpaper:
          hideCoverWhenWallpaper ?? this.hideCoverWhenWallpaper,
      noCoverStyle: noCoverStyle ?? this.noCoverStyle,
      widgetStyle: widgetStyle ?? this.widgetStyle,
      widgetOpacity: widgetOpacity ?? this.widgetOpacity,
      widgetShowFavorite: widgetShowFavorite ?? this.widgetShowFavorite,
      swipeCoverToSkip: swipeCoverToSkip ?? this.swipeCoverToSkip,
      shakeToSkip: shakeToSkip ?? this.shakeToSkip,
      shakeSensitivity: shakeSensitivity ?? this.shakeSensitivity,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'version': 1,
      'mode': mode.name,
      'colorSource': colorSource.name,
      'seed': seed.toARGB32(),
      'accent': accent.toARGB32(),
      'variant': variant.name,
      'fontFamily': fontFamily,
      'fontScale': fontScale,
      'cornerRadius': cornerRadius,
      'playerStyle': playerStyle.name,
      'bg': bg.name,
      'customBgImagePath': customBgImagePath,
      'bgFit': bgFit.name,
      'blur': blur,
      'bgDim': bgDim,
      'progress': progress.name,
      'coverShape': coverShape.name,
      'animationSpeed': animationSpeed,
      'density': density.name,
      'nav': nav.name,
      'glassPanels': glassPanels,
      'showVisualizer': showVisualizer,
      'visualizerStyle': visualizerStyle.name,
      'playerNote': playerNote,
      'hideCoverWhenWallpaper': hideCoverWhenWallpaper,
      'noCoverStyle': noCoverStyle.name,
      'widgetStyle': widgetStyle.name,
      'widgetOpacity': widgetOpacity,
      'widgetShowFavorite': widgetShowFavorite,
      'swipeCoverToSkip': swipeCoverToSkip,
      'shakeToSkip': shakeToSkip,
      'shakeSensitivity': shakeSensitivity,
    };
  }

  String toJsonString() => const JsonEncoder.withIndent('  ').convert(toJson());

  static ThemeConfig fromJson(Map<String, dynamic> map) {
    const def = ThemeConfig();
    T enumVal<T extends Enum>(List<T> values, Object? raw, T fallback) {
      if (raw is String) {
        for (final v in values) {
          if (v.name == raw) return v;
        }
      }
      return fallback;
    }

    Color colorVal(Object? raw, Color fallback) {
      if (raw is int) return Color(raw);
      if (raw is String) {
        final cleaned = raw.replaceFirst('#', '');
        final parsed = int.tryParse(cleaned, radix: 16);
        if (parsed != null) return Color(parsed);
      }
      return fallback;
    }

    double doubleVal(Object? raw, double fallback, double min, double max) {
      if (raw is num) return raw.toDouble().clamp(min, max);
      return fallback;
    }

    final font = map['fontFamily'];
    final safeFont = (font is String && availableFonts.contains(font))
        ? font
        : def.fontFamily;

    return ThemeConfig(
      mode: enumVal(ThemeModeX.values, map['mode'], def.mode),
      colorSource: enumVal(ColorSource.values, map['colorSource'], def.colorSource),
      seed: colorVal(map['seed'], def.seed),
      accent: colorVal(map['accent'], def.accent),
      variant: enumVal(SchemeVariant.values, map['variant'], def.variant),
      fontFamily: safeFont,
      fontScale: doubleVal(map['fontScale'], def.fontScale, 0.8, 1.4),
      cornerRadius: doubleVal(map['cornerRadius'], def.cornerRadius, 0, 32),
      playerStyle: enumVal(PlayerStyle.values, map['playerStyle'], def.playerStyle),
      bg: enumVal(BackgroundStyle.values, map['bg'], def.bg),
      customBgImagePath: map['customBgImagePath'] is String
          ? map['customBgImagePath'] as String
          : null,
      bgFit: enumVal(WallpaperFit.values, map['bgFit'], def.bgFit),
      blur: doubleVal(map['blur'], def.blur, 0, 48),
      bgDim: doubleVal(map['bgDim'], def.bgDim, 0, 0.9),
      progress: enumVal(ProgressStyle.values, map['progress'], def.progress),
      coverShape: enumVal(CoverShape.values, map['coverShape'], def.coverShape),
      animationSpeed:
          doubleVal(map['animationSpeed'], def.animationSpeed, 0, 2.5),
      density: enumVal(ListDensity.values, map['density'], def.density),
      nav: enumVal(NavStyle.values, map['nav'], def.nav),
      glassPanels:
          map['glassPanels'] is bool ? map['glassPanels'] as bool : def.glassPanels,
      showVisualizer: map['showVisualizer'] is bool
          ? map['showVisualizer'] as bool
          : def.showVisualizer,
      visualizerStyle: enumVal(
        VisualizerStyle.values,
        map['visualizerStyle'],
        def.visualizerStyle,
      ),
      playerNote:
          map['playerNote'] is String ? map['playerNote'] as String : def.playerNote,
      hideCoverWhenWallpaper: map['hideCoverWhenWallpaper'] is bool
          ? map['hideCoverWhenWallpaper'] as bool
          : def.hideCoverWhenWallpaper,
      noCoverStyle: enumVal(
        NoCoverStyle.values,
        map['noCoverStyle'],
        def.noCoverStyle,
      ),
      widgetStyle: enumVal(
        WidgetStyle.values,
        map['widgetStyle'],
        def.widgetStyle,
      ),
      widgetOpacity: doubleVal(map['widgetOpacity'], def.widgetOpacity, 0.25, 1.0),
      widgetShowFavorite: map['widgetShowFavorite'] is bool
          ? map['widgetShowFavorite'] as bool
          : def.widgetShowFavorite,
      swipeCoverToSkip: map['swipeCoverToSkip'] is bool
          ? map['swipeCoverToSkip'] as bool
          : def.swipeCoverToSkip,
      shakeToSkip: map['shakeToSkip'] is bool
          ? map['shakeToSkip'] as bool
          : def.shakeToSkip,
      shakeSensitivity:
          doubleVal(map['shakeSensitivity'], def.shakeSensitivity, 1.0, 3.0),
    );
  }

  static ThemeConfig tryParseJson(String? raw) {
    if (raw == null || raw.trim().isEmpty) return const ThemeConfig();
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        return fromJson(decoded);
      }
      if (decoded is Map) {
        return fromJson(Map<String, dynamic>.from(decoded));
      }
    } catch (_) {}
    return const ThemeConfig();
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ThemeConfig &&
          mode == other.mode &&
          colorSource == other.colorSource &&
          seed == other.seed &&
          accent == other.accent &&
          variant == other.variant &&
          fontFamily == other.fontFamily &&
          fontScale == other.fontScale &&
          cornerRadius == other.cornerRadius &&
          playerStyle == other.playerStyle &&
          bg == other.bg &&
          customBgImagePath == other.customBgImagePath &&
          bgFit == other.bgFit &&
          blur == other.blur &&
          bgDim == other.bgDim &&
          progress == other.progress &&
          coverShape == other.coverShape &&
          animationSpeed == other.animationSpeed &&
          density == other.density &&
          nav == other.nav &&
          glassPanels == other.glassPanels &&
          showVisualizer == other.showVisualizer &&
          visualizerStyle == other.visualizerStyle &&
          playerNote == other.playerNote &&
          hideCoverWhenWallpaper == other.hideCoverWhenWallpaper &&
          noCoverStyle == other.noCoverStyle &&
          widgetStyle == other.widgetStyle &&
          widgetOpacity == other.widgetOpacity &&
          widgetShowFavorite == other.widgetShowFavorite &&
          swipeCoverToSkip == other.swipeCoverToSkip &&
          shakeToSkip == other.shakeToSkip &&
          shakeSensitivity == other.shakeSensitivity;

  @override
  int get hashCode => Object.hashAll([
        mode,
        colorSource,
        seed,
        accent,
        variant,
        fontFamily,
        fontScale,
        cornerRadius,
        playerStyle,
        bg,
        customBgImagePath,
        bgFit,
        blur,
        bgDim,
        progress,
        coverShape,
        animationSpeed,
        density,
        nav,
        glassPanels,
        showVisualizer,
        visualizerStyle,
        playerNote,
        hideCoverWhenWallpaper,
        noCoverStyle,
        widgetStyle,
        widgetOpacity,
        widgetShowFavorite,
        swipeCoverToSkip,
        shakeToSkip,
        shakeSensitivity,
      ]);
}
