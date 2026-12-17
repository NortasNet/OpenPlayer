import 'dart:io';
import 'dart:math' as math;
import 'dart:ui';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:video_player/video_player.dart';
import '../core/providers.dart';
import '../data/models/track.dart';
import '../theme/theme_config.dart';
import '../theme/theme_controller.dart';
import 'cover_art.dart';

bool hasActiveCustomWallpaper(ThemeConfig config, Track? track) {
  final trackBg = track?.overrideBgPath;
  if (trackBg != null && trackBg.isNotEmpty && File(trackBg).existsSync()) {
    return true;
  }
  if (config.bg == BackgroundStyle.customImage) {
    final globalBg = config.customBgImagePath;
    if (globalBg != null &&
        globalBg.isNotEmpty &&
        File(globalBg).existsSync()) {
      return true;
    }
  }
  return false;
}

class BlurredBackground extends ConsumerStatefulWidget {
  const BlurredBackground({
    super.key,
    required this.config,
    required this.child,
    this.track,
    this.vignette = true,
    this.allowVideo = true,
  });

  final ThemeConfig config;
  final Track? track;
  final Widget child;
  final bool vignette;
  final bool allowVideo;

  @override
  ConsumerState<BlurredBackground> createState() => _BlurredBackgroundState();
}

class _BlurredBackgroundState extends ConsumerState<BlurredBackground> {
  String? _resolvedCoverPath;
  String? _coverTrackKey;
  VideoPlayerController? _videoCtrl;
  String? _activeVideoPath;

  @override
  void initState() {
    super.initState();
    _resolveCover();
    _syncVideo();
  }

