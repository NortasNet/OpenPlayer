import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flex_color_picker/flex_color_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import '../../core/providers.dart';
import '../../data/models/track.dart';
import '../../theme/theme_config.dart';
import '../../theme/theme_controller.dart';
import '../../theme/theme_presets.dart';
import '../../widgets/blurred_background.dart';
import '../../widgets/cover_art.dart';
import '../../widgets/wavy_slider.dart';
import '../edit/edit_track_sheet.dart';
import '../player/styles/player_styles.dart';
import 'backup_sheet.dart';
import 'library_filter_sheet.dart';

class AppearanceEditorScreen extends ConsumerWidget {
  const AppearanceEditorScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeState = ref.watch(themeControllerProvider);
    final cfg = themeState.config;
    final ctrl = ref.read(themeControllerProvider.notifier);
    final currentTrack = ref.watch(currentTrackProvider).value;

    void update(ThemeConfig next) => ctrl.updateConfig(next);

    return AmbientBackdrop(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          title: const Text('Внешний вид'),
        actions: [
          IconButton(
            icon: const Icon(Icons.file_open_rounded),
            tooltip: 'Импорт темы (.optheme)',
            onPressed: () async {
              final ok = await ctrl.importThemeFile();
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      ok ? 'Тема импортирована и сохранена' : 'Импорт отменён',
                    ),
                  ),
                );
              }
            },
          ),
          IconButton(
            icon: const Icon(Icons.share_rounded),
            tooltip: 'Экспорт темы (.optheme)',
            onPressed: () => _exportDialog(context, ctrl),
          ),
          IconButton(
            icon: const Icon(Icons.bookmark_add_rounded),
            tooltip: 'Сохранить пресет',
            onPressed: () => _savePresetDialog(context, ctrl),
          ),
        ],
      ),
      body: Column(
        children: [
          // Pinned Live Preview
          _LivePreviewBanner(config: cfg, track: currentTrack),

          // Scrollable customization controls
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
              children: [
                _SectionTitle('Готовые и сохранённые темы'),
                SizedBox(
                  height: 54,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    children: [
                      for (final preset in builtInThemePresets)
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            label: Text(preset.name),
                            avatar: CircleAvatar(
                              backgroundColor: preset.config.seed,
                              radius: 8,
                            ),
                            selected: themeState.activePresetId == preset.id,
                            onSelected: (_) =>
                                ctrl.applyPreset(preset.id, preset.config),
                          ),
                        ),
                      for (final userPreset in themeState.userPresets)
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: InputChip(
                            label: Text(userPreset.name),
                            selected: themeState.activePresetId == userPreset.id,
                            onSelected: (_) => ctrl.applyPreset(
                              userPreset.id,
                              ThemeConfig.tryParseJson(userPreset.json),
                            ),
                            onDeleted: () =>
                                ctrl.deleteUserPreset(userPreset.id),
                          ),
                        ),
                    ],
                  ),
                ),

                const SizedBox(height: 16),
                _SectionTitle('Режим и цвета'),
                SegmentedButton<ThemeModeX>(
                  segments: const [
                    ButtonSegment(value: ThemeModeX.light, label: Text('Светлая')),
                    ButtonSegment(value: ThemeModeX.dark, label: Text('Тёмная')),
                    ButtonSegment(value: ThemeModeX.amoled, label: Text('AMOLED')),
                    ButtonSegment(value: ThemeModeX.system, label: Text('Авто')),
                  ],
                  selected: {cfg.mode},
                  onSelectionChanged: (s) => update(cfg.copyWith(mode: s.first)),
                ),
                const SizedBox(height: 10),
                SegmentedButton<ColorSource>(
                  segments: const [
                    ButtonSegment(
                      value: ColorSource.wallpaper,
                      label: Text('Обои'),
                      icon: Icon(Icons.wallpaper_rounded, size: 16),
                    ),
                    ButtonSegment(
                      value: ColorSource.cover,
                      label: Text('Обложка'),
                      icon: Icon(Icons.album_rounded, size: 16),
                    ),
                    ButtonSegment(
                      value: ColorSource.custom,
                      label: Text('Свои'),
                      icon: Icon(Icons.colorize_rounded, size: 16),
                    ),
                  ],
                  selected: {cfg.colorSource},
                  onSelectionChanged: (s) =>
                      update(cfg.copyWith(colorSource: s.first)),
                ),

                if (cfg.colorSource == ColorSource.custom) ...[
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: _ColorTile(
                          label: 'Основной цвет',
                          color: cfg.seed,
                          onTap: () async {
                            final picked = await _pickColor(context, cfg.seed);
                            if (picked != null) {
                              update(cfg.copyWith(seed: picked));
                            }
                          },
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _ColorTile(
                          label: 'Акцент',
                          color: cfg.accent,
                          onTap: () async {
                            final picked = await _pickColor(context, cfg.accent);
                            if (picked != null) {
                              update(cfg.copyWith(accent: picked));
                            }
                          },
                        ),
                      ),
                    ],
                  ),
                ],

                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  children: SchemeVariant.values.map((v) {
                    final label = switch (v) {
                      SchemeVariant.tonalSpot => 'Tonal',
                      SchemeVariant.vibrant => 'Vibrant',
                      SchemeVariant.expressive => 'Expressive',
                      SchemeVariant.fidelity => 'Fidelity',
                      SchemeVariant.monochrome => 'Mono',
                    };
                    return ChoiceChip(
                      label: Text(label),
                      selected: cfg.variant == v,
                      onSelected: (_) => update(cfg.copyWith(variant: v)),
                    );
                  }).toList(),
                ),

                const SizedBox(height: 18),
                _SectionTitle('Шрифт и геометрия'),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: ThemeConfig.availableFonts.map((font) {
                    return ChoiceChip(
                      label: Text(font, style: TextStyle(fontFamily: font)),
                      selected: cfg.fontFamily == font,
                      onSelected: (_) => update(cfg.copyWith(fontFamily: font)),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 8),
                _SliderRow(
                  label: 'Размер шрифта',
                  valueLabel: '${(cfg.fontScale * 100).round()}%',
                  value: cfg.fontScale,
                  min: 0.85,
                  max: 1.3,
                  onChanged: (v) => update(cfg.copyWith(fontScale: v)),
                ),
                _SliderRow(
                  label: 'Скругление углов',
                  valueLabel: '${cfg.cornerRadius.round()} dp',
                  value: cfg.cornerRadius,
                  min: 0,
                  max: 30,
                  onChanged: (v) => update(cfg.copyWith(cornerRadius: v)),
                ),

                const SizedBox(height: 18),
                _SectionTitle('Стиль экрана плеера и фон'),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: PlayerStyle.values.map((st) {
                    final label = switch (st) {
                      PlayerStyle.classic => 'Classic',
                      PlayerStyle.bigCover => 'Big Cover',
                      PlayerStyle.vinyl => 'Vinyl',
                      PlayerStyle.minimal => 'Minimal',
                      PlayerStyle.cards => 'Cards',
                    };
                    return ChoiceChip(
                      label: Text(label),
                      selected: cfg.playerStyle == st,
                      onSelected: (_) => update(cfg.copyWith(playerStyle: st)),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: CoverShape.values.map((sh) {
                    final label = switch (sh) {
                      CoverShape.square => 'Квадрат',
                      CoverShape.rounded => 'Скруглённая',
                      CoverShape.circle => 'Круг',
                      CoverShape.squircle => 'Squircle',
                    };
                    return ChoiceChip(
                      label: Text(label),
                      selected: cfg.coverShape == sh,
                      onSelected: (_) => update(cfg.copyWith(coverShape: sh)),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: ProgressStyle.values.map((pr) {
                    final label = switch (pr) {
                      ProgressStyle.line => 'Линия',
                      ProgressStyle.wavy => 'Волна',
                      ProgressStyle.thin => 'Тонкая',
                      ProgressStyle.segmented => 'Сегменты',
                    };
                    return ChoiceChip(
                      label: Text(label),
                      selected: cfg.progress == pr,
                      onSelected: (_) => update(cfg.copyWith(progress: pr)),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: BackgroundStyle.values.map((bg) {
                    final label = switch (bg) {
                      BackgroundStyle.blurredCover => 'Размытая обложка',
                      BackgroundStyle.gradient => 'Градиент',
                      BackgroundStyle.customImage => 'Фото / Видео обои',
                      BackgroundStyle.solid => 'Сплошной',
                    };
                    return ChoiceChip(
                      label: Text(label),
                      selected: cfg.bg == bg,
                      onSelected: (_) => update(cfg.copyWith(bg: bg)),
                    );
                  }).toList(),
                ),

                if (cfg.bg == BackgroundStyle.customImage) ...[
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      OutlinedButton.icon(
                        onPressed: () async {
                          final picked = await ImagePicker().pickImage(
                            source: ImageSource.gallery,
                            maxWidth: 1600,
                            imageQuality: 88,
                          );
                          if (picked == null) return;
                          final dir = await getApplicationSupportDirectory();
                          final dest = File(
                            p.join(
                              dir.path,
                              'custom_bg_${DateTime.now().millisecondsSinceEpoch}${p.extension(picked.path)}',
                            ),
                          );
                          await File(picked.path).copy(dest.path);
                          update(
                            cfg.copyWith(
                              customBgImagePath: dest.path,
                              blur: cfg.blur >= 14 ? 0.0 : cfg.blur,
                            ),
                          );
                        },
                        icon: const Icon(Icons.image_rounded),
                        label: const Text('Выбрать фото'),
                      ),
                      OutlinedButton.icon(
                        onPressed: () async {
                          final files =
                              await FilePicker.pickFiles(type: FileType.video);
                          if (files.isEmpty || files.first.path == null) return;
                          final src = files.first.path!;
                          final dir = await getApplicationSupportDirectory();
                          final ext = p.extension(src).isEmpty
                              ? '.mp4'
                              : p.extension(src);
                          final dest = File(
                            p.join(
                              dir.path,
                              'custom_bg_video_${DateTime.now().millisecondsSinceEpoch}$ext',
                            ),
                          );
                          await File(src).copy(dest.path);
                          update(
                            cfg.copyWith(
                              customBgImagePath: dest.path,
                              blur: cfg.blur >= 14 ? 0.0 : cfg.blur,
                            ),
                          );
                        },
                        icon: const Icon(Icons.videocam_rounded),
                        label: const Text('Выбрать видео'),
                      ),
                      if (cfg.customBgImagePath != null)
                        TextButton(
                          onPressed: () =>
                              update(cfg.copyWith(clearCustomBgImage: true)),
                          child: const Text('Сбросить'),
                        ),
                    ],
                  ),
                  if (cfg.customBgImagePath != null) ...[
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: WallpaperFit.values.map((fit) {
                        return ChoiceChip(
                          label: Text(wallpaperFitLabel(fit)),
                          selected: cfg.bgFit == fit,
                          onSelected: (_) => update(cfg.copyWith(bgFit: fit)),
                        );
                      }).toList(),
                    ),
                  ],
                ],

                if (cfg.bg == BackgroundStyle.blurredCover ||
                    cfg.bg == BackgroundStyle.customImage)
                  _SliderRow(
                    label: 'Размытие фона',
                    valueLabel: '${cfg.blur.round()}',
                    value: cfg.blur,
                    min: 0,
                    max: 40,
                    onChanged: (v) => update(cfg.copyWith(blur: v)),
                  ),
                if (cfg.bg != BackgroundStyle.solid)
                  _SliderRow(
                    label: 'Затемнение фона',
                    valueLabel: '${(cfg.bgDim * 100).round()}%',
                    value: cfg.bgDim,
                    min: 0,
                    max: 0.85,
                    onChanged: (v) => update(cfg.copyWith(bgDim: v)),
                  ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Скрывать обложку при наличии фона'),
                  subtitle: const Text(
                    'Убирает центральную обложку, когда стоят свои фото/видео обои (общие или для трека)',
                  ),
                  value: cfg.hideCoverWhenWallpaper,
                  onChanged: (v) =>
                      update(cfg.copyWith(hideCoverWhenWallpaper: v)),
                ),
                const SizedBox(height: 10),
                Text(
                  'Если у трека нет обложки',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: NoCoverStyle.values.map((st) {
                    final label = switch (st) {
                      NoCoverStyle.wallpaperOrGradient => 'Обои / Градиент',
                      NoCoverStyle.gradient => 'Градиент',
                      NoCoverStyle.solid => 'Монотонный',
                      NoCoverStyle.icon => 'Нота',
                    };
                    return ChoiceChip(
                      label: Text(label),
                      selected: cfg.noCoverStyle == st,
                      onSelected: (_) =>
                          update(cfg.copyWith(noCoverStyle: st)),
                    );
                  }).toList(),
                ),

                const SizedBox(height: 18),
                _SectionTitle('Виджет на рабочий стол'),
                _WidgetPreviewCard(cfg: cfg, track: currentTrack),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: WidgetStyle.values.map((st) {
                    final label = switch (st) {
                      WidgetStyle.artworkCard => 'Обои трека',
                      WidgetStyle.glassCompact => 'Стекло',
                      WidgetStyle.minimalDark => 'Минимализм',
                      WidgetStyle.iosCard => 'iOS Карточка',
                      WidgetStyle.splitCover => 'Split (WidgetPod)',
                    };
                    return ChoiceChip(
                      label: Text(label),
                      selected: cfg.widgetStyle == st,
                      onSelected: (_) => update(cfg.copyWith(widgetStyle: st)),
                    );
                  }).toList(),
                ),
                if (cfg.widgetStyle == WidgetStyle.iosCard ||
                    cfg.widgetStyle == WidgetStyle.splitCover) ...[
                  const SizedBox(height: 6),
                  Text(
                    'Макет лучше всего раскрывается на большом виджете «OpenPlayer (Большой)» (4×2). Цвет фона автоматически подстраивается под обложку.',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                  ),
                ],
                const SizedBox(height: 6),
                _SliderRow(
                  label: 'Непрозрачность виджета',
                  valueLabel: '${(cfg.widgetOpacity * 100).round()}%',
                  value: cfg.widgetOpacity,
                  min: 0.25,
                  max: 1.0,
                  onChanged: (v) => update(cfg.copyWith(widgetOpacity: v)),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Кнопка «Нравится» на виджете'),
                  subtitle: const Text(
                    'Позволяет ставить лайк треку прямо с рабочего стола',
                  ),
                  value: cfg.widgetShowFavorite,
                  onChanged: (v) =>
                      update(cfg.copyWith(widgetShowFavorite: v)),
                ),

                const SizedBox(height: 18),
                _SectionTitle('Жесты управления'),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Свайп по обложке и названию'),
                  subtitle: const Text(
                    'Свайп влево/вправо по обложке или названию переключает трек',
                  ),
                  value: cfg.swipeCoverToSkip,
                  onChanged: (v) => update(cfg.copyWith(swipeCoverToSkip: v)),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Встряхнуть для следующего трека'),
                  subtitle: const Text(
                    'Работает во время воспроизведения (Shake-to-Skip)',
                  ),
                  value: cfg.shakeToSkip,
                  onChanged: (v) => update(cfg.copyWith(shakeToSkip: v)),
                ),
                if (cfg.shakeToSkip)
                  _SliderRow(
                    label: 'Чувствительность встряхивания',
                    valueLabel: cfg.shakeSensitivity < 1.5
                        ? 'Низкая'
                        : cfg.shakeSensitivity > 2.5
                            ? 'Высокая'
                            : 'Средняя',
                    value: cfg.shakeSensitivity,
                    min: 1.0,
                    max: 3.0,
                    onChanged: (v) =>
                        update(cfg.copyWith(shakeSensitivity: v)),
                  ),

                const SizedBox(height: 18),
                _SectionTitle('Медиатека и данные'),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    OutlinedButton.icon(
                      onPressed: () => showLibraryFilterSheet(context),
                      icon: const Icon(Icons.filter_alt_rounded, size: 18),
                      label: const Text('Фильтр аудио и папок'),
                    ),
                    OutlinedButton.icon(
                      onPressed: () => showBackupRestoreSheet(context),
                      icon: const Icon(Icons.backup_rounded, size: 18),
                      label: const Text('Резервная копия'),
                    ),
                  ],
                ),

                const SizedBox(height: 18),
                _SectionTitle('Интерфейс и анимации'),
                _SliderRow(
                  label: 'Скорость анимаций',
                  valueLabel: cfg.animationSpeed <= 0.01
                      ? 'Выкл'
                      : '${cfg.animationSpeed.toStringAsFixed(1)}x',
                  value: cfg.animationSpeed,
                  min: 0,
                  max: 2.0,
                  onChanged: (v) => update(cfg.copyWith(animationSpeed: v)),
                ),
                const SizedBox(height: 8),
                SegmentedButton<ListDensity>(
                  segments: const [
                    ButtonSegment(value: ListDensity.compact, label: Text('Компактно')),
                    ButtonSegment(value: ListDensity.comfortable, label: Text('Обычно')),
                    ButtonSegment(value: ListDensity.spacious, label: Text('Просторно')),
                  ],
                  selected: {cfg.density},
                  onSelectionChanged: (s) =>
                      update(cfg.copyWith(density: s.first)),
                ),
                const SizedBox(height: 10),
                SegmentedButton<NavStyle>(
                  segments: const [
                    ButtonSegment(value: NavStyle.tabs, label: Text('Вкладки сверху')),
                    ButtonSegment(value: NavStyle.bottomBar, label: Text('Панель снизу')),
                  ],
                  selected: {cfg.nav},
                  onSelectionChanged: (s) => update(cfg.copyWith(nav: s.first)),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Стеклянные панели'),
                  subtitle: const Text('Полупрозрачные карточки и мини-плеер'),
                  value: cfg.glassPanels,
                  onChanged: (v) => update(cfg.copyWith(glassPanels: v)),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Визуализатор под музыку'),
                  subtitle: const Text('Отображать спектр на экране плеера'),
                  value: cfg.showVisualizer,
                  onChanged: (v) => update(cfg.copyWith(showVisualizer: v)),
                ),
                if (cfg.showVisualizer)
                  Wrap(
                    spacing: 8,
                    children: VisualizerStyle.values.map((vs) {
                      final label = switch (vs) {
                        VisualizerStyle.bars => 'Столбики',
                        VisualizerStyle.wave => 'Волна',
                        VisualizerStyle.circle => 'Круг',
                      };
                      return ChoiceChip(
                        label: Text(label),
                        selected: cfg.visualizerStyle == vs,
                        onSelected: (_) =>
                            update(cfg.copyWith(visualizerStyle: vs)),
                      );
                    }).toList(),
                  ),
                const SizedBox(height: 18),
                _SectionTitle('Текст на экране плеера'),
                TextFormField(
                  key: ValueKey('note_${themeState.activePresetId ?? "custom"}'),
                  initialValue: cfg.playerNote,
                  minLines: 2,
                  maxLines: 4,
                  decoration: const InputDecoration(
                    labelText: 'Надпись или цитата',
                    hintText:
                        'Показывается кнопкой «Цитата» на экране плеера',
                    border: OutlineInputBorder(),
                  ),
                  onChanged: (v) => update(cfg.copyWith(playerNote: v)),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
    );
  }

  Future<Color?> _pickColor(BuildContext context, Color current) async {
    Color temp = current;
    final ok = await ColorPicker(
      color: current,
      onColorChanged: (c) => temp = c,
      pickersEnabled: const {
        ColorPickerType.both: false,
        ColorPickerType.primary: true,
        ColorPickerType.accent: true,
        ColorPickerType.wheel: true,
      },
      heading: Text(
        'Выберите цвет',
        style: Theme.of(context).textTheme.titleMedium,
      ),
      showColorCode: true,
    ).showPickerDialog(context);
    return ok ? temp : null;
  }

  Future<void> _savePresetDialog(
    BuildContext context,
    ThemeController ctrl,
  ) async {
    final nameCtrl = TextEditingController();
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Сохранить тему'),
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
              await ctrl.saveUserPreset(nameCtrl.text);
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('Сохранить'),
          ),
        ],
      ),
    );
  }

  Future<void> _exportDialog(
    BuildContext context,
    ThemeController ctrl,
  ) async {
    final nameCtrl = TextEditingController(text: 'My OpenPlayer Theme');
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Экспорт темы (.optheme)'),
        content: TextField(
          controller: nameCtrl,
          autofocus: true,
          decoration: const InputDecoration(
            labelText: 'Имя файла',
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
              Navigator.pop(ctx);
              await ctrl.exportCurrentTheme(nameCtrl.text);
            },
            child: const Text('Поделиться'),
          ),
        ],
      ),
    );
  }
}

