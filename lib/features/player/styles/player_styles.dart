import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import '../../../data/models/track.dart';
import '../../../theme/theme_config.dart';
import '../../../widgets/cover_art.dart';

class VinylCoverWidget extends StatefulWidget {
  const VinylCoverWidget({
    super.key,
    required this.track,
    required this.size,
    required this.isPlaying,
    required this.animationSpeed,
    this.heroTag,
  });

  final Track track;
  final double size;
  final bool isPlaying;
  final double animationSpeed;
  final String? heroTag;

  @override
  State<VinylCoverWidget> createState() => _VinylCoverWidgetState();
}

class _VinylCoverWidgetState extends State<VinylCoverWidget>
    with SingleTickerProviderStateMixin {
  late final AnimationController _spinCtrl;

  @override
  void initState() {
    super.initState();
    _spinCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 12),
    );
    _syncSpin();
  }

  @override
  void didUpdateWidget(covariant VinylCoverWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isPlaying != widget.isPlaying ||
        oldWidget.animationSpeed != widget.animationSpeed) {
      _syncSpin();
    }
  }

  void _syncSpin() {
    if (widget.isPlaying && widget.animationSpeed > 0.01) {
      _spinCtrl.duration = Duration(
        milliseconds: (12000 / widget.animationSpeed).round().clamp(3000, 30000),
      );
      if (!_spinCtrl.isAnimating) _spinCtrl.repeat();
    } else {
      _spinCtrl.stop();
    }
  }

  @override
  void dispose() {
    _spinCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final discSize = widget.size;
    final innerArt = discSize * 0.56;

    return AnimatedBuilder(
      animation: _spinCtrl,
      builder: (_, child) {
        return Transform.rotate(
          angle: _spinCtrl.value * math.pi * 2,
          child: child,
        );
      },
      child: Container(
        width: discSize,
        height: discSize,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: const SweepGradient(
            colors: [
              Color(0xFF141418),
              Color(0xFF282830),
              Color(0xFF111115),
              Color(0xFF2A2A34),
              Color(0xFF141418),
            ],
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.48),
              blurRadius: 24,
              offset: const Offset(0, 10),
            ),
          ],
          border: Border.all(
            color: scheme.primary.withValues(alpha: 0.35),
            width: 2,
          ),
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            // Vinyl grooves
            for (final frac in [0.88, 0.78, 0.68])
              Container(
                width: discSize * frac,
                height: discSize * frac,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.06),
                  ),
                ),
              ),
            CoverArt(
              track: widget.track,
              size: innerArt,
              shape: CoverShape.circle,
              heroTag: widget.heroTag,
              allowVideoFallback: true,
            ),
            // Center spindle hole
            Container(
              width: discSize * 0.08,
              height: discSize * 0.08,
              decoration: BoxDecoration(
                color: scheme.surface,
                shape: BoxShape.circle,
                border: Border.all(color: scheme.primary, width: 2),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
