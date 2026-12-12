import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import '../../core/providers.dart';
import '../../data/models/track.dart';
import '../library/library_controller.dart';
import 'lrc_parser.dart';
import 'lyrics_service.dart';

Future<void> showLyricsSheet(BuildContext context, Track track) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => _LyricsSheet(initialTrack: track),
  );
}

class _LyricsSheet extends ConsumerStatefulWidget {
  const _LyricsSheet({required this.initialTrack});

  final Track initialTrack;

  @override
  ConsumerState<_LyricsSheet> createState() => _LyricsSheetState();
}

class _LyricsSheetState extends ConsumerState<_LyricsSheet> {
  final ScrollController _scrollCtrl = ScrollController();
  LyricsResult? _result;
  bool _loading = true;
  String? _loadedKey;
  int _lastActiveLine = -1;

  @override
  void initState() {
    super.initState();
    _load(widget.initialTrack);
  }

  @override
  void dispose() {
    _scrollCtrl.dispose();
    super.dispose();
  }

  Future<void> _load(Track track) async {
    setState(() {
      _loading = true;
      _loadedKey = track.key;
      _lastActiveLine = -1;
    });
    final allowLrclib = ref.read(lrclibEnabledProvider);
    final res = await ref
        .read(lyricsServiceProvider)
        .loadLyrics(track, allowLrclib: allowLrclib);
    if (!mounted || _loadedKey != track.key) return;
    setState(() {
      _result = res;
      _loading = false;
    });
  }

  void _scrollToLine(int idx) {
    if (idx < 0 || !_scrollCtrl.hasClients) return;
    final targetOffset = (idx * 44.0 - 120).clamp(
      0.0,
      _scrollCtrl.position.maxScrollExtent,
    );
    _scrollCtrl.animateTo(
      targetOffset,
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    final track = ref.watch(currentTrackProvider).value ?? widget.initialTrack;
    if (_loadedKey != track.key) {
      Future.microtask(() => _load(track));
    }

    final position = ref.watch(positionProvider).value ?? Duration.zero;
    final lrclibEnabled = ref.watch(lrclibEnabledProvider);
    final scheme = Theme.of(context).colorScheme;
    final parsed = _result?.parsed;
    final activeIdx = (parsed != null && parsed.isSynced)
        ? LrcParser.activeLineIndex(parsed.lines, position)
        : -1;

    if (activeIdx >= 0 && activeIdx != _lastActiveLine) {
      _lastActiveLine = activeIdx;
      WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToLine(activeIdx));
    }

    return DraggableScrollableSheet(
      initialChildSize: 0.78,
      maxChildSize: 0.94,
      minChildSize: 0.45,
      expand: false,
      builder: (_, _) {
        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 12, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          track.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context)
                              .textTheme
                              .titleMedium
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                        Text(
                          _sourceLabel(_result?.source),
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                color: scheme.onSurfaceVariant,
                              ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.edit_note_rounded),
                    tooltip: 'Редактировать текст',
                    onPressed: () => _editLyricsDialog(context, track),
                  ),
                ],
              ),
            ),
            SwitchListTile(
              dense: true,
              title: const Text('Онлайн-поиск текстов (LRCLIB)'),
              subtitle: const Text('По умолчанию выключено'),
              value: lrclibEnabled,
              onChanged: (v) async {
                await ref.read(lrclibEnabledProvider.notifier).setEnabled(v);
                await _load(track);
              },
            ),
            const Divider(height: 1),
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : parsed == null || parsed.isEmpty
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.lyrics_outlined,
                                  size: 56,
                                  color: scheme.onSurfaceVariant,
                                ),
                                const SizedBox(height: 12),
                                const Text('Текст песни не найден'),
                                const SizedBox(height: 12),
                                FilledButton.tonalIcon(
                                  onPressed: () =>
                                      _editLyricsDialog(context, track),
                                  icon: const Icon(Icons.edit_rounded),
                                  label: const Text('Добавить вручную'),
                                ),
                              ],
                            ),
                          ),
                        )
                      : ListView.builder(
                          controller: _scrollCtrl,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 20,
                            vertical: 16,
                          ),
                          itemCount: parsed.lines.length,
                          itemBuilder: (_, idx) {
                            final line = parsed.lines[idx];
                            final isActive = idx == activeIdx;
                            return InkWell(
                              borderRadius: BorderRadius.circular(10),
                              onTap: line.time == null
                                  ? null
                                  : () => ref
                                      .read(audioHandlerProvider)
                                      .seek(line.time!),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 8,
                                  horizontal: 6,
                                ),
                                child: Text(
                                  line.text,
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleMedium
                                      ?.copyWith(
                                        fontWeight: isActive
                                            ? FontWeight.w800
                                            : FontWeight.w400,
                                        color: parsed.isSynced
                                            ? (isActive
                                                ? scheme.primary
                                                : scheme.onSurface
                                                    .withValues(alpha: 0.55))
                                            : scheme.onSurface,
                                      ),
                                ),
                              ),
                            );
                          },
                        ),
            ),
          ],
        );
      },
    );
  }

  String _sourceLabel(LyricsSourceKind? kind) {
    return switch (kind) {
      LyricsSourceKind.manual => 'Источник: сохранённый текст',
      LyricsSourceKind.localLrc => 'Источник: локальный файл .lrc',
      LyricsSourceKind.embedded => 'Источник: тег внутри файла',
      LyricsSourceKind.lrclib => 'Источник: LRCLIB',
      LyricsSourceKind.none || null => 'Текст отсутствует',
    };
  }

  Future<void> _editLyricsDialog(BuildContext context, Track track) async {
    final ctrl = TextEditingController(text: _result?.raw ?? '');
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Текст песни'),
        content: TextField(
          controller: ctrl,
          minLines: 8,
          maxLines: 14,
          decoration: const InputDecoration(
            hintText: 'Вставьте текст или LRC с тайм-кодами [00:12.34]...',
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
              await ref
                  .read(libraryControllerProvider.notifier)
                  .saveTrackOverride(
                    trackKey: track.key,
                    title: track.overrideTitle,
                    artist: track.overrideArtist,
                    album: track.overrideAlbum,
                    lyrics: ctrl.text,
                    keepExistingCoverIfNull: true,
                  );
              if (ctx.mounted) Navigator.pop(ctx);
              await _load(track.copyWith(overrideLyrics: ctrl.text));
            },
            child: const Text('Сохранить'),
          ),
        ],
      ),
    );
  }
}
