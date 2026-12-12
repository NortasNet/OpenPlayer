import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import '../theme/theme_config.dart';

class StyledProgressBar extends StatefulWidget {
  const StyledProgressBar({
    super.key,
    required this.value,
    required this.max,
    required this.style,
    required this.isPlaying,
    required this.onChanged,
    required this.onChangeEnd,
    this.animationSpeed = 1.0,
  });

  final double value;
  final double max;
  final ProgressStyle style;
  final bool isPlaying;
  final ValueChanged<double> onChanged;
  final ValueChanged<double> onChangeEnd;
  final double animationSpeed;

  @override
  State<StyledProgressBar> createState() => _StyledProgressBarState();
}

class _StyledProgressBarState extends State<StyledProgressBar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _waveCtrl;

  @override
  void initState() {
    super.initState();
    _waveCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );
    _syncAnim();
  }

  @override
  void didUpdateWidget(covariant StyledProgressBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isPlaying != widget.isPlaying ||
        oldWidget.style != widget.style ||
        oldWidget.animationSpeed != widget.animationSpeed) {
      _syncAnim();
    }
  }

  void _syncAnim() {
    if (widget.style == ProgressStyle.wavy &&
        widget.isPlaying &&
        widget.animationSpeed > 0.01) {
      _waveCtrl.duration = Duration(
        milliseconds: (1400 / widget.animationSpeed).round().clamp(400, 4000),
      );
      if (!_waveCtrl.isAnimating) _waveCtrl.repeat();
    } else {
      _waveCtrl.stop();
    }
  }

  @override
  void dispose() {
    _waveCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final safeMax = widget.max <= 0 ? 1.0 : widget.max;
    final ratio = (widget.value / safeMax).clamp(0.0, 1.0);
    final scheme = Theme.of(context).colorScheme;

    if (widget.style == ProgressStyle.line) {
      return SliderTheme(
        data: SliderTheme.of(context).copyWith(
          trackHeight: 5,
          thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 7),
        ),
        child: Slider(
          value: widget.value.clamp(0.0, safeMax),
          min: 0,
          max: safeMax,
          onChanged: widget.onChanged,
          onChangeEnd: widget.onChangeEnd,
        ),
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        void handleTouch(double dx) {
          final frac = (dx / width).clamp(0.0, 1.0);
          widget.onChanged(frac * safeMax);
        }

        void handleEnd(double dx) {
          final frac = (dx / width).clamp(0.0, 1.0);
          widget.onChangeEnd(frac * safeMax);
        }

        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onHorizontalDragDown: (d) => handleTouch(d.localPosition.dx),
          onHorizontalDragUpdate: (d) => handleTouch(d.localPosition.dx),
          onHorizontalDragEnd: (d) => handleEnd(ratio * width),
          onTapDown: (d) {
            handleTouch(d.localPosition.dx);
            handleEnd(d.localPosition.dx);
          },
          child: SizedBox(
            height: 36,
            width: double.infinity,
            child: AnimatedBuilder(
              animation: _waveCtrl,
              builder: (_, _) {
                return CustomPaint(
                  painter: _ProgressPainter(
                    ratio: ratio,
                    style: widget.style,
                    phase: _waveCtrl.value * math.pi * 2,
                    activeColor: scheme.primary,
                    inactiveColor:
                        scheme.surfaceContainerHighest.withValues(alpha: 0.7),
                  ),
                );
              },
            ),
          ),
        );
      },
    );
  }
}

class _ProgressPainter extends CustomPainter {
  const _ProgressPainter({
    required this.ratio,
    required this.style,
    required this.phase,
    required this.activeColor,
    required this.inactiveColor,
  });

  final double ratio;
  final ProgressStyle style;
  final double phase;
  final Color activeColor;
  final Color inactiveColor;

  @override
  void paint(Canvas canvas, Size size) {
    final cy = size.height / 2;
    final splitX = (size.width * ratio).clamp(0.0, size.width);

    if (style == ProgressStyle.thin) {
      final bg = Paint()
        ..color = inactiveColor
        ..strokeWidth = 2.2
        ..strokeCap = StrokeCap.round;
      final fg = Paint()
        ..color = activeColor
        ..strokeWidth = 2.6
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(Offset(0, cy), Offset(size.width, cy), bg);
      canvas.drawLine(Offset(0, cy), Offset(splitX, cy), fg);
      canvas.drawCircle(Offset(splitX, cy), 5, Paint()..color = activeColor);
      return;
    }

    if (style == ProgressStyle.segmented) {
      const count = 32;
      const gap = 3.0;
      final segW = (size.width - gap * (count - 1)) / count;
      for (var i = 0; i < count; i++) {
        final x = i * (segW + gap);
        final active = (i + 0.5) / count <= ratio;
        final rect = RRect.fromRectAndRadius(
          Rect.fromLTWH(x, cy - 3.5, segW, 7),
          const Radius.circular(3.5),
        );
        canvas.drawRRect(
          rect,
          Paint()..color = active ? activeColor : inactiveColor,
        );
      }
      return;
    }

    // Wavy (Android 13+ style)
    final bgPaint = Paint()
      ..color = inactiveColor
      ..strokeWidth = 3.2
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(splitX, cy), Offset(size.width, cy), bgPaint);

    if (splitX > 1) {
      final path = Path();
      const amplitude = 3.2;
      const wavelength = 24.0;
      path.moveTo(0, cy + math.sin(-phase) * amplitude);
      for (double x = 2; x <= splitX; x += 2) {
        final y = cy + math.sin((x / wavelength) * math.pi * 2 - phase) * amplitude;
        path.lineTo(x, y);
      }
      final wavePaint = Paint()
        ..color = activeColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.4
        ..strokeCap = StrokeCap.round;
      canvas.drawPath(path, wavePaint);
    }

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(splitX, cy), width: 4.5, height: 16),
        const Radius.circular(3),
      ),
      Paint()..color = activeColor,
    );
  }

  @override
  bool shouldRepaint(covariant _ProgressPainter oldDelegate) =>
      oldDelegate.ratio != ratio ||
      oldDelegate.style != style ||
      oldDelegate.phase != phase ||
      oldDelegate.activeColor != activeColor ||
      oldDelegate.inactiveColor != inactiveColor;
}
