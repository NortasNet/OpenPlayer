import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import '../core/providers.dart';

class SleepTimerState {
  const SleepTimerState({
    this.active = false,
    this.untilEndOfTrack = false,
    this.remaining = Duration.zero,
  });

  final bool active;
  final bool untilEndOfTrack;
  final Duration remaining;
}

final sleepTimerProvider =
    NotifierProvider<SleepTimerController, SleepTimerState>(
  SleepTimerController.new,
);

class SleepTimerController extends Notifier<SleepTimerState> {
  Timer? _tickTimer;
  StreamSubscription<int>? _trackChangeSub;
  DateTime? _targetTime;
  int _startTrackIdx = -1;

  @override
  SleepTimerState build() {
    ref.onDispose(() {
      _tickTimer?.cancel();
      _trackChangeSub?.cancel();
    });
    return const SleepTimerState();
  }

  void startMinutes(int minutes) {
    cancel();
    final dur = Duration(minutes: minutes.clamp(1, 600));
    _targetTime = DateTime.now().add(dur);
    state = SleepTimerState(active: true, remaining: dur);
    _tickTimer = Timer.periodic(const Duration(seconds: 1), (_) => _onTick());
  }

  void startUntilEndOfTrack() {
    cancel();
    final handler = ref.read(audioHandlerProvider);
    _startTrackIdx = handler.currentIndex;
    state = const SleepTimerState(active: true, untilEndOfTrack: true);
    _trackChangeSub = handler.currentTrackIndexStream.listen((idx) async {
      if (idx != _startTrackIdx) {
        await _finishAndPause();
      }
    });
  }

  Future<void> _onTick() async {
    final target = _targetTime;
    if (target == null) return;
    final left = target.difference(DateTime.now());
    if (left <= Duration.zero) {
      await _finishAndPause();
      return;
    }

    // Smooth fade out over the last 10 seconds
    if (left.inMilliseconds <= 10000) {
      final vol = (left.inMilliseconds / 10000.0).clamp(0.0, 1.0);
      await ref.read(audioHandlerProvider).setVolume(vol);
    }

    state = SleepTimerState(active: true, remaining: left);
  }

  Future<void> _finishAndPause() async {
    final handler = ref.read(audioHandlerProvider);
    cancel();
    await handler.pause();
    await handler.setVolume(1.0);
  }

  void cancel() {
    _tickTimer?.cancel();
    _tickTimer = null;
    _trackChangeSub?.cancel();
    _trackChangeSub = null;
    _targetTime = null;
    if (state.active) {
      ref.read(audioHandlerProvider).setVolume(1.0);
    }
    state = const SleepTimerState();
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

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final timer = ref.watch(sleepTimerProvider);
    final ctrl = ref.read(sleepTimerProvider.notifier);

    return SafeArea(
      child: Padding(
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
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    children: [
                      const Icon(Icons.bedtime_rounded),
                      const SizedBox(width: 12),
                      Text(
                        timer.untilEndOfTrack
                            ? 'Остановится в конце текущего трека'
                            : 'Осталось: ${_fmt(timer.remaining)}',
                        style: const TextStyle(fontWeight: FontWeight.w600),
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
