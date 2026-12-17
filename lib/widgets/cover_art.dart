import 'dart:io';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:video_player/video_player.dart';
import '../core/providers.dart';
import '../data/models/track.dart';
import '../theme/theme_config.dart';
import '../theme/theme_controller.dart';

/// Deterministic, non-monotone atmospheric gradient colors for a track without cover art.
List<Color> trackFallbackGradientColors(Track? track, ColorScheme scheme) {
  if (track == null) {
    return [
      scheme.primary.withValues(alpha: 0.72),
      scheme.secondary.withValues(alpha: 0.56),
      scheme.surfaceContainerHigh,
    ];
  }

  var hash = 2166136261;
  final seedStr = '${track.title}|${track.artist}|${track.key}';
  for (var i = 0; i < seedStr.length; i++) {
    hash ^= seedStr.codeUnitAt(i);
    hash = (hash * 16777619) & 0x7FFFFFFF;
  }

  final h1 = (hash % 360).toDouble();
  final h2 = (h1 + 42 + ((hash >> 8) % 68)) % 360.0;
  final h3 = (h1 + 175 + ((hash >> 16) % 45)) % 360.0;

  final c1 = HSLColor.fromAHSL(1.0, h1, 0.66, 0.38).toColor();
  final c2 = HSLColor.fromAHSL(1.0, h2, 0.58, 0.24).toColor();
  final c3 = HSLColor.fromAHSL(1.0, h3, 0.45, 0.14).toColor();
  return [c1, c2, c3];
}

class CoverArt extends ConsumerStatefulWidget {
  const CoverArt({
    super.key,
    required this.track,
    this.size = 52,
    this.borderRadius = 12,
    this.shape = CoverShape.rounded,
    this.heroTag,
    this.elevation = 0,
    this.allowVideoFallback = false,
  });

  final Track track;
  final double size;
  final double borderRadius;
  final CoverShape shape;
  final String? heroTag;
  final double elevation;
  final bool allowVideoFallback;

  @override
  ConsumerState<CoverArt> createState() => _CoverArtState();
}

