import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/providers.dart';

class SleepTimerState {
  const SleepTimerState({
    this.active = false,
    this.untilEndOfTrack = false,
    this.remaining = Duration.zero,
    this.fadeOutSeconds = 20,
  });

  final bool active;
  final bool untilEndOfTrack;
  final Duration remaining;
  final int fadeOutSeconds;

  SleepTimerState copyWith({
    bool? active,
    bool? untilEndOfTrack,
    Duration? remaining,
    int? fadeOutSeconds,
  }) {
    return SleepTimerState(
      active: active ?? this.active,
      untilEndOfTrack: untilEndOfTrack ?? this.untilEndOfTrack,
      remaining: remaining ?? this.remaining,
      fadeOutSeconds: fadeOutSeconds ?? this.fadeOutSeconds,
    );
  }
}

final sleepTimerProvider =
    NotifierProvider<SleepTimerController, SleepTimerState>(
  SleepTimerController.new,
);

class SleepTimerController extends Notifier<SleepTimerState> {
  static const _prefFadeSec = 'sleep_timer_fade_sec';

  Timer? _tickTimer;
  StreamSubscription<int>? _trackChangeSub;
  StreamSubscription<Duration>? _posSub;
  DateTime? _targetTime;
  int _startTrackIdx = -1;
  bool _finishing = false;

  @override
  SleepTimerState build() {
    ref.onDispose(() {
      _tickTimer?.cancel();
      _trackChangeSub?.cancel();
      _posSub?.cancel();
    });
    Future.microtask(_loadSavedFade);
    return const SleepTimerState();
  }

  Future<void> _loadSavedFade() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getInt(_prefFadeSec);
      if (saved != null) {
        state = state.copyWith(fadeOutSeconds: saved.clamp(0, 60));
      }
    } catch (_) {}
  }

  Future<void> setFadeOutSeconds(int seconds) async {
    final clamped = seconds.clamp(0, 60);
    state = state.copyWith(fadeOutSeconds: clamped);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_prefFadeSec, clamped);
    } catch (_) {}
  }

  void startMinutes(int minutes) {
    final fadeSec = state.fadeOutSeconds;
    cancel();
    final dur = Duration(minutes: minutes.clamp(1, 600));
    _targetTime = DateTime.now().add(dur);
    state = SleepTimerState(
      active: true,
      remaining: dur,
      fadeOutSeconds: fadeSec,
    );
    _tickTimer = Timer.periodic(
      const Duration(milliseconds: 250),
      (_) => _onTick(),
    );
  }

  void extendMinutes(int extraMinutes) {
    if (!state.active || state.untilEndOfTrack || _targetTime == null) return;
    _targetTime = _targetTime!.add(Duration(minutes: extraMinutes));
    final left = _targetTime!.difference(DateTime.now());
    ref.read(audioHandlerProvider).setVolume(1.0);
    state = state.copyWith(remaining: left > Duration.zero ? left : Duration.zero);
  }

  void startUntilEndOfTrack() {
    final fadeSec = state.fadeOutSeconds;
    cancel();
    final handler = ref.read(audioHandlerProvider);
    _startTrackIdx = handler.currentIndex;
    state = SleepTimerState(
      active: true,
      untilEndOfTrack: true,
      fadeOutSeconds: fadeSec,
    );
    _trackChangeSub = handler.currentTrackIndexStream.listen((idx) async {
      if (idx != _startTrackIdx) {
        await _finishAndPause();
      }
    });
    _posSub = handler.positionStream.listen((pos) async {
      if (_finishing || !state.active || !state.untilEndOfTrack) return;
      final total = handler.currentTrack?.duration;
      if (total == null || total.inMilliseconds <= 0) return;
      final leftMs = total.inMilliseconds - pos.inMilliseconds;
      if (leftMs <= 350) {
        await _finishAndPause();
        return;
      }
      final fadeMs = (state.fadeOutSeconds * 1000)
          .clamp(0, (total.inMilliseconds * 0.25).round());
      if (fadeMs > 0 && leftMs <= fadeMs) {
        final t = (leftMs / fadeMs).clamp(0.0, 1.0);
        // Smooth ease-out curve
        await handler.setVolume(t * t);
      }
    });
  }

  Future<void> _onTick() async {
    if (_finishing) return;
    final target = _targetTime;
    if (target == null) return;
    final left = target.difference(DateTime.now());
    if (left <= Duration.zero) {
      await _finishAndPause();
      return;
    }

    final fadeMs = state.fadeOutSeconds * 1000;
    if (fadeMs > 0 && left.inMilliseconds <= fadeMs) {
      final t = (left.inMilliseconds / fadeMs).clamp(0.0, 1.0);
      await ref.read(audioHandlerProvider).setVolume(t * t);
    }

    // Update UI state only when remaining seconds change (avoids 4Hz rebuilds)
    if (left.inSeconds != state.remaining.inSeconds) {
      state = state.copyWith(active: true, remaining: left);
    }
  }

  Future<void> _finishAndPause() async {
    if (_finishing) return;
    _finishing = true;
    try {
      final handler = ref.read(audioHandlerProvider);
      cancel();
      await handler.pause();
      await handler.setVolume(1.0);
    } finally {
      _finishing = false;
    }
  }

  void cancel() {
    _tickTimer?.cancel();
    _tickTimer = null;
    _trackChangeSub?.cancel();
    _trackChangeSub = null;
    _posSub?.cancel();
    _posSub = null;
    _targetTime = null;
    final fadeSec = state.fadeOutSeconds;
    if (state.active) {
      ref.read(audioHandlerProvider).setVolume(1.0);
    }
    state = SleepTimerState(fadeOutSeconds: fadeSec);
  }
}

