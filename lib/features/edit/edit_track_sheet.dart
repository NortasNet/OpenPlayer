import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import '../../data/models/track.dart';
import '../../theme/theme_config.dart';
import '../../theme/theme_controller.dart';
import '../../widgets/cover_art.dart';
import '../library/library_controller.dart';

Future<void> showEditTrackSheet(BuildContext context, Track track) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => _EditTrackSheet(track: track),
  );
}

Future<void> showTrackWallpaperSheet(BuildContext context, Track track) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => _TrackWallpaperSheet(track: track),
  );
}

Future<void> showBatchEditSheet(BuildContext context, List<Track> tracks) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => _BatchEditSheet(tracks: tracks),
  );
}

Future<String?> _pickAndCopyImage(String folder, String prefix) async {
  final picker = ImagePicker();
  final picked = await picker.pickImage(
    source: ImageSource.gallery,
    maxWidth: 1600,
    maxHeight: 1600,
    imageQuality: 90,
  );
  if (picked == null) return null;
  final dir = await getApplicationSupportDirectory();
  final targetDir = Directory(p.join(dir.path, folder));
  if (!await targetDir.exists()) {
    await targetDir.create(recursive: true);
  }
  final ext = p.extension(picked.path).isEmpty ? '.jpg' : p.extension(picked.path);
  final dest = File(
    p.join(targetDir.path, '${prefix}_${DateTime.now().millisecondsSinceEpoch}$ext'),
  );
  await File(picked.path).copy(dest.path);
  return dest.path;
}

Future<String?> _pickAndCopyVideo(String folder, String prefix) async {
  final files = await FilePicker.pickFiles(type: FileType.video);
  if (files.isEmpty) return null;
  final srcPath = files.first.path;
  if (srcPath == null) return null;
  final dir = await getApplicationSupportDirectory();
  final targetDir = Directory(p.join(dir.path, folder));
  if (!await targetDir.exists()) {
    await targetDir.create(recursive: true);
  }
  final ext = p.extension(srcPath).isEmpty ? '.mp4' : p.extension(srcPath);
  final dest = File(
    p.join(targetDir.path, '${prefix}_${DateTime.now().millisecondsSinceEpoch}$ext'),
  );
  await File(srcPath).copy(dest.path);
  return dest.path;
}

String wallpaperFitLabel(WallpaperFit fit) {
  return switch (fit) {
    WallpaperFit.cover => 'Заполнить',
    WallpaperFit.fill => 'Растянуть',
    WallpaperFit.contain => 'Вписать',
    WallpaperFit.fitWidth => 'По ширине',
    WallpaperFit.fitHeight => 'По высоте',
  };
}

class _TrackWallpaperSheet extends ConsumerStatefulWidget {
  const _TrackWallpaperSheet({required this.track});

  final Track track;

  @override
  ConsumerState<_TrackWallpaperSheet> createState() =>
      _TrackWallpaperSheetState();
}

