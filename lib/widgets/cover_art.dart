import 'dart:io';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import '../core/providers.dart';
import '../data/models/track.dart';
import '../theme/theme_config.dart';

class CoverArt extends ConsumerStatefulWidget {
  const CoverArt({
    super.key,
    required this.track,
    this.size = 52,
    this.borderRadius = 12,
    this.shape = CoverShape.rounded,
    this.heroTag,
    this.elevation = 0,
  });

  final Track track;
  final double size;
  final double borderRadius;
  final CoverShape shape;
  final String? heroTag;
  final double elevation;

  @override
  ConsumerState<CoverArt> createState() => _CoverArtState();
}

class _CoverArtState extends ConsumerState<CoverArt> {
  String? _resolvedPath;
  String? _lastKey;

  @override
  void initState() {
    super.initState();
    _resolve();
  }

  @override
  void didUpdateWidget(covariant CoverArt oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.track.key != widget.track.key ||
        oldWidget.track.overrideCoverPath != widget.track.overrideCoverPath) {
      _resolve();
    }
  }

  Future<void> _resolve() async {
    final override = widget.track.overrideCoverPath;
    if (override != null &&
        override.isNotEmpty &&
        File(override).existsSync()) {
      setState(() {
        _resolvedPath = override;
        _lastKey = widget.track.key;
      });
      return;
    }

    final reader = ref.read(metadataReaderProvider);
    final syncCached = reader.getCachedCoverSync(widget.track.key);
    if (syncCached != null) {
      setState(() {
        _resolvedPath = syncCached;
        _lastKey = widget.track.key;
      });
      return;
    }

    if (_lastKey != widget.track.key) {
      _resolvedPath = null;
      _lastKey = widget.track.key;
    }

    final key = widget.track.key;
    final path = await reader.getCoverPath(
      key,
      widget.track.path,
      uri: widget.track.uri,
      albumId: widget.track.albumId,
    );
    if (!mounted || widget.track.key != key) return;
    if (path != _resolvedPath) {
      setState(() => _resolvedPath = path);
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

    Widget child;
    if (_resolvedPath != null && File(_resolvedPath!).existsSync()) {
      child = Image.file(
        File(_resolvedPath!),
        width: widget.size,
        height: widget.size,
        fit: BoxFit.cover,
        cacheWidth: (widget.size * 2.5).round().clamp(120, 1024),
        errorBuilder: (_, _, _) => _placeholder(scheme),
      );
    } else {
      child = _placeholder(scheme);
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

  Widget _placeholder(ColorScheme scheme) {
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
  }
}
