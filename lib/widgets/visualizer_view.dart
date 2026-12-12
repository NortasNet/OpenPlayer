import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:permission_handler/permission_handler.dart';
import '../core/providers.dart';
import '../theme/theme_config.dart';
import '../theme/theme_controller.dart';

class VisualizerView extends ConsumerStatefulWidget {
  const VisualizerView({
    super.key,
    required this.style,
    this.height = 60,
    this.child,
  });

  final VisualizerStyle style;
  final double height;
  final Widget? child;

  @override
  ConsumerState<VisualizerView> createState() => _VisualizerViewState();
}

class _VisualizerViewState extends ConsumerState<VisualizerView> {
  static const _cmd = MethodChannel('openplayer/visualizer_cmd');
  static const _events = EventChannel('openplayer/visualizer');

  StreamSubscription<dynamic>? _fftSub;
  StreamSubscription<int?>? _sidSub;
  StreamSubscription<bool>? _playSub;
  List<double> _bands = List<double>.filled(48, 0.0);
  List<double> _peaks = List<double>.filled(48, 0.0);
  bool _permissionRequested = false;

  @override
  void initState() {
    super.initState();
    _initVisualizer();
  }

  @override
  void dispose() {
    _fftSub?.cancel();
    _sidSub?.cancel();
    _playSub?.cancel();
    _cmd.invokeMethod('stop').catchError((_) {});
    super.dispose();
  }

  Future<void> _initVisualizer() async {
    var status = await Permission.microphone.status;
    if (!status.isGranted && !_permissionRequested) {
      _permissionRequested = true;
      status = await Permission.microphone.request();
    }

    if (!status.isGranted) {
      if (mounted) {
        final themeCtrl = ref.read(themeControllerProvider.notifier);
        final cfg = ref.read(themeControllerProvider).config;
        if (cfg.showVisualizer) {
          await themeCtrl.updateConfig(cfg.copyWith(showVisualizer: false));
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text(
                  'Для визуализатора нужно разрешение микрофона (аудиоанализа).',
                ),
              ),
            );
          }
        }
      }
      return;
    }

    _fftSub = _events.receiveBroadcastStream().listen((event) {
      if (!mounted || event is! List) return;
      final next = event.map((e) => (e as num).toDouble()).toList();
      setState(() {
        if (_bands.length != next.length) {
          _bands = next;
          _peaks = List<double>.from(next);
        } else {
          for (var i = 0; i < next.length; i++) {
            final v = next[i].clamp(0.0, 1.0);
            // Snappy rise on beats, lively gravity fall
            if (v > _bands[i]) {
              _bands[i] = _bands[i] * 0.16 + v * 0.84;
            } else {
              _bands[i] = math.max(v, _bands[i] * 0.72 - 0.015).clamp(0.0, 1.0);
            }
            if (_bands[i] >= _peaks[i]) {
              _peaks[i] = _bands[i];
            } else {
              _peaks[i] = (_peaks[i] - 0.022).clamp(0.0, 1.0);
            }
          }
        }
      });
    });

    final handler = ref.read(audioHandlerProvider);
    _sidSub = handler.activeSessionIdStream.listen((sid) {
      if (sid != null && sid > 0 && handler.isPlaying) {
        _start(sid);
      }
    });
    _playSub = handler.playingStream.listen((playing) {
      final sid = handler.activeSessionId;
      if (playing && sid != null && sid > 0) {
        _start(sid);
      } else {
        _cmd.invokeMethod('stop').catchError((_) {});
        if (mounted) {
          setState(() {
            _bands = List<double>.filled(_bands.length, 0.0);
            _peaks = List<double>.filled(_peaks.length, 0.0);
          });
        }
      }
    });

    final sid = handler.activeSessionId;
    if (handler.isPlaying && sid != null && sid > 0) {
      await _start(sid);
    }
  }

  Future<void> _start(int sid) async {
    try {
      await _cmd.invokeMethod('start', {'sessionId': sid});
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    // Keep end color bright & vibrant (never muddy dark gray on the right side)
    final accentEnd = Color.lerp(
      scheme.tertiary,
      Colors.white,
      Theme.of(context).brightness == Brightness.dark ? 0.22 : 0.0,
    )!;

    if (widget.style == VisualizerStyle.circle && widget.child != null) {
      return CustomPaint(
        painter: _VisualizerPainter(
          bands: _bands,
          peaks: _peaks,
          style: VisualizerStyle.circle,
          primary: scheme.primary,
          secondary: accentEnd,
        ),
        child: widget.child,
      );
    }

    return SizedBox(
      height: widget.height,
      width: double.infinity,
      child: CustomPaint(
        painter: _VisualizerPainter(
          bands: _bands,
          peaks: _peaks,
          style: widget.style,
          primary: scheme.primary,
          secondary: accentEnd,
        ),
      ),
    );
  }
}