class _TrackWallpaperSheetState extends ConsumerState<_TrackWallpaperSheet> {
  String? _bgPath;
  late WallpaperFit _bgFit;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _bgPath = widget.track.overrideBgPath;
    final defaultFit = ref.read(themeControllerProvider).config.bgFit;
    _bgFit = ThemeConfig.parseFit(widget.track.overrideBgFit, defaultFit);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isVideo = ThemeConfig.isVideoPath(_bgPath);

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Обои для этого трека',
                        style: Theme.of(context)
                            .textTheme
                            .titleLarge
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                      Text(
                        widget.track.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context)
                            .textTheme
                            .bodySmall
                            ?.copyWith(color: scheme.onSurfaceVariant),
                      ),
                    ],
                  ),
                ),
                if (_bgPath != null)
                  TextButton.icon(
                    onPressed: () => setState(() => _bgPath = null),
                    icon: const Icon(Icons.restore_rounded, size: 18),
                    label: const Text('Сбросить'),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            if (_bgPath != null)
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: scheme.surfaceContainerHigh,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: [
                    Icon(
                      isVideo ? Icons.videocam_rounded : Icons.image_rounded,
                      color: scheme.primary,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        isVideo
                            ? 'Видеообои: ${p.basename(_bgPath!)}'
                            : 'Фотообои: ${p.basename(_bgPath!)}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              )
            else
              Text(
                'Используются общие обои приложения. Выберите фото или видео специально для этого трека:',
                style: Theme.of(context)
                    .textTheme
                    .bodySmall
                    ?.copyWith(color: scheme.onSurfaceVariant),
              ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () async {
                      final path = await _pickAndCopyImage(
                        'track_wallpapers',
                        widget.track.key,
                      );
                      if (path != null && mounted) {
                        setState(() => _bgPath = path);
                      }
                    },
                    icon: const Icon(Icons.image_rounded),
                    label: const Text('Фото'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () async {
                      final path = await _pickAndCopyVideo(
                        'track_wallpapers',
                        widget.track.key,
                      );
                      if (path != null && mounted) {
                        setState(() => _bgPath = path);
                      }
                    },
                    icon: const Icon(Icons.videocam_rounded),
                    label: const Text('Видео'),
                  ),
                ),
              ],
            ),
            if (_bgPath != null) ...[
              const SizedBox(height: 14),
              Text(
                'Масштаб обоев',
                style: Theme.of(context).textTheme.labelLarge,
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: WallpaperFit.values.map((fit) {
                  return ChoiceChip(
                    label: Text(wallpaperFitLabel(fit)),
                    selected: _bgFit == fit,
                    onSelected: (_) => setState(() => _bgFit = fit),
                  );
                }).toList(),
              ),
            ],
            const SizedBox(height: 8),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              dense: true,
              title: const Text('Скрывать обложку при наличии фона'),
              value: ref.watch(themeControllerProvider).config.hideCoverWhenWallpaper,
              onChanged: (v) {
                final cur = ref.read(themeControllerProvider).config;
                ref
                    .read(themeControllerProvider.notifier)
                    .updateConfig(cur.copyWith(hideCoverWhenWallpaper: v));
              },
            ),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: _saving ? null : _save,
              child: const Text('Сохранить для трека'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    await ref.read(libraryControllerProvider.notifier).saveTrackOverride(
          trackKey: widget.track.key,
          title: widget.track.overrideTitle,
          artist: widget.track.overrideArtist,
          album: widget.track.overrideAlbum,
          bgMediaPath: _bgPath,
          bgFit: _bgPath == null ? null : _bgFit.name,
          keepExistingCoverIfNull: true,
          keepExistingLyricsIfNull: true,
        );
    if (mounted) Navigator.pop(context);
  }
}

class _EditTrackSheet extends ConsumerStatefulWidget {
  const _EditTrackSheet({required this.track});

  final Track track;

  @override
  ConsumerState<_EditTrackSheet> createState() => _EditTrackSheetState();
}

