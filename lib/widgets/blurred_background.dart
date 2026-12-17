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

class _BlurredBackgroundState extends ConsumerState<BlurredBackground>
    with WidgetsBindingObserver {
  String? _resolvedCoverPath;
  String? _coverTrackKey;
  VideoPlayerController? _videoCtrl;
  String? _activeVideoPath;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _resolveCover();
    _syncVideo();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final ctrl = _videoCtrl;
    if (ctrl == null || !ctrl.value.isInitialized) return;
    if (state == AppLifecycleState.resumed) {
      if (!ctrl.value.isPlaying) {
        ctrl.play();
      }
    } else if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive) {
      if (ctrl.value.isPlaying) {
        ctrl.pause();
      }
    }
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
    WidgetsBinding.instance.removeObserver(this);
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
    if (_activeVideoPath == media && _videoCtrl != null) {
      if (_videoCtrl!.value.isInitialized && !_videoCtrl!.value.isPlaying) {
        await _videoCtrl!.play();
      }
      return;
    }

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
          bgLayer = _AnimatedAuroraBackdrop(
            primary: scheme.primary,
            secondary: scheme.secondary,
            surface: scheme.surface,
            speed: cfg.animationSpeed,
          );
        case BackgroundStyle.customImage:
          bgLayer = _AnimatedAuroraBackdrop(
            primary: scheme.primary,
            secondary: scheme.secondary,
            surface: scheme.surface,
            speed: cfg.animationSpeed,
          );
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
            bgLayer = _AnimatedAuroraBackdrop(
              primary: palette[0],
              secondary: palette[1],
              surface: scheme.surface,
              speed: cfg.animationSpeed,
            );
          } else {
            bgLayer = _AnimatedAuroraBackdrop(
              primary: scheme.primary,
              secondary: scheme.secondary,
              surface: scheme.surface,
              speed: cfg.animationSpeed,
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

    final isCurrentRoute = ModalRoute.of(context)?.isCurrent ?? true;
    final hasAnyCustomMedia = hasActiveCustomWallpaper(cfg, track);

    return Stack(
      fit: StackFit.expand,
      children: [
        ColoredBox(color: scheme.surface),
        if (hasAnyCustomMedia ||
            (track != null && cfg.bg == BackgroundStyle.blurredCover))
          Opacity(
            opacity: hasAnyCustomMedia ? 0.52 : 0.34,
            child: BlurredBackground(
              config: cfg.copyWith(
                blur: hasAnyCustomMedia ? cfg.blur.clamp(0.0, 12.0) : 36,
                bgDim: 0.45,
              ),
              track: track,
              vignette: false,
              allowVideo: isCurrentRoute,
              child: const SizedBox.shrink(),
            ),
          ),
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: RadialGradient(
              center: const Alignment(-0.75, -0.9),
              radius: 1.55,
              colors: [
                scheme.primary.withValues(alpha: 0.14),
                scheme.surface
                    .withValues(alpha: hasAnyCustomMedia ? 0.55 : (track != null ? 0.72 : 1.0)),
              ],
            ),
          ),
        ),
        child,
      ],
    );
  }
}

/// Smooth GPU-lightweight animated midnight aurora background shown when no photo/video
/// wallpaper is set, keeping the default player canvas visually alive.
class _AnimatedAuroraBackdrop extends StatefulWidget {
  const _AnimatedAuroraBackdrop({
    required this.primary,
    required this.secondary,
    required this.surface,
    required this.speed,
  });

  final Color primary;
  final Color secondary;
  final Color surface;
  final double speed;

  @override
  State<_AnimatedAuroraBackdrop> createState() =>
      _AnimatedAuroraBackdropState();
}

class _AnimatedAuroraBackdropState extends State<_AnimatedAuroraBackdrop>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 14),
    );
    _syncSpeed();
  }

  @override
  void didUpdateWidget(covariant _AnimatedAuroraBackdrop oldWidget) {
    super.didUpdateWidget(oldWidget);
    if ((oldWidget.speed - widget.speed).abs() > 0.01) {
      _syncSpeed();
    }
  }

  void _syncSpeed() {
    if (widget.speed <= 0.01) {
      _ctrl.stop();
      return;
    }
    _ctrl.duration = Duration(
      milliseconds: (14000 / widget.speed).round().clamp(4500, 32000),
    );
    if (!_ctrl.isAnimating) {
      _ctrl.repeat();
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: _ctrl,
        builder: (_, _) => CustomPaint(
          painter: _AuroraPainter(
            phase: _ctrl.value * math.pi * 2.0,
            primary: widget.primary,
            secondary: widget.secondary,
            surface: widget.surface,
          ),
          size: Size.infinite,
        ),
      ),
    );
  }
}

class _AuroraPainter extends CustomPainter {
  const _AuroraPainter({
    required this.phase,
    required this.primary,
    required this.secondary,
    required this.surface,
  });

  final double phase;
  final Color primary;
  final Color secondary;
  final Color surface;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final maxDim = math.max(size.width, size.height).clamp(1.0, 4096.0);

    canvas.drawRect(rect, Paint()..color = surface);

    final c1 = Offset(
      size.width * (0.28 + 0.22 * math.cos(phase)),
      size.height * (0.26 + 0.14 * math.sin(phase * 1.1)),
    );
    canvas.drawRect(
      rect,
      Paint()
        ..shader = RadialGradient(
          colors: [primary.withValues(alpha: 0.48), Colors.transparent],
        ).createShader(Rect.fromCircle(center: c1, radius: maxDim * 0.62)),
    );

    final c2 = Offset(
      size.width * (0.74 + 0.20 * math.sin(phase * 0.9 + 1.1)),
      size.height * (0.68 + 0.16 * math.cos(phase * 0.8)),
    );
    canvas.drawRect(
      rect,
      Paint()
        ..shader = RadialGradient(
          colors: [secondary.withValues(alpha: 0.42), Colors.transparent],
        ).createShader(Rect.fromCircle(center: c2, radius: maxDim * 0.58)),
    );
  }

  @override
  bool shouldRepaint(covariant _AuroraPainter oldDelegate) =>
      oldDelegate.phase != phase ||
      oldDelegate.primary != primary ||
      oldDelegate.secondary != secondary ||
      oldDelegate.surface != surface;
}