class _VisualizerPainter extends CustomPainter {
  const _VisualizerPainter({
    required this.bands,
    required this.peaks,
    required this.style,
    required this.primary,
    required this.secondary,
  });

  final List<double> bands;
  final List<double> peaks;
  final VisualizerStyle style;
  final Color primary;
  final Color secondary;

  @override
  void paint(Canvas canvas, Size size) {
    if (bands.isEmpty) return;

    if (style == VisualizerStyle.bars) {
      final count = math.min(36, bands.length);
      const gap = 3.5;
      final barW = ((size.width - gap * (count - 1)) / count).clamp(2.5, 12.0);
      final totalW = count * barW + (count - 1) * gap;
      final startX = (size.width - totalW) / 2;

      for (var i = 0; i < count; i++) {
        final amp = bands[i].clamp(0.06, 1.0);
        final peak = (i < peaks.length ? peaks[i] : amp).clamp(0.06, 1.0);
        final h = amp * (size.height - 5);
        final x = startX + i * (barW + gap);
        final color = Color.lerp(primary, secondary, i / count)!;

        final rect = RRect.fromRectAndRadius(
          Rect.fromLTWH(x, size.height - h, barW, h),
          Radius.circular(barW / 2),
        );
        canvas.drawRRect(
          rect,
          Paint()..color = color.withValues(alpha: 0.9),
        );

        // Peak cap dot
        final peakY = (size.height - peak * (size.height - 5) - 4).clamp(0.0, size.height - 3);
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(x, peakY, barW, 2.5),
            const Radius.circular(2),
          ),
          Paint()..color = color.withValues(alpha: 0.75),
        );
      }
      return;
    }

    if (style == VisualizerStyle.wave) {
      final path = Path();
      final midY = size.height / 2;
      final step = size.width / (bands.length - 1);
      path.moveTo(0, midY);
      for (var i = 0; i < bands.length; i++) {
        final sign = i.isEven ? 1 : -1;
        final y = midY + sign * bands[i] * (size.height * 0.48);
        path.lineTo(i * step, y);
      }
      final glowPaint = Paint()
        ..shader = LinearGradient(
          colors: [primary.withValues(alpha: 0.35), secondary.withValues(alpha: 0.35)],
        ).createShader(Offset.zero & size)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 7.0
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;
      canvas.drawPath(path, glowPaint);

      final paint = Paint()
        ..shader = LinearGradient(
          colors: [primary, secondary],
        ).createShader(Offset.zero & size)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.2
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;
      canvas.drawPath(path, paint);
      return;
    }

    // Circle around cover
    final center = Offset(size.width / 2, size.height / 2);
    final baseR = math.min(size.width, size.height) * 0.45;
    final count = bands.length;
    for (var i = 0; i < count; i++) {
      final angle = (i / count) * math.pi * 2 - math.pi / 2;
      final len = 6.0 + bands[i] * 32.0;
      final p1 = Offset(
        center.dx + math.cos(angle) * baseR,
        center.dy + math.sin(angle) * baseR,
      );
      final p2 = Offset(
        center.dx + math.cos(angle) * (baseR + len),
        center.dy + math.sin(angle) * (baseR + len),
      );
      final paint = Paint()
        ..color = Color.lerp(primary, secondary, i / count)!
            .withValues(alpha: 0.9)
        ..strokeWidth = 3.5
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(p1, p2, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _VisualizerPainter oldDelegate) => true;
}
