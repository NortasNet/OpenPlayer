import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import '../../audio/fx_channel.dart';
import '../../core/providers.dart';
import '../../widgets/blurred_background.dart';

class EqualizerScreen extends ConsumerWidget {
  const EqualizerScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final fx = ref.watch(eqControllerProvider);
    final ctrl = ref.read(eqControllerProvider.notifier);
    final handler = ref.read(audioHandlerProvider);
    final speed = ref.watch(playbackSpeedProvider).value ?? 1.0;
    final pitch = ref.watch(playbackPitchProvider).value ?? 1.0;
    final scheme = Theme.of(context).colorScheme;
    final info = fx.info;

    final minLvl = info.minLevel.toDouble();
    final maxLvl = info.maxLevel.toDouble();

    return AmbientBackdrop(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          title: const Text('Эквалайзер и звук'),
        actions: [
          IconButton(
            icon: const Icon(Icons.bookmark_add_rounded),
            tooltip: 'Сохранить кривую',
            onPressed: () => _saveCurveDialog(context, ctrl),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          SwitchListTile(
            title: const Text(
              'Эффекты звука',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
            subtitle: const Text('Эквалайзер, Bass Boost, громкость'),
            value: fx.enabled,
            onChanged: ctrl.setEnabled,
          ),

          if (!info.eqAvailable)
            Card(
              color: scheme.surfaceContainerHigh,
              child: const Padding(
                padding: EdgeInsets.all(14),
                child: Text(
                  'Запустите любой трек, чтобы подключить системный эквалайзер к аудиосессии.',
                ),
              ),
            ),

          const SizedBox(height: 10),

          // System & custom presets
          if (info.systemPresets.isNotEmpty || fx.customPresets.isNotEmpty) ...[
            Text(
              'Пресеты',
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    color: scheme.primary,
                    fontWeight: FontWeight.w700,
                  ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: 44,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  for (var i = 0; i < info.systemPresets.length; i++)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(info.systemPresets[i]),
                        selected: fx.activePresetName == info.systemPresets[i],
                        onSelected: fx.enabled
                            ? (_) => ctrl.applySystemPreset(
                                i, info.systemPresets[i])
                            : null,
                      ),
                    ),
                  for (final custom in fx.customPresets)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: InputChip(
                        label: Text(custom.name),
                        selected: fx.activePresetName == custom.name,
                        onSelected: fx.enabled
                            ? (_) => ctrl.applyCustomPreset(custom)
                            : null,
                        onDeleted: () => ctrl.deleteCustomPreset(custom.id),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 16),
          ],

          // Vertical EQ band sliders
          Card(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 18),
              child: SizedBox(
                height: 220,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: List.generate(fx.bandLevels.length, (i) {
                    final freq = i < info.centerFreqsHz.length
                        ? info.centerFreqsHz[i]
                        : 1000;
                    final freqLabel = freq >= 1000
                        ? '${(freq / 1000).toStringAsFixed(freq % 1000 == 0 ? 0 : 1)}k'
                        : '${freq}Hz';
                    final level =
                        fx.bandLevels[i].toDouble().clamp(minLvl, maxLvl);
                    final db = (level / 100.0).toStringAsFixed(1);

                    return Expanded(
                      child: Column(
                        children: [
                          Text(
                            '$db dB',
                            style: Theme.of(context).textTheme.labelSmall,
                          ),
                          Expanded(
                            child: RotatedBox(
                              quarterTurns: 3,
                              child: Slider(
                                value: level,
                                min: minLvl,
                                max: maxLvl,
                                onChanged: fx.enabled
                                    ? (v) => ctrl.setBandLevel(i, v.round())
                                    : null,
                              ),
                            ),
                          ),
                          Text(
                            freqLabel,
                            style: Theme.of(context)
                                .textTheme
                                .labelSmall
                                ?.copyWith(fontWeight: FontWeight.w600),
                          ),
                        ],
                      ),
                    );
                  }),
                ),
              ),
            ),
          ),

