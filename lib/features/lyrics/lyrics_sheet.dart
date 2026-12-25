import 'dart:async';
import 'package:flutter/rendering.dart';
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
  List<GlobalKey> _lineKeys = const [];
  LyricsResult? _result;
  bool _loading = true;
  bool _downloading = false;
  bool _userScrolling = false;
  bool _initialScrollPending = true;
  String? _loadedKey;
  int _lastActiveLine = -1;

  Duration _anchorPos = Duration.zero;
  DateTime _anchorAt = DateTime.now();
  Timer? _syncTicker;
  Timer? _resumeAutoScrollTimer;

  @override
  void initState() {
    super.initState();
    _load(widget.initialTrack);
  }

  @override
  void dispose() {
    _syncTicker?.cancel();
    _resumeAutoScrollTimer?.cancel();
    _scrollCtrl.dispose();
    super.dispose();
  }

  void _rebuildLineKeys(int count) {
    _lineKeys = List<GlobalKey>.generate(count, (_) => GlobalKey());
  }

  void _updateTicker(bool playing) {
    final shouldTick = playing && (_result?.parsed.isSynced ?? false);
    if (shouldTick && _syncTicker == null) {
      _syncTicker = Timer.periodic(const Duration(milliseconds: 60), (_) {
        if (mounted) setState(() {});
      });
    } else if (!shouldTick && _syncTicker != null) {
      _syncTicker?.cancel();
      _syncTicker = null;
    }
  }

  Future<void> _persistLyrics(Track track, String raw) async {
    await ref.read(libraryControllerProvider.notifier).saveTrackOverride(
          trackKey: track.key,
          title: track.overrideTitle,
          artist: track.overrideArtist,
          album: track.overrideAlbum,
          lyrics: raw,
          keepExistingCoverIfNull: true,
          keepExistingBgIfNull: true,
        );
  }

  Future<void> _load(Track track) async {
    setState(() {
      _loading = true;
      _loadedKey = track.key;
      _lastActiveLine = -1;
      _userScrolling = false;
      _initialScrollPending = true;
      _lineKeys = const [];
    });
    final allowLrclib = ref.read(lrclibEnabledProvider);
    final res = await ref
        .read(lyricsServiceProvider)
        .loadLyrics(track, allowLrclib: allowLrclib);
    if (!mounted || _loadedKey != track.key) return;
    _rebuildLineKeys(res.parsed.lines.length);
    if (res.source == LyricsSourceKind.lrclib && res.raw.trim().isNotEmpty) {
      unawaited(_persistLyrics(track, res.raw));
      setState(() {
        _result = LyricsResult(
          raw: res.raw,
          parsed: res.parsed,
          source: LyricsSourceKind.manual,
        );
        _loading = false;
      });
    } else {
      setState(() {
        _result = res;
        _loading = false;
      });
    }
  }

  Future<void> _downloadFromInternet(Track track) async {
    if (_downloading) return;
    setState(() => _downloading = true);
    try {
      final fetched = await ref
          .read(lyricsServiceProvider)
          .fetchFromLrclibDetailed(track);
      if (!mounted || _loadedKey != track.key) return;
      if (fetched == null || fetched.raw.trim().isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Текст для этого трека не найден в интернете'),
          ),
        );
        return;
      }
      await _persistLyrics(track, fetched.raw);
      if (!mounted || _loadedKey != track.key) return;
      final parsed = LrcParser.parse(fetched.raw);
      _rebuildLineKeys(parsed.lines.length);
      setState(() {
        _result = LyricsResult(
          raw: fetched.raw,
          parsed: parsed,
          source: LyricsSourceKind.manual,
        );
        _lastActiveLine = -1;
        _userScrolling = false;
        _initialScrollPending = true;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Текст загружен и сохранён офлайн')),
      );
    } finally {
      if (mounted) setState(() => _downloading = false);
    }
  }

  void _scrollToLine(int idx, double speed, {required bool animate}) {
    if (!mounted || idx < 0 || idx >= _lineKeys.length) return;
    final ctx = _lineKeys[idx].currentContext;
    if (ctx == null) return;
    Scrollable.ensureVisible(
      ctx,
      alignment: 0.36,
      duration: animate ? LrcParser.scrollDurationForSpeed(speed) : Duration.zero,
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
    final duration = ref.watch(durationProvider).value ?? track.duration;
    final playing = ref.watch(playingProvider).value ?? false;
    final speed = ref.watch(playbackSpeedProvider).value ?? 1.0;

    if (position != _anchorPos) {
      _anchorPos = position;
      _anchorAt = DateTime.now();
    }
    _updateTicker(playing);

    final effectivePos = LrcParser.effectiveLyricsPosition(
      anchorPosition: _anchorPos,
      elapsedSinceAnchor: DateTime.now().difference(_anchorAt),
      playbackSpeed: speed,
      isPlaying: playing,
      duration: duration,
    );

    final lrclibEnabled = ref.watch(lrclibEnabledProvider);
    final scheme = Theme.of(context).colorScheme;
    final parsed = _result?.parsed;
    final activeIdx = (parsed != null && parsed.isSynced)
        ? LrcParser.activeLineIndex(parsed.lines, effectivePos)
        : -1;

    if (activeIdx >= 0 && activeIdx != _lastActiveLine) {
      final wasInitial = _initialScrollPending;
      _lastActiveLine = activeIdx;
      _initialScrollPending = false;
      if (!_userScrolling) {
        WidgetsBinding.instance.addPostFrameCallback(
          (_) => _scrollToLine(activeIdx, speed, animate: !wasInitial),
        );
      }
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
                    icon: _downloading
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.cloud_download_rounded),
                    tooltip: 'Загрузить из интернета и сохранить',
                    onPressed: _downloading
                        ? null
                        : () => _downloadFromInternet(track),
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
              title: const Text('Автопоиск текстов (LRCLIB)'),
              subtitle: const Text(
                'Найденные тексты автоматически сохраняются в память',
              ),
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
                                FilledButton.icon(
                                  onPressed: _downloading
                                      ? null
                                      : () => _downloadFromInternet(track),
                                  icon: const Icon(Icons.cloud_download_rounded),
                                  label: const Text('Загрузить из интернета'),
                                ),
                                const SizedBox(height: 8),
                                OutlinedButton.icon(
                                  onPressed: () =>
                                      _editLyricsDialog(context, track),
                                  icon: const Icon(Icons.edit_rounded),
                                  label: const Text('Добавить вручную'),
                                ),
                              ],
                            ),
                          ),
                        )
                      : NotificationListener<UserScrollNotification>(
                          onNotification: (n) {
                            if (parsed.isSynced &&
                                n.direction != ScrollDirection.idle) {
                              _userScrolling = true;
                              _resumeAutoScrollTimer?.cancel();
                              _resumeAutoScrollTimer =
                                  Timer(const Duration(seconds: 4), () {
                                if (mounted) {
                                  _userScrolling = false;
                                  _scrollToLine(
                                    _lastActiveLine,
                                    speed,
                                    animate: true,
                                  );
                                }
                              });
                            }
                            return false;
                          },
                          child: SingleChildScrollView(
                            controller: _scrollCtrl,
                            padding: const EdgeInsets.fromLTRB(20, 24, 20, 160),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: List.generate(parsed.lines.length, (idx) {
                                final line = parsed.lines[idx];
                                final isActive = idx == activeIdx;
                                return InkWell(
                                  key: idx < _lineKeys.length
                                      ? _lineKeys[idx]
                                      : null,
                                  borderRadius: BorderRadius.circular(10),
                                  onTap: line.time == null
                                      ? null
                                      : () {
                                          _userScrolling = false;
                                          _resumeAutoScrollTimer?.cancel();
                                          ref
                                              .read(audioHandlerProvider)
                                              .seek(line.time!);
                                        },
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 9,
                                      horizontal: 6,
                                    ),
                                    child: Text(
                                      line.text,
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleMedium
                                          ?.copyWith(
                                            height: 1.38,
                                            fontSize: isActive ? 18 : 16,
                                            fontWeight: isActive
                                                ? FontWeight.w800
                                                : FontWeight.w400,
                                            color: parsed.isSynced
                                                ? (isActive
                                                    ? scheme.primary
                                                    : scheme.onSurface
                                                        .withValues(alpha: 0.48))
                                                : scheme.onSurface,
                                          ),
                                    ),
                                  ),
                                );
                              }),
                            ),
                          ),
                        ),
            ),
          ],
        );
      },
    );
  }

  String _sourceLabel(LyricsSourceKind? kind) {
    return switch (kind) {
      LyricsSourceKind.manual => 'Источник: сохранённый текст (офлайн)',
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
              await _persistLyrics(track, ctrl.text);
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
