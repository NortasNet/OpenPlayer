import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:open_player/theme/theme_config.dart';

void main() {
  group('ThemeConfig JSON serialization', () {
    test('round-trips all fields without loss', () {
      const original = ThemeConfig(
        mode: ThemeModeX.amoled,
        colorSource: ColorSource.custom,
        seed: Color(0xFF123456),
        accent: Color(0xFFABCDEF),
        variant: SchemeVariant.expressive,
        fontFamily: 'Unbounded',
        fontScale: 1.15,
        cornerRadius: 24.0,
        playerStyle: PlayerStyle.vinyl,
        bg: BackgroundStyle.gradient,
        customBgImagePath: '/tmp/bg.mp4',
        bgFit: WallpaperFit.fill,
        blur: 18.0,
        bgDim: 0.4,
        progress: ProgressStyle.segmented,
        coverShape: CoverShape.circle,
        animationSpeed: 1.5,
        density: ListDensity.spacious,
        nav: NavStyle.bottomBar,
        glassPanels: false,
        showVisualizer: false,
        visualizerStyle: VisualizerStyle.wave,
        playerNote: 'Night Drive',
        hideCoverWhenWallpaper: false,
        noCoverStyle: NoCoverStyle.solid,
        widgetStyle: WidgetStyle.glassCompact,
        widgetOpacity: 0.65,
        widgetShowFavorite: false,
        swipeCoverToSkip: false,
        shakeToSkip: true,
        shakeSensitivity: 2.6,
      );

      final jsonStr = original.toJsonString();
      final decoded = ThemeConfig.tryParseJson(jsonStr);
      expect(decoded, equals(original));
      expect(ThemeConfig.isVideoPath('/storage/clip.mp4'), isTrue);
      expect(ThemeConfig.isVideoPath('/storage/photo.jpg'), isFalse);
    });

    test('malformed JSON returns safe defaults without crashing', () {
      final malformed1 = ThemeConfig.tryParseJson('{not valid json!!!');
      final malformed2 = ThemeConfig.tryParseJson('[1, 2, 3]');
      final malformed3 = ThemeConfig.tryParseJson('');
      final malformed4 = ThemeConfig.tryParseJson(
        '{"mode": "nonexistent", "fontFamily": "ComicSans", "cornerRadius": 9999}',
      );

      expect(malformed1, equals(const ThemeConfig()));
      expect(malformed2, equals(const ThemeConfig()));
      expect(malformed3, equals(const ThemeConfig()));
      expect(malformed4.mode, equals(const ThemeConfig().mode));
      expect(malformed4.fontFamily, equals(const ThemeConfig().fontFamily));
      expect(malformed4.cornerRadius, equals(32.0));
    });
  });
}