          const SizedBox(height: 18),
          Text(
            'Усиление',
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  color: scheme.primary,
                  fontWeight: FontWeight.w700,
                ),
          ),
          const SizedBox(height: 6),
          _EffectSlider(
            label: 'Bass Boost',
            valueLabel: '${(fx.bassBoost / 10).round()}%',
            value: fx.bassBoost.toDouble(),
            max: 1000,
            enabled: fx.enabled && (info.bassAvailable || !info.eqAvailable),
            unavailableHint:
                info.eqAvailable && !info.bassAvailable ? 'Не поддерживается' : null,
            onChanged: (v) => ctrl.setBassBoost(v.round()),
          ),
          _EffectSlider(
            label: 'Усиление громкости',
            valueLabel: '+${(fx.loudness / 100).toStringAsFixed(1)} dB',
            value: fx.loudness.toDouble(),
            max: 1500,
            enabled: fx.enabled && (info.loudnessAvailable || !info.eqAvailable),
            unavailableHint: info.eqAvailable && !info.loudnessAvailable
                ? 'Не поддерживается'
                : null,
            onChanged: (v) => ctrl.setLoudness(v.round()),
          ),
          _EffectSlider(
            label: 'Объёмный звук (Virtualizer)',
            valueLabel: '${(fx.virtualizer / 10).round()}%',
            value: fx.virtualizer.toDouble(),
            max: 1000,
            enabled:
                fx.enabled && (info.virtualizerAvailable || !info.eqAvailable),
            unavailableHint: info.eqAvailable && !info.virtualizerAvailable
                ? 'Не поддерживается'
                : null,
            onChanged: (v) => ctrl.setVirtualizer(v.round()),
          ),

          const SizedBox(height: 18),
          Text(
            'Плавный переход (Crossfade)',
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  color: scheme.primary,
                  fontWeight: FontWeight.w700,
                ),
          ),
          const SizedBox(height: 6),
          _EffectSlider(
            label: 'Длительность перехода',
            valueLabel: fx.crossfadeSeconds == 0
                ? 'Выкл (Gapless)'
                : '${fx.crossfadeSeconds} сек',
            value: fx.crossfadeSeconds.toDouble(),
            max: 12,
            divisions: 12,
            enabled: true,
            onChanged: (v) => ctrl.setCrossfadeSeconds(v.round()),
          ),

          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Скорость и тон (Slowed / Sped Up)',
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        color: scheme.primary,
                        fontWeight: FontWeight.w700,
                      ),
                ),
              ),
              if ((speed - 1.0).abs() > 0.01 || (pitch - 1.0).abs() > 0.01)
                TextButton(
                  onPressed: () => handler.setSpeedAndPitch(1.0, 1.0),
                  child: const Text('Сбросить'),
                ),
            ],
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              for (final preset in const [
                ('Обычный', 1.0, 1.0),
                ('Slowed', 0.85, 0.85),
                ('Ultra Slowed', 0.75, 0.75),
                ('Sped Up', 1.20, 1.15),
              ])
                ChoiceChip(
                  label: Text(preset.$1),
                  selected: (speed - preset.$2).abs() < 0.02 &&
                      (pitch - preset.$3).abs() < 0.02,
                  onSelected: (_) =>
                      handler.setSpeedAndPitch(preset.$2, preset.$3),
                ),
            ],
          ),
          const SizedBox(height: 8),
          _RangeSliderRow(
            label: 'Скорость',
            valueLabel: '${speed.toStringAsFixed(2)}x',
            value: speed,
            min: 0.5,
            max: 2.0,
            divisions: 30,
            onChanged: handler.setSpeed,
          ),
          _RangeSliderRow(
            label: 'Тон (Pitch)',
            valueLabel: '${pitch.toStringAsFixed(2)}x',
            value: pitch,
            min: 0.5,
            max: 1.5,
            divisions: 20,
            onChanged: handler.setPitch,
          ),
        ],
      ),
    ),
    );
  }

  Future<void> _saveCurveDialog(
    BuildContext context,
    EqController ctrl,
  ) async {
    final nameCtrl = TextEditingController();
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Сохранить кривую EQ'),
        content: TextField(
          controller: nameCtrl,
          autofocus: true,
          decoration: const InputDecoration(
            labelText: 'Название пресета',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Отмена'),
          ),
          FilledButton(
            onPressed: () async {
              await ctrl.saveCustomPreset(nameCtrl.text);
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('Сохранить'),
          ),
        ],
      ),
    );
  }
}

class _EffectSlider extends StatelessWidget {
  const _EffectSlider({
    required this.label,
    required this.valueLabel,
    required this.value,
    required this.max,
    required this.enabled,
    required this.onChanged,
    this.divisions,
    this.unavailableHint,
  });

  final String label;
  final String valueLabel;
  final double value;
  final double max;
  final bool enabled;
  final int? divisions;
  final String? unavailableHint;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(child: Text(label)),
            Text(
              unavailableHint ?? valueLabel,
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: Theme.of(context).colorScheme.primary,
                    fontWeight: FontWeight.w600,
                  ),
            ),
          ],
        ),
        Slider(
          value: value.clamp(0, max),
          min: 0,
          max: max,
          divisions: divisions,
          onChanged: enabled ? onChanged : null,
        ),
      ],
    );
  }
}

class _RangeSliderRow extends StatelessWidget {
  const _RangeSliderRow({
    required this.label,
    required this.valueLabel,
    required this.value,
    required this.min,
    required this.max,
    required this.divisions,
    required this.onChanged,
  });

  final String label;
  final String valueLabel;
  final double value;
  final double min;
  final double max;
  final int divisions;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(child: Text(label)),
            Text(
              valueLabel,
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: Theme.of(context).colorScheme.primary,
                    fontWeight: FontWeight.w600,
                  ),
            ),
          ],
        ),
        Slider(
          value: value.clamp(min, max),
          min: min,
          max: max,
          divisions: divisions,
          onChanged: onChanged,
        ),
      ],
    );
  }
}