  @override
  void didUpdateWidget(covariant BlurredBackground oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.track?.key != widget.track?.key ||
        oldWidget.track?.overrideCoverPath != widget.track?.overrideCoverPath) {
      _resolveCover();
    }
    _syncVideo();
  }

  @override
  void dispose() {
    _disposeVideo();
    super.dispose();
  }

  Future<void> _resolveCover() async {
    final t = widget.track;
    if (t == null) {
      if (_resolvedCoverPath != null) {
        setState(() {
          _resolvedCoverPath = null;
          _coverTrackKey = null;
        });
      }
      return;
    }

    if (t.overrideCoverPath != null &&
        t.overrideCoverPath!.isNotEmpty &&
        File(t.overrideCoverPath!).existsSync()) {
      setState(() {
        _resolvedCoverPath = t.overrideCoverPath;
        _coverTrackKey = t.key;
      });
      return;
    }

    final reader = ref.read(metadataReaderProvider);
    final sync = reader.getCachedCoverSync(t.key);
    if (sync != null && File(sync).existsSync()) {
      setState(() {
        _resolvedCoverPath = sync;
        _coverTrackKey = t.key;
      });
      return;
    }

    // Clear previous track's cover synchronously before async lookup so it never bleeds over
    final hadOld = _resolvedCoverPath != null;
    _resolvedCoverPath = null;
    _coverTrackKey = t.key;
    if (hadOld && mounted) {
      setState(() {});
    }

    final path = await reader.getCoverPath(
      t.key,
      t.path,
      uri: t.uri,
      albumId: t.albumId,
      album: t.rawAlbum,
      folder: t.folder,
    );
    if (!mounted || widget.track?.key != t.key) return;
    final valid = (path != null && File(path).existsSync()) ? path : null;
    if (valid != _resolvedCoverPath) {
      setState(() => _resolvedCoverPath = valid);
    }
  }

  bool _hasTrackOverrideMedia() {
    final trackBg = widget.track?.overrideBgPath;
    return trackBg != null && trackBg.isNotEmpty && File(trackBg).existsSync();
  }

  String? _effectiveCustomMediaPath() {
    if (_hasTrackOverrideMedia()) {
      return widget.track!.overrideBgPath;
    }
    if (widget.config.bg == BackgroundStyle.customImage) {
      final globalBg = widget.config.customBgImagePath;
      if (globalBg != null &&
          globalBg.isNotEmpty &&
          File(globalBg).existsSync()) {
        return globalBg;
      }
    }
    return null;
  }

  BoxFit _effectiveFit() {
    if (_hasTrackOverrideMedia()) {
      final fit = ThemeConfig.parseFit(
        widget.track?.overrideBgFit,
        widget.config.bgFit,
      );
      return ThemeConfig.toBoxFit(fit);
    }
    return widget.config.boxFit;
  }

  Future<void> _syncVideo() async {
    if (!widget.allowVideo) {
      _disposeVideo();
      return;
    }
    final media = _effectiveCustomMediaPath();
    final isVideo = ThemeConfig.isVideoPath(media);

    if (!isVideo || media == null) {
      _disposeVideo();
      return;
    }
    if (_activeVideoPath == media && _videoCtrl != null) return;

    await _disposeVideo();
    _activeVideoPath = media;
    final ctrl = VideoPlayerController.file(
      File(media),
      videoPlayerOptions: VideoPlayerOptions(mixWithOthers: true),
    );
    _videoCtrl = ctrl;
    try {
      await ctrl.initialize();
      if (!mounted || _videoCtrl != ctrl) {
        await ctrl.dispose();
        return;
      }
      await ctrl.setLooping(true);
      await ctrl.setVolume(0.0);
      await ctrl.play();
      if (mounted) setState(() {});
    } catch (_) {}
  }

  Future<void> _disposeVideo() async {
    _activeVideoPath = null;
    final old = _videoCtrl;
    _videoCtrl = null;
    if (old != null) {
      await old.dispose();
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final cfg = widget.config;
    final isTrackCustom = _hasTrackOverrideMedia();
    final customMedia = _effectiveCustomMediaPath();
    final boxFit = _effectiveFit();
    // Keep per-track custom media crisp unless global mode is customImage with explicit blur
    final effectiveBlur = isTrackCustom
        ? (cfg.bg == BackgroundStyle.customImage ? cfg.blur : 0.0)
        : cfg.blur;

    Widget bgLayer;
    if (customMedia != null &&
        (widget.allowVideo || !ThemeConfig.isVideoPath(customMedia))) {
      if (ThemeConfig.isVideoPath(customMedia)) {
        bgLayer = _videoLayer(boxFit, scheme, effectiveBlur);
      } else {
        bgLayer = _photoLayer(File(customMedia), boxFit, effectiveBlur);
      }
    } else {
      switch (cfg.bg) {
        case BackgroundStyle.solid:
          bgLayer = ColoredBox(color: scheme.surface);
        case BackgroundStyle.gradient:
          bgLayer = DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: const Alignment(0.0, -0.55),
                radius: 1.35,
                colors: [
                  scheme.primary.withValues(alpha: 0.34),
                  scheme.surface,
                  Colors.black.withValues(alpha: 0.94),
                ],
                stops: const [0.0, 0.58, 1.0],
              ),
            ),
          );
        case BackgroundStyle.customImage:
          bgLayer = ColoredBox(color: scheme.surface);
        case BackgroundStyle.blurredCover:
          final cover = (_coverTrackKey == widget.track?.key)
              ? _resolvedCoverPath
              : null;
          if (cover != null && File(cover).existsSync()) {
            bgLayer = _photoLayer(File(cover), BoxFit.cover, cfg.blur);
          } else if (cfg.noCoverStyle == NoCoverStyle.solid) {
            bgLayer = ColoredBox(
              color: Color.alphaBlend(
                scheme.primary.withValues(alpha: 0.08),
                scheme.surface,
              ),
            );
          } else if (cfg.noCoverStyle == NoCoverStyle.gradient ||
              cfg.noCoverStyle == NoCoverStyle.wallpaperOrGradient) {
            final palette = trackFallbackGradientColors(widget.track, scheme);
            bgLayer = DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    palette[0].withValues(alpha: 0.72),
                    palette[1].withValues(alpha: 0.85),
                    scheme.surface,
                  ],
                  stops: const [0.0, 0.52, 1.0],
                ),
              ),
            );
          } else {
            // Deep obsidian + subtle accent glow
            bgLayer = DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: const Alignment(0.0, -0.45),
                  radius: 1.3,
                  colors: [
                    scheme.primary.withValues(alpha: 0.28),
                    scheme.surfaceContainerLow,
                    scheme.surface,
                  ],
                  stops: const [0.0, 0.55, 1.0],
                ),
              ),
            );
          }
      }
    }

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final dimAlpha = customMedia != null
        ? (cfg.bgDim * 0.65).clamp(0.0, 0.78)
        : cfg.bgDim.clamp(0.0, 0.9);

    return Stack(
      fit: StackFit.expand,
      children: [
        bgLayer,
        if (customMedia != null || cfg.bg != BackgroundStyle.solid)
          ColoredBox(
            color: (isDark ? Colors.black : Colors.white)
                .withValues(alpha: dimAlpha),
          ),
        if (widget.vignette &&
            (customMedia != null || cfg.bg != BackgroundStyle.solid))
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.black.withValues(alpha: 0.42),
                  Colors.transparent,
                  Colors.black.withValues(alpha: isDark ? 0.72 : 0.16),
                ],
                stops: const [0.0, 0.42, 1.0],
              ),
            ),
          ),
        widget.child,
      ],
    );
  }

  Widget _photoLayer(File file, BoxFit fit, double blurSigma) {
    final img = Image.file(
      file,
      fit: fit,
      width: double.infinity,
      height: double.infinity,
      errorBuilder: (_, _, _) => const SizedBox.shrink(),
    );
    final sigma = blurSigma.clamp(0.0, 48.0);
    if (sigma <= 0.1) return img;
    return ClipRect(
      child: ImageFiltered(
        imageFilter: ImageFilter.blur(sigmaX: sigma, sigmaY: sigma),
        child: img,
      ),
    );
  }

  Widget _videoLayer(BoxFit fit, ColorScheme scheme, double blurSigma) {
    final ctrl = _videoCtrl;
    if (ctrl == null || !ctrl.value.isInitialized) {
      return ColoredBox(color: scheme.surface);
    }
    final rawSize = ctrl.value.size;
    final rot = ctrl.value.rotationCorrection;
    final swapped = rot == 90 || rot == 270;
    final vidW = (swapped ? rawSize.height : rawSize.width) > 0
        ? (swapped ? rawSize.height : rawSize.width)
        : 1080.0;
    final vidH = (swapped ? rawSize.width : rawSize.height) > 0
        ? (swapped ? rawSize.width : rawSize.height)
        : 1920.0;

    // Direct LayoutBuilder sizing ensures BoxFit.fill genuinely stretches Android video Textures
    // without FittedBox non-uniform matrix issues.
    final Widget video = LayoutBuilder(
      builder: (context, constraints) {
        final boxW = constraints.maxWidth;
        final boxH = constraints.maxHeight;
        if (boxW <= 0 || boxH <= 0) return const SizedBox.shrink();

        if (fit == BoxFit.fill) {
          return SizedBox(
            width: boxW,
            height: boxH,
            child: VideoPlayer(ctrl),
          );
        }

        double targetW;
        double targetH;
        switch (fit) {
          case BoxFit.cover:
            final scale = math.max(boxW / vidW, boxH / vidH);
            targetW = vidW * scale;
            targetH = vidH * scale;
          case BoxFit.contain:
            final scale = math.min(boxW / vidW, boxH / vidH);
            targetW = vidW * scale;
            targetH = vidH * scale;
          case BoxFit.fitWidth:
            final scale = boxW / vidW;
            targetW = boxW;
            targetH = vidH * scale;
          case BoxFit.fitHeight:
            final scale = boxH / vidH;
            targetW = vidW * scale;
            targetH = boxH;
          default:
            final scale = math.max(boxW / vidW, boxH / vidH);
            targetW = vidW * scale;
            targetH = vidH * scale;
        }

        return ClipRect(
          child: ColoredBox(
            color: Colors.black,
            child: OverflowBox(
              maxWidth: double.infinity,
              maxHeight: double.infinity,
              alignment: Alignment.center,
              child: SizedBox(
                width: targetW,
                height: targetH,
                child: VideoPlayer(ctrl),
              ),
            ),
          ),
        );
      },
    );

    final sigma = blurSigma.clamp(0.0, 48.0);
    if (sigma <= 0.1) return video;
    return ClipRect(
      child: ImageFiltered(
        imageFilter: ImageFilter.blur(sigmaX: sigma, sigmaY: sigma),
        child: video,
      ),
    );
  }
}

/// Soft ambient backdrop used behind library & sub-screens when glassPanels is on.
class AmbientBackdrop extends ConsumerWidget {
  const AmbientBackdrop({
    super.key,
    required this.child,
  });

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    final track = ref.watch(currentTrackProvider).value;
    final cfg = ref.watch(themeControllerProvider).config;

    if (!cfg.glassPanels) {
      return child;
    }

    return Stack(
      fit: StackFit.expand,
      children: [
        ColoredBox(color: scheme.surface),
        if (track != null &&
            (track.overrideBgPath != null ||
                cfg.bg == BackgroundStyle.blurredCover ||
                cfg.bg == BackgroundStyle.customImage))
          Opacity(
            opacity: 0.32,
            child: BlurredBackground(
              config: cfg.copyWith(blur: 36, bgDim: 0.62),
              track: track,
              vignette: false,
              allowVideo: false,
              child: const SizedBox.shrink(),
            ),
          ),
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: RadialGradient(
              center: const Alignment(-0.75, -0.9),
              radius: 1.55,
              colors: [
                scheme.primary.withValues(alpha: 0.16),
                scheme.surface.withValues(alpha: track != null ? 0.72 : 1.0),
              ],
            ),
          ),
        ),
        child,
      ],
    );
  }
}