class _LivePreviewBanner extends StatelessWidget {
  const _LivePreviewBanner({
    required this.config,
    required this.track,
  });

  final ThemeConfig config;
  final Track? track;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final previewTrack = track ??
        const Track(
          key: 'preview',
          mediaStoreId: 0,
          uri: '',
          path: '',
          folder: '',
          rawTitle: 'Midnight Tokyo',
          rawArtist: 'OpenPlayer Synth',
          rawAlbum: 'Neon Anthology',
          albumId: 0,
          durationMs: 215000,
          size: 0,
          mime: 'audio/mpeg',
          dateAdded: 0,
        );

    return Container(
      height: 168,
      margin: const EdgeInsets.fromLTRB(16, 4, 16, 6),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(config.cornerRadius),
        border: Border.all(
          color: scheme.outlineVariant.withValues(alpha: 0.4),
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: BlurredBackground(
        config: config,
        track: previewTrack,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              if (!(config.hideCoverWhenWallpaper &&
                  hasActiveCustomWallpaper(config, previewTrack))) ...[
                if (config.playerStyle == PlayerStyle.vinyl)
                  VinylCoverWidget(
                    track: previewTrack,
                    size: 108,
                    isPlaying: true,
                    animationSpeed: config.animationSpeed,
                  )
                else
                  CoverArt(
                    track: previewTrack,
                    size: config.playerStyle == PlayerStyle.minimal ? 84 : 108,
                    borderRadius: config.cornerRadius,
                    shape: config.coverShape,
                    elevation: 6,
                  ),
                const SizedBox(width: 14),
              ],
              Expanded(
                child: Container(
                  padding: config.playerStyle == PlayerStyle.cards
                      ? const EdgeInsets.all(10)
                      : EdgeInsets.zero,
                  decoration: config.playerStyle == PlayerStyle.cards
                      ? BoxDecoration(
                          color: config.glassPanels
                              ? scheme.surfaceContainerHigh.withValues(alpha: 0.55)
                              : scheme.surfaceContainerHigh,
                          borderRadius:
                              BorderRadius.circular(config.cornerRadius * 0.8),
                        )
                      : null,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        previewTrack.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                      Text(
                        previewTrack.artist,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                      ),
                      const SizedBox(height: 6),
                      StyledProgressBar(
                        value: 0.42,
                        max: 1.0,
                        style: config.progress,
                        isPlaying: true,
                        animationSpeed: config.animationSpeed,
                        onChanged: (_) {},
                        onChangeEnd: (_) {},
                      ),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          const Icon(Icons.skip_previous_rounded, size: 22),
                          Icon(
                            Icons.play_circle_filled_rounded,
                            size: 32,
                            color: scheme.primary,
                          ),
                          const Icon(Icons.skip_next_rounded, size: 22),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _WidgetPreviewCard extends StatelessWidget {
  const _WidgetPreviewCard({required this.cfg, required this.track});

  final ThemeConfig cfg;
  final Track? track;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final opacity = cfg.widgetOpacity.clamp(0.25, 1.0);
    final previewTitle = track?.title ?? 'Название трека';
    final previewArtist = track?.artist ?? 'Исполнитель';

    if (cfg.widgetStyle == WidgetStyle.splitCover) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: Container(
          height: 152,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: Colors.white.withValues(alpha: 0.22)),
          ),
          child: Row(
            children: [
              Expanded(
                flex: 46,
                child: track != null
                    ? CoverArt(
                        track: track!,
                        size: 152,
                        borderRadius: 0,
                        elevation: 0,
                      )
                    : Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [cfg.seed, cfg.accent],
                          ),
                        ),
                        child: const Icon(
                          Icons.music_note_rounded,
                          color: Colors.white,
                          size: 46,
                        ),
                      ),
              ),
              Expanded(
                flex: 54,
                child: Container(
                  padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        Color.lerp(cfg.seed, const Color(0xFF4A3D36), 0.55)!
                            .withValues(alpha: opacity),
                        Color.lerp(cfg.accent, const Color(0xFF2B221E), 0.65)!
                            .withValues(alpha: opacity),
                      ],
                    ),
                  ),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          if (cfg.widgetShowFavorite)
                            Padding(
                              padding: const EdgeInsets.only(right: 6),
                              child: Icon(
                                track?.favorite == true
                                    ? Icons.favorite_rounded
                                    : Icons.favorite_border_rounded,
                                size: 16,
                                color: Colors.white.withValues(alpha: 0.86),
                              ),
                            ),
                          Icon(
                            Icons.music_note_rounded,
                            size: 16,
                            color: Colors.white.withValues(alpha: 0.88),
                          ),
                        ],
                      ),
                      const Spacer(),
                      Text(
                        previewTitle,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                          fontSize: 13.5,
                          height: 1.15,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        previewArtist,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.78),
                          fontSize: 11.5,
                        ),
                      ),
                      const Spacer(),
                      const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.fast_rewind_rounded,
                              color: Colors.white, size: 22),
                          SizedBox(width: 14),
                          Icon(Icons.pause_rounded,
                              color: Colors.white, size: 28),
                          SizedBox(width: 14),
                          Icon(Icons.fast_forward_rounded,
                              color: Colors.white, size: 22),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (cfg.widgetStyle == WidgetStyle.iosCard) {
      return Container(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color.lerp(cfg.seed, const Color(0xFFB45309), 0.35)!
                  .withValues(alpha: opacity),
              Color.lerp(cfg.accent, const Color(0xFF78350F), 0.55)!
                  .withValues(alpha: opacity),
            ],
          ),
          border: Border.all(color: Colors.white.withValues(alpha: 0.22)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                if (track != null)
                  CoverArt(
                    track: track!,
                    size: 68,
                    borderRadius: 12,
                    elevation: 2,
                  )
                else
                  Container(
                    width: 68,
                    height: 68,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      gradient: LinearGradient(
                        colors: [cfg.seed, cfg.accent],
                      ),
                    ),
                    child: const Icon(
                      Icons.graphic_eq_rounded,
                      color: Colors.white,
                      size: 30,
                    ),
                  ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          if (cfg.widgetShowFavorite)
                            Padding(
                              padding: const EdgeInsets.only(right: 6),
                              child: Icon(
                                track?.favorite == true
                                    ? Icons.favorite_rounded
                                    : Icons.favorite_border_rounded,
                                size: 15,
                                color: Colors.white.withValues(alpha: 0.86),
                              ),
                            ),
                          Icon(
                            Icons.music_note_rounded,
                            size: 15,
                            color: Colors.white.withValues(alpha: 0.88),
                          ),
                        ],
                      ),
                      Text(
                        previewTitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                        ),
                      ),
                      Text(
                        previewArtist,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.82),
                          fontSize: 11.5,
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.fast_rewind_rounded,
                              color: Colors.white, size: 22),
                          SizedBox(width: 16),
                          Icon(Icons.pause_rounded,
                              color: Colors.white, size: 26),
                          SizedBox(width: 16),
                          Icon(Icons.fast_forward_rounded,
                              color: Colors.white, size: 22),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Text(
                  '1:21',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.82),
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: 0.48,
                      minHeight: 4,
                      color: Colors.white,
                      backgroundColor: Colors.white.withValues(alpha: 0.3),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  '-1:27',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.82),
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ],
        ),
      );
    }

    final isArtwork = cfg.widgetStyle == WidgetStyle.artworkCard;
    final isMinimal = cfg.widgetStyle == WidgetStyle.minimalDark;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: isArtwork
            ? LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  cfg.seed.withValues(alpha: 0.48 * opacity),
                  const Color(0xFF0A0F1A).withValues(alpha: opacity),
                  cfg.accent.withValues(alpha: 0.35 * opacity),
                ],
              )
            : null,
        color: isArtwork
            ? null
            : (isMinimal
                ? const Color(0xFF0B0E14).withValues(alpha: opacity)
                : const Color(0xFF151C2B).withValues(alpha: opacity * 0.85)),
        border: Border.all(
          color: (isArtwork ? cfg.seed : Colors.white)
              .withValues(alpha: isMinimal ? 0.08 : 0.22),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              gradient: LinearGradient(
                colors: [cfg.seed, cfg.accent],
              ),
            ),
            child: const Icon(
              Icons.graphic_eq_rounded,
              color: Colors.white,
              size: 22,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'OPENPLAYER',
                  style: TextStyle(
                    fontSize: 9,
                    letterSpacing: 1.1,
                    fontWeight: FontWeight.w800,
                    color: cfg.seed,
                  ),
                ),
                Text(
                  previewTitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: 13.5,
                  ),
                ),
                Text(
                  previewArtist,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.72),
                    fontSize: 11.5,
                  ),
                ),
              ],
            ),
          ),
          if (cfg.widgetShowFavorite)
            Padding(
              padding: const EdgeInsets.only(right: 4),
              child: Icon(
                track?.favorite == true
                    ? Icons.favorite_rounded
                    : Icons.favorite_border_rounded,
                size: 18,
                color: track?.favorite == true
                    ? scheme.primary
                    : Colors.white70,
              ),
            ),
          const Icon(Icons.skip_previous_rounded, color: Colors.white, size: 22),
          const SizedBox(width: 2),
          Icon(Icons.play_circle_filled_rounded, color: cfg.seed, size: 30),
          const SizedBox(width: 2),
          const Icon(Icons.skip_next_rounded, color: Colors.white, size: 22),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        text,
        style: Theme.of(context).textTheme.titleSmall?.copyWith(
              color: Theme.of(context).colorScheme.primary,
              fontWeight: FontWeight.w700,
            ),
      ),
    );
  }
}

class _ColorTile extends StatelessWidget {
  const _ColorTile({
    required this.label,
    required this.color,
    required this.onTap,
  });

  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: Theme.of(context).colorScheme.outlineVariant,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                color: color,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white30),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SliderRow extends StatelessWidget {
  const _SliderRow({
    required this.label,
    required this.valueLabel,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
  });

  final String label;
  final String valueLabel;
  final double value;
  final double min;
  final double max;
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
          onChanged: onChanged,
        ),
      ],
    );
  }
}