class _CoverArtState extends ConsumerState<CoverArt>
    with WidgetsBindingObserver {
  String? _resolvedPath;
  String? _lastKey;
  VideoPlayerController? _videoCtrl;
  String? _activeVideoPath;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _resolve();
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
  void didUpdateWidget(covariant CoverArt oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.track.key != widget.track.key ||
        oldWidget.track.overrideCoverPath != widget.track.overrideCoverPath ||
        oldWidget.track.overrideBgPath != widget.track.overrideBgPath) {
      _resolve();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _disposeVideo();
    super.dispose();
  }

  Future<void> _resolve() async {
    final track = widget.track;
    final override = track.overrideCoverPath;
    if (override != null &&
        override.isNotEmpty &&
        File(override).existsSync()) {
      _resolvedPath = override;
      _lastKey = track.key;
      if (mounted) setState(() {});
      return;
    }

    final reader = ref.read(metadataReaderProvider);
    final syncCached = reader.getCachedCoverSync(track.key);
    if (syncCached != null && File(syncCached).existsSync()) {
      _resolvedPath = syncCached;
      _lastKey = track.key;
      if (mounted) setState(() {});
      return;
    }

    // Clear stale cover immediately so previous track's art is never shown on a coverless track
    final hadOld = _resolvedPath != null;
    _resolvedPath = null;
    _lastKey = track.key;
    if (hadOld && mounted) {
      setState(() {});
    }

    final key = track.key;
    final path = await reader.getCoverPath(
      key,
      track.path,
      uri: track.uri,
      albumId: track.albumId,
      album: track.rawAlbum,
      folder: track.folder,
    );
    if (!mounted || widget.track.key != key) return;
    final validPath =
        (path != null && File(path).existsSync()) ? path : null;
    if (validPath != _resolvedPath) {
      setState(() => _resolvedPath = validPath);
    }
  }

  String? _fallbackWallpaperPath(ThemeConfig cfg) {
    if (cfg.noCoverStyle != NoCoverStyle.wallpaperOrGradient) return null;
    final trackBg = widget.track.overrideBgPath;
    if (trackBg != null && trackBg.isNotEmpty && File(trackBg).existsSync()) {
      return trackBg;
    }
    if (cfg.bg == BackgroundStyle.customImage) {
      final globalBg = cfg.customBgImagePath;
      if (globalBg != null &&
          globalBg.isNotEmpty &&
          File(globalBg).existsSync()) {
        return globalBg;
      }
    }
    return null;
  }

  void _syncFallbackVideo(String? videoPath) {
    if (!widget.allowVideoFallback || videoPath == null) {
      if (_videoCtrl != null || _activeVideoPath != null) {
        _disposeVideo();
      }
      return;
    }
    if (_activeVideoPath == videoPath) return;
    _activeVideoPath = videoPath;
    _initFallbackVideo(videoPath);
  }

  Future<void> _initFallbackVideo(String path) async {
    final old = _videoCtrl;
    _videoCtrl = null;
    if (old != null) {
      await old.dispose();
    }
    if (!mounted || _activeVideoPath != path) return;
    final ctrl = VideoPlayerController.file(
      File(path),
      videoPlayerOptions: VideoPlayerOptions(mixWithOthers: true),
    );
    _videoCtrl = ctrl;
    try {
      await ctrl.initialize();
      if (!mounted || _videoCtrl != ctrl || _activeVideoPath != path) {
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

  ShapeBorder _shapeBorder() {
    switch (widget.shape) {
      case CoverShape.square:
        return const RoundedRectangleBorder(borderRadius: BorderRadius.zero);
      case CoverShape.rounded:
        return RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(widget.borderRadius),
        );
      case CoverShape.circle:
        return const CircleBorder();
      case CoverShape.squircle:
        return ContinuousRectangleBorder(
          borderRadius: BorderRadius.circular(widget.borderRadius * 2.1),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final cfg = ref.watch(themeControllerProvider).config;

    final hasValidCover = _lastKey == widget.track.key &&
        _resolvedPath != null &&
        File(_resolvedPath!).existsSync();

    final fallbackMedia = hasValidCover ? null : _fallbackWallpaperPath(cfg);
    final fallbackVideo =
        (fallbackMedia != null && ThemeConfig.isVideoPath(fallbackMedia))
            ? fallbackMedia
            : null;
    _syncFallbackVideo(fallbackVideo);

    Widget child;
    if (hasValidCover) {
      child = Image.file(
        File(_resolvedPath!),
        key: ValueKey(_resolvedPath),
        width: widget.size,
        height: widget.size,
        fit: BoxFit.cover,
        cacheWidth: (widget.size * 2.5).round().clamp(120, 1024),
        errorBuilder: (_, _, _) => _placeholder(scheme, cfg, fallbackMedia),
      );
    } else {
      child = _placeholder(scheme, cfg, fallbackMedia);
    }

    final shape = _shapeBorder();
    final clipped = Container(
      width: widget.size,
      height: widget.size,
      decoration: ShapeDecoration(
        shape: shape,
        shadows: widget.elevation > 0
            ? [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.28),
                  blurRadius: widget.elevation * 2.2,
                  offset: Offset(0, widget.elevation * 0.6),
                ),
              ]
            : null,
      ),
      clipBehavior: Clip.antiAlias,
      child: child,
    );

    if (widget.heroTag != null) {
      return Hero(tag: widget.heroTag!, child: clipped);
    }
    return clipped;
  }

  Widget _placeholder(
    ColorScheme scheme,
    ThemeConfig cfg,
    String? fallbackMedia,
  ) {
    // 1. Custom photo or video wallpaper as cover fallback
    if (fallbackMedia != null &&
        cfg.noCoverStyle == NoCoverStyle.wallpaperOrGradient) {
      if (ThemeConfig.isVideoPath(fallbackMedia)) {
        final ctrl = _videoCtrl;
        if (widget.allowVideoFallback &&
            ctrl != null &&
            ctrl.value.isInitialized) {
          final vSize = ctrl.value.size;
          final rot = ctrl.value.rotationCorrection;
          final isQuarterTurn = rot == 90 || rot == 270;
          final rawW = isQuarterTurn ? vSize.height : vSize.width;
          final rawH = isQuarterTurn ? vSize.width : vSize.height;
          final aspect = (rawW > 0 && rawH > 0) ? rawW / rawH : 1.0;
          final box = widget.size;
          final targetW = aspect >= 1.0 ? box * aspect : box;
          final targetH = aspect >= 1.0 ? box : box / aspect;
          return ClipRect(
            child: OverflowBox(
              maxWidth: double.infinity,
              maxHeight: double.infinity,
              child: SizedBox(
                width: targetW,
                height: targetH,
                child: VideoPlayer(ctrl),
              ),
            ),
          );
        }
      } else {
        return Image.file(
          File(fallbackMedia),
          key: ValueKey('bg_cover_$fallbackMedia'),
          width: widget.size,
          height: widget.size,
          fit: BoxFit.cover,
          cacheWidth: (widget.size * 2.5).round().clamp(120, 1024),
          errorBuilder: (_, _, _) => _gradientArt(scheme),
        );
      }
    }

    // 2. Style-based fallback (monotone / non-monotone gradient / classic icon)
    switch (cfg.noCoverStyle) {
      case NoCoverStyle.solid:
        return Container(
          width: widget.size,
          height: widget.size,
          decoration: BoxDecoration(
            color: Color.alphaBlend(
              scheme.primary.withValues(alpha: 0.16),
              scheme.surfaceContainerHigh,
            ),
          ),
          child: Center(
            child: Container(
              width: widget.size * 0.42,
              height: widget.size * 0.42,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: scheme.primary.withValues(alpha: 0.34),
                  width: (widget.size * 0.025).clamp(1.5, 4.0),
                ),
              ),
            ),
          ),
        );
      case NoCoverStyle.icon:
        return Container(
          width: widget.size,
          height: widget.size,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                scheme.primaryContainer.withValues(alpha: 0.9),
                scheme.secondaryContainer.withValues(alpha: 0.8),
              ],
            ),
          ),
          child: Icon(
            Icons.music_note_rounded,
            size: widget.size * 0.44,
            color: scheme.onPrimaryContainer.withValues(alpha: 0.85),
          ),
        );
      case NoCoverStyle.gradient:
      case NoCoverStyle.wallpaperOrGradient:
        return _gradientArt(scheme);
    }
  }

  Widget _gradientArt(ColorScheme scheme) {
    final palette = trackFallbackGradientColors(widget.track, scheme);
    return Container(
      width: widget.size,
      height: widget.size,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: palette,
          stops: const [0.0, 0.56, 1.0],
        ),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: const Alignment(-0.45, -0.5),
                radius: 1.05,
                colors: [
                  Colors.white.withValues(alpha: 0.22),
                  Colors.transparent,
                ],
              ),
            ),
          ),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: const Alignment(0.65, 0.7),
                radius: 0.95,
                colors: [
                  scheme.primary.withValues(alpha: 0.28),
                  Colors.transparent,
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
