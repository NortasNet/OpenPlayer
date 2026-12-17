import 'package:audio_service/audio_service.dart';
import 'package:dynamic_color/dynamic_color.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'audio/fx_channel.dart';
import 'audio/open_audio_handler.dart';
import 'core/providers.dart';
import 'core/router.dart';
import 'data/sources/metadata_reader.dart';
import 'theme/theme_builder.dart';
import 'theme/theme_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final metadataReader = MetadataReaderService();
  final audioHandler = await AudioService.init<OpenAudioHandler>(
    builder: () => OpenAudioHandler(metadataReader),
    config: const AudioServiceConfig(
      androidNotificationChannelId: 'com.openplayer.app.media',
      androidNotificationChannelName: 'OpenPlayer',
      androidNotificationChannelDescription: 'Управление воспроизведением музыки',
      androidNotificationIcon: 'drawable/ic_notification',
      notificationColor: Color(0xFF00E5A3),
      androidNotificationOngoing: false,
      androidStopForegroundOnPause: false,
      androidNotificationClickStartsActivity: true,
      androidResumeOnClick: true,
    ),
  );

  runApp(
    ProviderScope(
      overrides: [
        metadataReaderProvider.overrideWithValue(metadataReader),
        audioHandlerProvider.overrideWithValue(audioHandler),
      ],
      child: const OpenPlayerApp(),
    ),
  );
}

class OpenPlayerApp extends ConsumerWidget {
  const OpenPlayerApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Keep EQ/Crossfade controller active across sessions
    ref.watch(eqControllerProvider);
    final themeState = ref.watch(themeControllerProvider);
    final cfg = themeState.config;

    return DynamicColorBuilder(
      builder: (ColorScheme? lightDynamic, ColorScheme? darkDynamic) {
        final platformBrightness =
            MediaQuery.maybePlatformBrightnessOf(context) ?? Brightness.dark;
        final brightness =
            ThemeBuilder.resolveBrightness(cfg, platformBrightness);
        final wallpaperScheme =
            brightness == Brightness.dark ? darkDynamic : lightDynamic;

        final themeData = ThemeBuilder.buildThemeData(
          config: cfg,
          brightness: brightness,
          wallpaperScheme: wallpaperScheme,
          coverSeed: themeState.coverSeedColor,
        );

        return MaterialApp.router(
          title: 'OpenPlayer',
          debugShowCheckedModeBanner: false,
          theme: themeData,
          themeAnimationDuration: Duration.zero,
          routerConfig: appRouter,
        );
      },
    );
  }
}