Future<void> showSleepTimerSheet(BuildContext context, WidgetRef ref) {
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    builder: (ctx) => const _SleepTimerSheet(),
  );
}

class _SleepTimerSheet extends ConsumerWidget {
  const _SleepTimerSheet();

  static const _presets = [5, 10, 15, 30, 45, 60, 90];
  static const _fadeOptions = [0, 10, 20, 30];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final timer = ref.watch(sleepTimerProvider);
    final ctrl = ref.read(sleepTimerProvider.notifier);
    final scheme = Theme.of(context).colorScheme;

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Text(
                  'Таймер сна',
                  style: Theme.of(context)
                      .textTheme
                      .titleLarge
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                const Spacer(),
                if (timer.active)
                  TextButton.icon(
                    onPressed: () {
                      ctrl.cancel();
                      Navigator.pop(context);
                    },
                    icon: const Icon(Icons.timer_off_rounded, size: 18),
                    label: const Text('Выключить'),
                  ),
              ],
            ),
            if (timer.active) ...[
              const SizedBox(height: 8),
              Card(
                color: scheme.primaryContainer.withValues(alpha: 0.35),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    children: [
                      Icon(Icons.bedtime_rounded, color: scheme.primary),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          timer.untilEndOfTrack
                              ? 'Остановится в конце текущего трека'
                              : 'Осталось: ${_fmt(timer.remaining)}',
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                      if (!timer.untilEndOfTrack)
                        FilledButton.tonal(
                          onPressed: () => ctrl.extendMinutes(5),
                          style: FilledButton.styleFrom(
                            visualDensity: VisualDensity.compact,
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                          ),
                          child: const Text('+5 мин'),
                        ),
                    ],
                  ),
                ),
              ),
            ],
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final mins in _presets)
                  ActionChip(
                    label: Text('$mins мин'),
                    onPressed: () {
                      ctrl.startMinutes(mins);
                      Navigator.pop(context);
                    },
                  ),
                ActionChip(
                  avatar: const Icon(Icons.edit_rounded, size: 16),
                  label: const Text('Своё время'),
                  onPressed: () async {
                    final custom = await _askCustomMinutes(context);
                    if (custom != null && custom > 0) {
                      ctrl.startMinutes(custom);
                      if (context.mounted) Navigator.pop(context);
                    }
                  },
                ),
              ],
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: () {
                ctrl.startUntilEndOfTrack();
                Navigator.pop(context);
              },
              icon: const Icon(Icons.skip_next_rounded),
              label: const Text('До конца текущего трека'),
            ),
            const SizedBox(height: 16),
            Text(
              'Плавное затухание звука перед паузой',
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    color: scheme.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                  ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: _fadeOptions.map((sec) {
                return ChoiceChip(
                  label: Text(sec == 0 ? 'Выкл' : '$sec сек'),
                  selected: timer.fadeOutSeconds == sec,
                  onSelected: (_) => ctrl.setFadeOutSeconds(sec),
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }

  Future<int?> _askCustomMinutes(BuildContext context) {
    final textCtrl = TextEditingController(text: '20');
    return showDialog<int>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Таймер (минуты)'),
        content: TextField(
          controller: textCtrl,
          keyboardType: TextInputType.number,
          autofocus: true,
          decoration: const InputDecoration(
            suffixText: 'мин',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Отмена'),
          ),
          FilledButton(
            onPressed: () =>
                Navigator.pop(ctx, int.tryParse(textCtrl.text.trim())),
            child: const Text('Запустить'),
          ),
        ],
      ),
    );
  }

  String _fmt(Duration d) {
    final m = d.inMinutes;
    final s = d.inSeconds % 60;
    return '$m:${s.toString().padLeft(2, '0')}';
  }
}