class _EditTrackSheetState extends ConsumerState<_EditTrackSheet> {
  late final TextEditingController _titleCtrl;
  late final TextEditingController _artistCtrl;
  late final TextEditingController _albumCtrl;
  late final TextEditingController _lyricsCtrl;
  String? _coverPath;
  String? _bgPath;
  late WallpaperFit _bgFit;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _titleCtrl =
        TextEditingController(text: widget.track.overrideTitle ?? widget.track.title);
    _artistCtrl = TextEditingController(
      text: widget.track.overrideArtist ??
          (widget.track.rawArtist == '<unknown>' ? '' : widget.track.rawArtist),
    );
    _albumCtrl = TextEditingController(
      text: widget.track.overrideAlbum ??
          (widget.track.rawAlbum == '<unknown>' ? '' : widget.track.rawAlbum),
    );
    _lyricsCtrl = TextEditingController(text: widget.track.overrideLyrics ?? '');
    _coverPath = widget.track.overrideCoverPath;
    _bgPath = widget.track.overrideBgPath;
    _bgFit = ThemeConfig.parseFit(widget.track.overrideBgFit);
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _artistCtrl.dispose();
    _albumCtrl.dispose();
    _lyricsCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 4, 20, 20 + bottomInset),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Text(
                  'Редактировать трек',
                  style: Theme.of(context)
                      .textTheme
                      .titleLarge
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                const Spacer(),
                if (widget.track.hasOverrides)
                  TextButton.icon(
                    onPressed: _saving ? null : _reset,
                    icon: const Icon(Icons.restore_rounded, size: 18),
                    label: const Text('Сбросить'),
                  ),
              ],
            ),
            Text(
              'Правки хранятся только внутри OpenPlayer — файл не изменяется.',
              style: Theme.of(context)
                  .textTheme
                  .bodySmall
                  ?.copyWith(color: scheme.onSurfaceVariant),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                GestureDetector(
                  onTap: _pickCover,
                  child: Stack(
                    alignment: Alignment.bottomRight,
                    children: [
                      _coverPath != null && File(_coverPath!).existsSync()
                          ? ClipRRect(
                              borderRadius: BorderRadius.circular(14),
                              child: Image.file(
                                File(_coverPath!),
                                width: 84,
                                height: 84,
                                fit: BoxFit.cover,
                              ),
                            )
                          : CoverArt(
                              track: widget.track,
                              size: 84,
                              borderRadius: 14,
                            ),
                      Container(
                        padding: const EdgeInsets.all(5),
                        decoration: BoxDecoration(
                          color: scheme.primary,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.photo_camera_rounded,
                          size: 16,
                          color: scheme.onPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      OutlinedButton.icon(
                        onPressed: _pickCover,
                        icon: const Icon(Icons.image_rounded, size: 18),
                        label: const Text('Выбрать обложку'),
                      ),
                      if (_coverPath != null)
                        TextButton(
                          onPressed: () => setState(() => _coverPath = null),
                          child: const Text('Убрать свою обложку'),
                        ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _titleCtrl,
              decoration: const InputDecoration(
                labelText: 'Название трека',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _artistCtrl,
              decoration: const InputDecoration(
                labelText: 'Исполнитель',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _albumCtrl,
              decoration: const InputDecoration(
                labelText: 'Альбом',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _lyricsCtrl,
              minLines: 3,
              maxLines: 6,
              decoration: const InputDecoration(
                labelText: 'Текст песни (или LRC)',
                alignLabelWithHint: true,
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 14),
            Text(
              'Свои обои на фон для этого трека',
              style: Theme.of(context).textTheme.labelLarge,
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                OutlinedButton.icon(
                  onPressed: () async {
                    final path = await _pickAndCopyImage(
                      'track_wallpapers',
                      widget.track.key,
                    );
                    if (path != null && mounted) setState(() => _bgPath = path);
                  },
                  icon: const Icon(Icons.image_rounded, size: 18),
                  label: const Text('Фото'),
                ),
                const SizedBox(width: 8),
                OutlinedButton.icon(
                  onPressed: () async {
                    final path = await _pickAndCopyVideo(
                      'track_wallpapers',
                      widget.track.key,
                    );
                    if (path != null && mounted) setState(() => _bgPath = path);
                  },
                  icon: const Icon(Icons.videocam_rounded, size: 18),
                  label: const Text('Видео'),
                ),
                if (_bgPath != null)
                  IconButton(
                    tooltip: 'Убрать обои трека',
                    onPressed: () => setState(() => _bgPath = null),
                    icon: const Icon(Icons.clear_rounded),
                  ),
              ],
            ),
            if (_bgPath != null) ...[
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: WallpaperFit.values.map((fit) {
                  return ChoiceChip(
                    label: Text(wallpaperFitLabel(fit)),
                    selected: _bgFit == fit,
                    onSelected: (_) => setState(() => _bgFit = fit),
                  );
                }).toList(),
              ),
            ],
            const SizedBox(height: 18),
            FilledButton(
              onPressed: _saving ? null : _save,
              child: _saving
                  ? const SizedBox(
                      height: 18,
                      width: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Сохранить'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickCover() async {
    final path = await _pickAndCopyImage('custom_covers', widget.track.key);
    if (path != null && mounted) {
      setState(() => _coverPath = path);
    }
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    await ref.read(libraryControllerProvider.notifier).saveTrackOverride(
          trackKey: widget.track.key,
          title: _titleCtrl.text,
          artist: _artistCtrl.text,
          album: _albumCtrl.text,
          coverPath: _coverPath,
          lyrics: _lyricsCtrl.text,
          bgMediaPath: _bgPath,
          bgFit: _bgPath == null ? null : _bgFit.name,
        );
    if (mounted) Navigator.pop(context);
  }

  Future<void> _reset() async {
    setState(() => _saving = true);
    await ref
        .read(libraryControllerProvider.notifier)
        .resetTrackOverride(widget.track.key);
    if (mounted) Navigator.pop(context);
  }
}

class _BatchEditSheet extends ConsumerStatefulWidget {
  const _BatchEditSheet({required this.tracks});

  final List<Track> tracks;

  @override
  ConsumerState<_BatchEditSheet> createState() => _BatchEditSheetState();
}

class _BatchEditSheetState extends ConsumerState<_BatchEditSheet> {
  final _artistCtrl = TextEditingController();
  final _albumCtrl = TextEditingController();
  bool _applyArtist = false;
  bool _applyAlbum = false;
  bool _applyCover = false;
  String? _coverPath;
  bool _saving = false;

  @override
  void dispose() {
    _artistCtrl.dispose();
    _albumCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 4, 20, 20 + bottomInset),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Пакетное редактирование (${widget.tracks.length} треков)',
              style: Theme.of(context)
                  .textTheme
                  .titleLarge
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 12),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              value: _applyArtist,
              onChanged: (v) => setState(() => _applyArtist = v ?? false),
              title: const Text('Изменить исполнителя'),
            ),
            if (_applyArtist)
              TextField(
                controller: _artistCtrl,
                decoration: const InputDecoration(
                  labelText: 'Новый исполнитель',
                  border: OutlineInputBorder(),
                ),
              ),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              value: _applyAlbum,
              onChanged: (v) => setState(() => _applyAlbum = v ?? false),
              title: const Text('Изменить альбом'),
            ),
            if (_applyAlbum)
              TextField(
                controller: _albumCtrl,
                decoration: const InputDecoration(
                  labelText: 'Новый альбом',
                  border: OutlineInputBorder(),
                ),
              ),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              value: _applyCover,
              onChanged: (v) => setState(() => _applyCover = v ?? false),
              title: const Text('Назначить обложку'),
            ),
            if (_applyCover)
              Row(
                children: [
                  OutlinedButton.icon(
                    onPressed: () async {
                      final p = await _pickAndCopyImage('custom_covers', 'batch');
                      if (p != null && mounted) setState(() => _coverPath = p);
                    },
                    icon: const Icon(Icons.image_rounded),
                    label: Text(_coverPath == null ? 'Выбрать фото' : 'Обложка выбрана'),
                  ),
                ],
              ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: _saving || (!_applyArtist && !_applyAlbum && !_applyCover)
                  ? null
                  : () async {
                      setState(() => _saving = true);
                      await ref
                          .read(libraryControllerProvider.notifier)
                          .saveBatchOverrides(
                            trackKeys: widget.tracks.map((t) => t.key).toList(),
                            artist: _artistCtrl.text,
                            album: _albumCtrl.text,
                            coverPath: _coverPath,
                            updateArtist: _applyArtist,
                            updateAlbum: _applyAlbum,
                            updateCover: _applyCover,
                          );
                      if (context.mounted) Navigator.pop(context);
                    },
              child: const Text('Применить ко всем'),
            ),
          ],
        ),
      ),
    );
  }
}
