import 'dart:async';
import 'dart:ui';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import '../../audio/open_audio_handler.dart';
import '../../audio/sleep_timer.dart';
import '../../core/providers.dart';
import '../../data/models/track.dart';
import '../../theme/theme_config.dart';
import '../../theme/theme_controller.dart';
import '../../widgets/blurred_background.dart';
import '../../widgets/cover_art.dart';
import '../../widgets/visualizer_view.dart';
import '../../widgets/wavy_slider.dart';
import '../edit/edit_track_sheet.dart';
import '../library/library_controller.dart';
import '../lyrics/lrc_parser.dart';
import '../lyrics/lyrics_service.dart';
import '../playlists/add_to_playlist_sheet.dart';
import 'styles/player_styles.dart';

class NowPlayingScreen extends ConsumerStatefulWidget {
  const NowPlayingScreen({super.key});

  @override
  ConsumerState<NowPlayingScreen> createState() => _NowPlayingScreenState();
}

class _NowPlayingScreenState extends ConsumerState<NowPlayingScreen> {
  // 0 = Queue, 1 = Song (default), 2 = Lyrics
  late final PageController _sectionController;
  int _sectionIndex = 1;
  double? _dragSeekMs;
  bool _showPlayerNote = false;

  @override
  void initState() {
    super.initState();
    _sectionController = PageController(initialPage: 1);
  }

  @override
  void dispose() {
    _sectionController.dispose();
    super.dispose();
  }

  void _goToSection(int index) {
    if (_sectionIndex == index) return;
    setState(() => _sectionIndex = index);
    if (_sectionController.hasClients) {
      _sectionController.jumpToPage(index);
    }
  }

  @override
  Widget build(BuildContext context) {
    final track = ref.watch(currentTrackProvider).value;
    final queue = ref.watch(queueProvider).value ?? const <Track>[];
    final currentIdx = ref.watch(currentIndexProvider).value ?? 0;
    final cfg = ref.watch(themeControllerProvider).config;

    if (track == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const Center(child: Text('Нет активного трека')),
      );
    }

    final playing = ref.watch(playingProvider).value ?? false;
    final position = ref.watch(positionProvider).value ?? Duration.zero;
    final duration = ref.watch(durationProvider).value ?? track.duration;
    final shuffle = ref.watch(shuffleProvider).value ?? false;
    final repeat = ref.watch(repeatModeProvider).value ?? RepeatModeX.off;
    final speed = ref.watch(playbackSpeedProvider).value ?? 1.0;
    final pitch = ref.watch(playbackPitchProvider).value ?? 1.0;
    final isSpeedModified =
        (speed - 1.0).abs() > 0.01 || (pitch - 1.0).abs() > 0.01;
    final sleepTimer = ref.watch(sleepTimerProvider);
    final handler = ref.read(audioHandlerProvider);
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final maxMs = duration.inMilliseconds.clamp(1, 1 << 30).toDouble();
    final sliderValue =
        (_dragSeekMs ?? position.inMilliseconds.toDouble()).clamp(0.0, maxMs);

    final hasCustomBg = hasActiveCustomWallpaper(cfg, track);
    final hideCover = cfg.hideCoverWhenWallpaper && hasCustomBg;
    final isSongTab = _sectionIndex == 1;
    final queueLabel =
        queue.isEmpty ? 'Очередь' : '#${currentIdx + 1}/${queue.length}';

    return Scaffold(
      backgroundColor: scheme.surface,
      body: BlurredBackground(
        config: cfg,
        track: track,
        child: SafeArea(
          child: Column(
            children: [
              // Top bar: Back | [Queue | Song | Lyrics] | Menu
              Padding(
                padding: const EdgeInsets.fromLTRB(6, 6, 6, 4),
                child: Row(
                  children: [
                    IconButton(
                      icon: const Icon(
                        Icons.keyboard_arrow_down_rounded,
                        size: 32,
                      ),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                    Expanded(
                      child: _TopSectionSwitcher(
                        selectedIndex: _sectionIndex,
                        queueLabel: queueLabel,
                        glass: cfg.glassPanels,
                        onSelect: _goToSection,
                      ),
                    ),
                    PopupMenuButton<String>(
                      icon: const Icon(Icons.more_vert_rounded),
                      onSelected: (action) {
                        switch (action) {
                          case 'appearance':
                            context.push('/appearance');
                          case 'track_bg':
                            showTrackWallpaperSheet(context, track);
                          case 'speed':
                            _showSpeedPitchSheet(context, ref);
                          case 'edit':
                            showEditTrackSheet(context, track);
                          case 'note':
                            _editPlayerNoteDialog(context, cfg);
                          case 'playlist':
                            showAddToPlaylistSheet(context, [track.key]);
                        }
                      },
                      itemBuilder: (_) => const [
                        PopupMenuItem(
                          value: 'appearance',
                          child: ListTile(
                            dense: true,
                            contentPadding: EdgeInsets.zero,
                            leading: Icon(Icons.palette_rounded),
                            title: Text('Внешний вид и обои'),
                          ),
                        ),
                        PopupMenuItem(
                          value: 'track_bg',
                          child: ListTile(
                            dense: true,
                            contentPadding: EdgeInsets.zero,
                            leading: Icon(Icons.wallpaper_rounded),
                            title: Text('Обои для этого трека'),
                          ),
                        ),
                        PopupMenuItem(
                          value: 'speed',
                          child: ListTile(
                            dense: true,
                            contentPadding: EdgeInsets.zero,
                            leading: Icon(Icons.speed_rounded),
                            title: Text('Скорость и тон (Slowed / Sped Up)'),
                          ),
                        ),
                        PopupMenuItem(
                          value: 'note',
                          child: ListTile(
                            dense: true,
                            contentPadding: EdgeInsets.zero,
                            leading: Icon(Icons.format_quote_rounded),
                            title: Text('Настроить цитату экрана'),
                          ),
                        ),
                        PopupMenuItem(
                          value: 'edit',
                          child: ListTile(
                            dense: true,
                            contentPadding: EdgeInsets.zero,
                            leading: Icon(Icons.edit_rounded),
                            title: Text('Редактировать теги'),
                          ),
                        ),
                        PopupMenuItem(
                          value: 'playlist',
                          child: ListTile(
                            dense: true,
                            contentPadding: EdgeInsets.zero,
                            leading: Icon(Icons.playlist_add_rounded),
                            title: Text('Добавить в плейлист'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              // Swipeable center area: Queue <-> Song <-> Lyrics
              Expanded(
                child: PageView(
                  controller: _sectionController,
                  onPageChanged: (idx) {
                    if (_sectionIndex != idx) {
                      setState(() => _sectionIndex = idx);
                    }
                  },
                  children: [
                    // Page 0: Inline Queue
                    _InlineQueueView(
                      queue: queue,
                      currentIdx: currentIdx,
                      glass: cfg.glassPanels,
                      onSelectTrack: (idx) {
                        handler.skipToQueueItem(idx);
                      },
                    ),

                    // Page 1: Song (Cover or clean wallpaper canvas + optional note + double-tap ±10s seek)
                    _SongCanvasView(
                      track: track,
                      cfg: cfg,
                      playing: playing,
                      hideCover: hideCover,
                      showNote: _showPlayerNote,
                      onCloseNote: () =>
                          setState(() => _showPlayerNote = false),
                      onEditNote: () => _editPlayerNoteDialog(context, cfg),
                      onSeekDelta: (delta) {
                        var next = position + delta;
                        if (next < Duration.zero) next = Duration.zero;
                        if (duration > Duration.zero && next > duration) {
                          next = duration;
                        }
                        handler.seek(next);
                      },
                      onSkipNext: () {
                        HapticFeedback.selectionClick();
                        handler.skipToNext();
                      },
                      onSkipPrev: () {
                        HapticFeedback.selectionClick();
                        handler.skipToPrevious();
                      },
                    ),

                    // Page 2: Inline Lyrics (speed-aware synced LRC + 1-tap online download & offline save)
                    _InlineLyricsView(
                      track: track,
                      position: position,
                      duration: duration,
                      playing: playing,
                      playbackSpeed: speed,
                      glass: cfg.glassPanels,
                    ),
                  ],
                ),
              ),

              // Reactive spectrum visualizer on Song tab
              if (isSongTab &&
                  cfg.showVisualizer &&
                  cfg.visualizerStyle != VisualizerStyle.circle)
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
                  child: VisualizerView(
                    style: cfg.visualizerStyle,
                    height: 46,
                  ),
                ),

              // Bottom anchored controls deck (stays fixed across all 3 pages)
              _BottomControlsDeck(
                cfg: cfg,
                hasCustomBg: hasCustomBg,
                isSongTab: isSongTab,
                scheme: scheme,
                isDark: isDark,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (isSongTab) ...[
                      // Track title, artist & Favorite button (also supports horizontal swipe-to-skip)
                      GestureDetector(
                        behavior: HitTestBehavior.translucent,
                        onHorizontalDragEnd: cfg.swipeCoverToSkip
                            ? (details) {
                                final vx = details.primaryVelocity ?? 0;
                                if (vx < -280) {
                                  HapticFeedback.selectionClick();
                                  handler.skipToNext();
                                } else if (vx > 280) {
                                  HapticFeedback.selectionClick();
                                  handler.skipToPrevious();
                                }
                              }
                            : null,
                        child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 22),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment:
                                    cfg.playerStyle == PlayerStyle.minimal
                                        ? CrossAxisAlignment.center
                                        : CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    track.title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: Theme.of(context)
                                        .textTheme
                                        .headlineSmall
                                        ?.copyWith(
                                          fontWeight: FontWeight.w800,
                                          letterSpacing: -0.3,
                                        ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    track.artist,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleMedium
                                        ?.copyWith(
                                          color: scheme.onSurfaceVariant,
                                          fontWeight: FontWeight.w500,
                                        ),
                                  ),
                                ],
                              ),
                            ),
                            if (isSpeedModified)
                              Padding(
                                padding: const EdgeInsets.only(right: 4),
                                child: ActionChip(
                                  visualDensity: VisualDensity.compact,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 4,
                                  ),
                                  label: Text(
                                    '${speed.toStringAsFixed(2).replaceFirst(RegExp(r'0$'), '')}x',
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w700,
                                      color: scheme.primary,
                                    ),
                                  ),
                                  onPressed: () =>
                                      _showSpeedPitchSheet(context, ref),
                                ),
                              ),
                            IconButton(
                              icon: Icon(
                                track.favorite
                                    ? Icons.favorite_rounded
                                    : Icons.favorite_border_rounded,
                                size: 26,
                                color: track.favorite
                                    ? const Color(0xFFF43F5E)
                                    : scheme.onSurfaceVariant,
                              ),
                              onPressed: () => ref
                                  .read(libraryControllerProvider.notifier)
                                  .toggleFavorite(track.key),
                            ),
                          ],
                        ),
                      ),
                      ),
                      const SizedBox(height: 6),
                    ],

                    // Progress bar + timestamps
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 18),
                      child: Column(
                        children: [
                          StyledProgressBar(
                            value: sliderValue,
                            max: maxMs,
                            style: cfg.progress,
                            isPlaying: playing,
                            animationSpeed: cfg.animationSpeed,
                            onChanged: (v) => setState(() => _dragSeekMs = v),
                            onChangeEnd: (v) {
                              handler.seek(Duration(milliseconds: v.round()));
                              setState(() => _dragSeekMs = null);
                            },
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 6),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  _formatDuration(
                                    Duration(
                                      milliseconds: sliderValue.round(),
                                    ),
                                  ),
                                  style: Theme.of(context)
                                      .textTheme
                                      .labelSmall
                                      ?.copyWith(
                                        color: scheme.onSurfaceVariant,
                                        fontWeight: FontWeight.w600,
                                      ),
                                ),
                                Text(
                                  _formatDuration(duration),
                                  style: Theme.of(context)
                                      .textTheme
                                      .labelSmall
                                      ?.copyWith(
                                        color: scheme.onSurfaceVariant,
                                        fontWeight: FontWeight.w600,
                                      ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 6),

                    // Primary transport row (Spotify / Yandex clean look)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          IconButton(
                            icon: Icon(
                              Icons.shuffle_rounded,
                              size: 24,
                              color: shuffle
                                  ? scheme.primary
                                  : scheme.onSurfaceVariant,
                            ),
                            onPressed: handler.toggleShuffle,
                          ),
                          IconButton(
                            iconSize: 38,
                            icon: const Icon(Icons.skip_previous_rounded),
                            onPressed: handler.skipToPrevious,
                          ),
                          _PlayPauseButton(
                            playing: playing,
                            isCardStyle: cfg.playerStyle == PlayerStyle.cards,
                            cornerRadius: cfg.cornerRadius,
                            onPressed: () =>
                                playing ? handler.pause() : handler.play(),
                          ),
                          IconButton(
                            iconSize: 38,
                            icon: const Icon(Icons.skip_next_rounded),
                            onPressed: handler.skipToNext,
                          ),
                          IconButton(
                            icon: Icon(
                              repeat == RepeatModeX.one
                                  ? Icons.repeat_one_rounded
                                  : Icons.repeat_rounded,
                              size: 24,
                              color: repeat != RepeatModeX.off
                                  ? scheme.primary
                                  : scheme.onSurfaceVariant,
                            ),
                            onPressed: handler.cycleRepeatMode,
                          ),
                        ],
                      ),
                    ),

                    if (isSongTab) ...[
                      const SizedBox(height: 10),
                      // Sleek bottom utility strip
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 18),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceAround,
                          children: [
                            _UtilityIconButton(
                              icon: Icons.lyrics_rounded,
                              label: 'Текст',
                              active: _sectionIndex == 2,
                              onTap: () => _goToSection(2),
                            ),
                            _UtilityIconButton(
                              icon: Icons.equalizer_rounded,
                              label: 'Звук',
                              onTap: () => context.push('/equalizer'),
                            ),
                            _UtilityIconButton(
                              icon: sleepTimer.active
                                  ? Icons.bedtime_rounded
                                  : Icons.bedtime_outlined,
                              label: sleepTimer.active
                                  ? (sleepTimer.untilEndOfTrack
                                      ? '1 трек'
                                      : '${sleepTimer.remaining.inMinutes}:${(sleepTimer.remaining.inSeconds % 60).toString().padLeft(2, '0')}')
                                  : 'Таймер',
                              active: sleepTimer.active,
                              onTap: () => showSleepTimerSheet(context, ref),
                            ),
                            _UtilityIconButton(
                              icon: Icons.format_quote_rounded,
                              label: 'Цитата',
                              active: _showPlayerNote,
                              onTap: () => setState(
                                () => _showPlayerNote = !_showPlayerNote,
                              ),
                            ),
                            _UtilityIconButton(
                              icon: Icons.palette_rounded,
                              label: 'Вид',
                              onTap: () => context.push('/appearance'),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showSpeedPitchSheet(
    BuildContext context,
    WidgetRef ref,
  ) async {
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (_) => const _SpeedPitchSheet(),
    );
  }

  Future<void> _editPlayerNoteDialog(
    BuildContext context,
    ThemeConfig cfg,
  ) async {
    final ctrl = TextEditingController(text: cfg.playerNote);
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Цитата на экране плеера'),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          minLines: 2,
          maxLines: 5,
          decoration: const InputDecoration(
            hintText: 'Введите надпись или цитату...',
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
                  .read(themeControllerProvider.notifier)
                  .updateConfig(cfg.copyWith(playerNote: ctrl.text.trim()));
              if (ctx.mounted) Navigator.pop(ctx);
              if (mounted) setState(() => _showPlayerNote = true);
            },
            child: const Text('Сохранить'),
          ),
        ],
      ),
    );
  }

  String _formatDuration(Duration d) {
    final totalSec = d.inSeconds.clamp(0, 359999);
    final mins = totalSec ~/ 60;
    final secs = totalSec % 60;
    return '$mins:${secs.toString().padLeft(2, '0')}';
  }
}

class _TopSectionSwitcher extends StatelessWidget {
  const _TopSectionSwitcher({
    required this.selectedIndex,
    required this.queueLabel,
    required this.glass,
    required this.onSelect,
  });

  final int selectedIndex;
  final String queueLabel;
  final bool glass;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final items = [
      (Icons.queue_music_rounded, queueLabel),
      (Icons.music_note_rounded, 'Песня'),
      (Icons.lyrics_rounded, 'Текст'),
    ];

    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHigh
            .withValues(alpha: glass ? 0.45 : 0.78),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.10),
        ),
      ),
      child: Row(
        children: List.generate(items.length, (i) {
          final active = selectedIndex == i;
          final (icon, label) = items[i];
          return Expanded(
            child: InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: () => onSelect(i),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
                decoration: active
                    ? BoxDecoration(
                        color: scheme.primary.withValues(alpha: 0.22),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: scheme.primary.withValues(alpha: 0.45),
                        ),
                      )
                    : null,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      icon,
                      size: 16,
                      color: active ? scheme.primary : scheme.onSurfaceVariant,
                    ),
                    const SizedBox(height: 1),
                    Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                            fontSize: 10.5,
                            fontWeight:
                                active ? FontWeight.w700 : FontWeight.w500,
                            color: active
                                ? scheme.onSurface
                                : scheme.onSurfaceVariant,
                          ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}

class _SongCanvasView extends StatefulWidget {
  const _SongCanvasView({
    required this.track,
    required this.cfg,
    required this.playing,
    required this.hideCover,
    required this.showNote,
    required this.onCloseNote,
    required this.onEditNote,
    required this.onSeekDelta,
    required this.onSkipNext,
    required this.onSkipPrev,
  });

  final Track track;
  final ThemeConfig cfg;
  final bool playing;
  final bool hideCover;
  final bool showNote;
  final VoidCallback onCloseNote;
  final VoidCallback onEditNote;
  final ValueChanged<Duration> onSeekDelta;
  final VoidCallback onSkipNext;
  final VoidCallback onSkipPrev;

  @override
  State<_SongCanvasView> createState() => _SongCanvasViewState();
}

class _SongCanvasViewState extends State<_SongCanvasView> {
  Offset? _lastDoubleTapLocal;
  String? _seekBadgeText;
  bool _seekBadgeForward = true;
  Timer? _badgeTimer;
  double _coverDragX = 0.0;

  @override
  void dispose() {
    _badgeTimer?.cancel();
    super.dispose();
  }

  void _handleDoubleTap(double width) {
    final dx = _lastDoubleTapLocal?.dx ?? (width / 2);
    final isForward = dx >= width * 0.5;
    widget.onSeekDelta(
      isForward ? const Duration(seconds: 10) : const Duration(seconds: -10),
    );
    _badgeTimer?.cancel();
    setState(() {
      _seekBadgeForward = isForward;
      _seekBadgeText = isForward ? '+10 сек' : '−10 сек';
    });
    _badgeTimer = Timer(const Duration(milliseconds: 700), () {
      if (mounted) setState(() => _seekBadgeText = null);
    });
  }

  @override
  Widget build(BuildContext context) {
    final cfg = widget.cfg;
    final scheme = Theme.of(context).colorScheme;
    return LayoutBuilder(
      builder: (context, outerConstraints) {
        return GestureDetector(
          behavior: HitTestBehavior.translucent,
          onDoubleTapDown: (details) =>
              _lastDoubleTapLocal = details.localPosition,
          onDoubleTap: () => _handleDoubleTap(outerConstraints.maxWidth),
          child: Stack(
            alignment: Alignment.center,
            children: [
              if (!widget.hideCover)
                Builder(
                  builder: (context) {
                    final pad =
                        cfg.playerStyle == PlayerStyle.bigCover ? 22.0 : 44.0;
                    final baseArt = (outerConstraints.maxWidth - pad)
                        .clamp(180.0, outerConstraints.maxHeight - 16);

                    Widget coverWidget;
                    if (cfg.playerStyle == PlayerStyle.vinyl) {
                      coverWidget = VinylCoverWidget(
                        track: widget.track,
                        size: baseArt,
                        isPlaying: widget.playing,
                        animationSpeed: cfg.animationSpeed,
                      );
                    } else if (cfg.playerStyle == PlayerStyle.minimal) {
                      coverWidget = CoverArt(
                        track: widget.track,
                        size: baseArt * 0.76,
                        borderRadius: cfg.cornerRadius,
                        shape: cfg.coverShape,
                        elevation: 8,
                        allowVideoFallback: true,
                      );
                    } else {
                      coverWidget = CoverArt(
                        track: widget.track,
                        size: baseArt,
                        borderRadius: cfg.cornerRadius + 4,
                        shape: cfg.coverShape,
                        elevation:
                            cfg.playerStyle == PlayerStyle.bigCover ? 18 : 14,
                        allowVideoFallback: true,
                      );
                    }

                    if (cfg.showVisualizer &&
                        cfg.visualizerStyle == VisualizerStyle.circle) {
                      coverWidget = Padding(
                        padding: const EdgeInsets.all(24),
                        child: VisualizerView(
                          style: VisualizerStyle.circle,
                          child: coverWidget,
                        ),
                      );
                    }

                    if (cfg.swipeCoverToSkip) {
                      coverWidget = GestureDetector(
                        onHorizontalDragUpdate: (details) {
                          setState(() {
                            _coverDragX =
                                (_coverDragX + details.delta.dx).clamp(-68.0, 68.0);
                          });
                        },
                        onHorizontalDragCancel: () {
                          if (_coverDragX != 0) {
                            setState(() => _coverDragX = 0);
                          }
                        },
                        onHorizontalDragEnd: (details) {
                          final vx = details.primaryVelocity ?? 0;
                          final dx = _coverDragX;
                          setState(() => _coverDragX = 0);
                          if (dx < -48 || vx < -320) {
                            widget.onSkipNext();
                          } else if (dx > 48 || vx > 320) {
                            widget.onSkipPrev();
                          }
                        },
                        child: Transform.translate(
                          offset: Offset(_coverDragX, 0),
                          child: coverWidget,
                        ),
                      );
                    }

                    return Center(child: coverWidget);
                  },
                )
              else
                // Clean open canvas so photo/video wallpaper fills the screen
                const SizedBox.expand(),
              if (_seekBadgeText != null)
                Align(
                  alignment: _seekBadgeForward
                      ? const Alignment(0.62, 0.0)
                      : const Alignment(-0.62, 0.0),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.68),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: scheme.primary.withValues(alpha: 0.55),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          _seekBadgeForward
                              ? Icons.forward_10_rounded
                              : Icons.replay_10_rounded,
                          size: 18,
                          color: scheme.primary,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          _seekBadgeText!,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              if (widget.showNote)
                Positioned(
                  left: 20,
                  right: 20,
                  bottom: 12,
                  child: _PlayerNoteOverlay(
                    note: cfg.playerNote,
                    radius: cfg.cornerRadius,
                    glass: cfg.glassPanels,
                    onClose: widget.onCloseNote,
                    onEdit: widget.onEditNote,
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _SpeedPitchSheet extends ConsumerWidget {
  const _SpeedPitchSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final handler = ref.read(audioHandlerProvider);
    final speed = ref.watch(playbackSpeedProvider).value ?? 1.0;
    final pitch = ref.watch(playbackPitchProvider).value ?? 1.0;
    final scheme = Theme.of(context).colorScheme;

    const presets = [
      ('Обычный', 1.0, 1.0),
      ('Slowed', 0.85, 0.85),
      ('Ultra Slowed', 0.75, 0.75),
      ('Sped Up', 1.20, 1.15),
      ('1.25x', 1.25, 1.0),
      ('1.5x', 1.50, 1.0),
    ];

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 22),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Text(
                  'Скорость и тон',
                  style: Theme.of(context)
                      .textTheme
                      .titleLarge
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                const Spacer(),
                TextButton.icon(
                  onPressed: () => handler.setSpeedAndPitch(1.0, 1.0),
                  icon: const Icon(Icons.restore_rounded, size: 18),
                  label: const Text('Сбросить'),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: presets.map((p) {
                final (label, s, pt) = p;
                final selected =
                    (speed - s).abs() < 0.02 && (pitch - pt).abs() < 0.02;
                return ChoiceChip(
                  label: Text(label),
                  selected: selected,
                  onSelected: (_) => handler.setSpeedAndPitch(s, pt),
                );
              }).toList(),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                const Expanded(child: Text('Скорость воспроизведения')),
                Text(
                  '${speed.toStringAsFixed(2)}x',
                  style: TextStyle(
                    color: scheme.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            Slider(
              value: speed.clamp(0.5, 2.0),
              min: 0.5,
              max: 2.0,
              divisions: 30,
              onChanged: (v) => handler.setSpeed(v),
            ),
            Row(
              children: [
                const Expanded(child: Text('Тон (Pitch)')),
                Text(
                  '${pitch.toStringAsFixed(2)}x',
                  style: TextStyle(
                    color: scheme.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            Slider(
              value: pitch.clamp(0.5, 1.5),
              min: 0.5,
              max: 1.5,
              divisions: 20,
              onChanged: (v) => handler.setPitch(v),
            ),
          ],
        ),
      ),
    );
  }
}

class _InlineQueueView extends StatefulWidget {
  const _InlineQueueView({
    required this.queue,
    required this.currentIdx,
    required this.glass,
    required this.onSelectTrack,
  });

  final List<Track> queue;
  final int currentIdx;
  final bool glass;
  final ValueChanged<int> onSelectTrack;

  @override
  State<_InlineQueueView> createState() => _InlineQueueViewState();
}

class _InlineQueueViewState extends State<_InlineQueueView> {
  static const double _itemExtent = 64.0;
  late final ScrollController _scrollCtrl;

  @override
  void initState() {
    super.initState();
    final initialEstimate =
        (widget.currentIdx * _itemExtent - 140.0).clamp(0.0, double.infinity);
    _scrollCtrl = ScrollController(initialScrollOffset: initialEstimate);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scrollToCurrent(animate: false);
    });
  }

  @override
  void didUpdateWidget(covariant _InlineQueueView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.currentIdx != oldWidget.currentIdx ||
        widget.queue.length != oldWidget.queue.length) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _scrollToCurrent(animate: oldWidget.queue.length == widget.queue.length);
      });
    }
  }

  @override
  void dispose() {
    _scrollCtrl.dispose();
    super.dispose();
  }

  void _scrollToCurrent({required bool animate}) {
    if (!mounted || !_scrollCtrl.hasClients || widget.queue.isEmpty) return;
    final viewport = _scrollCtrl.position.viewportDimension;
    final target = (widget.currentIdx * _itemExtent - viewport * 0.34)
        .clamp(0.0, _scrollCtrl.position.maxScrollExtent);
    if (animate) {
      _scrollCtrl.animateTo(
        target,
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOutCubic,
      );
    } else {
      _scrollCtrl.jumpTo(target);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    if (widget.queue.isEmpty) {
      return const Center(child: Text('Очередь пуста'));
    }

    return Container(
      margin: const EdgeInsets.fromLTRB(14, 8, 14, 8),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow
            .withValues(alpha: widget.glass ? 0.56 : 0.88),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 8, 6),
            child: Row(
              children: [
                Text(
                  'Очередь воспроизведения',
                  style: Theme.of(context)
                      .textTheme
                      .titleSmall
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                const Spacer(),
                Text(
                  '${widget.currentIdx + 1} / ${widget.queue.length}',
                  style: Theme.of(context)
                      .textTheme
                      .labelMedium
                      ?.copyWith(color: scheme.onSurfaceVariant),
                ),
                IconButton(
                  icon: const Icon(Icons.my_location_rounded, size: 19),
                  tooltip: 'К текущему треку',
                  visualDensity: VisualDensity.compact,
                  onPressed: () => _scrollToCurrent(animate: true),
                ),
              ],
            ),
          ),
          Divider(height: 1, color: Colors.white.withValues(alpha: 0.08)),
          Expanded(
            child: ListView.builder(
              controller: _scrollCtrl,
              itemExtent: _itemExtent,
              padding: const EdgeInsets.symmetric(vertical: 4),
              itemCount: widget.queue.length,
              itemBuilder: (_, idx) {
                final item = widget.queue[idx];
                final active = idx == widget.currentIdx;
                return ListTile(
                  dense: true,
                  selected: active,
                  selectedTileColor: scheme.primary.withValues(alpha: 0.10),
                  leading: CoverArt(
                    track: item,
                    size: 42,
                    borderRadius: 10,
                  ),
                  title: Text(
                    item.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontWeight: active ? FontWeight.w800 : FontWeight.w500,
                      color: active ? scheme.primary : null,
                    ),
                  ),
                  subtitle: Text(
                    item.artist,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  trailing: active
                      ? Icon(
                          Icons.graphic_eq_rounded,
                          color: scheme.primary,
                          size: 20,
                        )
                      : null,
                  onTap: () => widget.onSelectTrack(idx),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _InlineLyricsView extends ConsumerStatefulWidget {
  const _InlineLyricsView({
    required this.track,
    required this.position,
    required this.duration,
    required this.playing,
    required this.playbackSpeed,
    required this.glass,
  });

  final Track track;
  final Duration position;
  final Duration duration;
  final bool playing;
  final double playbackSpeed;
  final bool glass;

  @override
  ConsumerState<_InlineLyricsView> createState() => _InlineLyricsViewState();
}

class _InlineLyricsViewState extends ConsumerState<_InlineLyricsView> {
  final ScrollController _scrollCtrl = ScrollController();
  List<GlobalKey> _lineKeys = const [];
  LyricsResult? _result;
  bool _loading = true;
  bool _downloading = false;
  bool _showSyncBar = false;
  bool _editButtonVisible = false;
  bool _userScrolling = false;
  bool _isPointerDown = false;
  bool _initialScrollPending = true;
  String? _loadedKey;
  String? _loadedOverride;
  int _lastActiveLine = -1;

  // Smooth speed-aware clock anchor between 200ms just_audio position ticks
  Duration _anchorPos = Duration.zero;
  DateTime _anchorAt = DateTime.now();
  Timer? _syncTicker;
  Timer? _syncSaveDebounce;
  Timer? _editHideTimer;
  Timer? _resumeAutoScrollTimer;

  @override
  void initState() {
    super.initState();
    _anchorPos = widget.position;
    _anchorAt = DateTime.now();
    _load(widget.track);
    _updateTicker();
  }

  @override
  void didUpdateWidget(covariant _InlineLyricsView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.position != oldWidget.position ||
        widget.playing != oldWidget.playing ||
        (widget.playbackSpeed - oldWidget.playbackSpeed).abs() > 0.001) {
      _anchorPos = widget.position;
      _anchorAt = DateTime.now();
    }
    if (widget.track.key != _loadedKey ||
        widget.track.overrideLyrics != _loadedOverride) {
      _load(widget.track);
    }
    _updateTicker();
  }

  @override
  void dispose() {
    _syncTicker?.cancel();
    _syncSaveDebounce?.cancel();
    _editHideTimer?.cancel();
    _resumeAutoScrollTimer?.cancel();
    _scrollCtrl.dispose();
    super.dispose();
  }

  void _rebuildLineKeys(int count) {
    _lineKeys = List<GlobalKey>.generate(count, (_) => GlobalKey());
  }

  void _onLyricsPointerDown() {
    _isPointerDown = true;
    _editHideTimer?.cancel();
    if (!_editButtonVisible) {
      setState(() => _editButtonVisible = true);
    }
  }

  void _onLyricsPointerUp() {
    _isPointerDown = false;
    _editHideTimer?.cancel();
    _editHideTimer = Timer(const Duration(milliseconds: 2400), () {
      if (mounted && !_isPointerDown && _editButtonVisible) {
        setState(() => _editButtonVisible = false);
      }
    });
  }

  void _onUserDragScroll() {
    if (!_userScrolling) {
      setState(() => _userScrolling = true);
    }
    _resumeAutoScrollTimer?.cancel();
    _resumeAutoScrollTimer = Timer(const Duration(seconds: 4), () {
      if (mounted && _userScrolling) {
        setState(() => _userScrolling = false);
        _scrollToLine(_lastActiveLine, animate: true);
      }
    });
  }

  void _updateTicker() {
    final shouldTick = widget.playing && (_result?.parsed.isSynced ?? false);
    if (shouldTick && _syncTicker == null) {
      _syncTicker = Timer.periodic(const Duration(milliseconds: 60), (_) {
        if (mounted) setState(() {});
      });
    } else if (!shouldTick && _syncTicker != null) {
      _syncTicker?.cancel();
      _syncTicker = null;
    }
  }

  Future<void> _persistLyrics(Track track, String rawLyrics) async {
    await ref.read(libraryControllerProvider.notifier).saveTrackOverride(
          trackKey: track.key,
          title: track.overrideTitle,
          artist: track.overrideArtist,
          album: track.overrideAlbum,
          lyrics: rawLyrics,
          keepExistingCoverIfNull: true,
          keepExistingBgIfNull: true,
        );
  }

  Future<void> _load(Track track) async {
    setState(() {
      _loading = true;
      _loadedKey = track.key;
      _loadedOverride = track.overrideLyrics;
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

    // Auto-persist lyrics fetched from LRCLIB so they stay offline permanently
    if (res.source == LyricsSourceKind.lrclib && res.raw.trim().isNotEmpty) {
      _loadedOverride = res.raw;
      unawaited(_persistLyrics(track, res.raw));
      _rebuildLineKeys(res.parsed.lines.length);
      setState(() {
        _result = LyricsResult(
          raw: res.raw,
          parsed: res.parsed,
          source: LyricsSourceKind.manual,
        );
        _loading = false;
      });
    } else {
      _rebuildLineKeys(res.parsed.lines.length);
      setState(() {
        _result = res;
        _loading = false;
      });
    }
    _updateTicker();
  }

  Future<void> _downloadAndSaveFromInternet(Track track) async {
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

      _loadedOverride = fetched.raw;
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
      _updateTicker();

      final scaleNote = (fetched.autoTempoScale - 1.0).abs() >= 0.005
          ? ' • темп ${fetched.autoTempoScale.toStringAsFixed(2)}×'
          : '';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            fetched.isSynced
                ? 'Синхронизированный текст загружен и сохранён$scaleNote'
                : 'Текст загружен и сохранён офлайн',
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _downloading = false);
    }
  }

  void _adjustSync(Track track, {int deltaOffsetMs = 0, double deltaScale = 0.0, bool reset = false}) {
    final current = _result;
    if (current == null || current.raw.trim().isEmpty) return;
    final parsed = current.parsed;
    final nextOffset = reset ? 0 : (parsed.offsetMs + deltaOffsetMs).clamp(-30000, 30000);
    final nextScale = reset
        ? 1.0
        : double.parse((parsed.tempoScale + deltaScale).clamp(0.5, 2.0).toStringAsFixed(3));
    final updatedRaw = LrcParser.withSyncTags(
      current.raw,
      offsetMs: nextOffset,
      tempoScale: nextScale,
    );
    final nextParsed = LrcParser.parse(updatedRaw);
    if (_lineKeys.length != nextParsed.lines.length) {
      _rebuildLineKeys(nextParsed.lines.length);
    }
    _loadedOverride = updatedRaw;
    setState(() {
      _result = LyricsResult(
        raw: updatedRaw,
        parsed: nextParsed,
        source: LyricsSourceKind.manual,
      );
      _lastActiveLine = -1;
    });

    _syncSaveDebounce?.cancel();
    _syncSaveDebounce = Timer(const Duration(milliseconds: 400), () {
      _persistLyrics(track, updatedRaw);
    });
  }

  void _scrollToLine(int idx, {required bool animate}) {
    if (!mounted || idx < 0 || idx >= _lineKeys.length) return;
    final ctx = _lineKeys[idx].currentContext;
    if (ctx == null) return;
    Scrollable.ensureVisible(
      ctx,
      alignment: 0.36,
      duration: animate
          ? LrcParser.scrollDurationForSpeed(widget.playbackSpeed)
          : Duration.zero,
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final lrclibEnabled = ref.watch(lrclibEnabledProvider);
    final parsed = _result?.parsed;
    final effectivePos = LrcParser.effectiveLyricsPosition(
      anchorPosition: _anchorPos,
      elapsedSinceAnchor: DateTime.now().difference(_anchorAt),
      playbackSpeed: widget.playbackSpeed,
      isPlaying: widget.playing,
      duration: widget.duration,
    );
    final activeIdx = (parsed != null && parsed.isSynced)
        ? LrcParser.activeLineIndex(parsed.lines, effectivePos)
        : -1;
    final speedAnimDur = LrcParser.scrollDurationForSpeed(widget.playbackSpeed);
    final hasCustomSync = parsed != null &&
        parsed.isSynced &&
        (parsed.offsetMs != 0 || (parsed.tempoScale - 1.0).abs() >= 0.005);

    if (activeIdx >= 0 && activeIdx != _lastActiveLine) {
      final wasInitial = _initialScrollPending;
      _lastActiveLine = activeIdx;
      _initialScrollPending = false;
      if (!_userScrolling) {
        WidgetsBinding.instance.addPostFrameCallback(
          (_) => _scrollToLine(activeIdx, animate: !wasInitial),
        );
      }
    }

    return Container(
      margin: const EdgeInsets.fromLTRB(14, 8, 14, 8),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow
            .withValues(alpha: widget.glass ? 0.56 : 0.88),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          // Header row: Download online | Title + status | Sync tune + Settings
          Padding(
            padding: const EdgeInsets.fromLTRB(6, 8, 6, 6),
            child: Row(
              children: [
                IconButton(
                  icon: _downloading
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.cloud_download_rounded, size: 22),
                  tooltip: 'Загрузить текст из интернета и сохранить',
                  onPressed: _downloading
                      ? null
                      : () => _downloadAndSaveFromInternet(widget.track),
                ),
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        widget.track.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                      if (!_loading && parsed != null && !parsed.isEmpty)
                        Text(
                          _statusSubtitle(parsed, _result?.source),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                                color: scheme.onSurfaceVariant,
                              ),
                        ),
                    ],
                  ),
                ),
                if (parsed != null && parsed.isSynced)
                  IconButton(
                    icon: Icon(
                      Icons.tune_rounded,
                      size: 21,
                      color: (_showSyncBar || hasCustomSync)
                          ? scheme.primary
                          : null,
                    ),
                    tooltip: 'Синхронизация текста',
                    onPressed: () =>
                        setState(() => _showSyncBar = !_showSyncBar),
                  ),
                IconButton(
                  icon: const Icon(Icons.settings_rounded, size: 22),
                  tooltip: 'Настройки текста',
                  onPressed: () =>
                      _showLyricsSettings(context, widget.track, lrclibEnabled),
                ),
              ],
            ),
          ),
          if (_showSyncBar && parsed != null && parsed.isSynced)
            _LyricsSyncControlBar(
              offsetMs: parsed.offsetMs,
              tempoScale: parsed.tempoScale,
              playbackSpeed: widget.playbackSpeed,
              onAdjustOffset: (delta) =>
                  _adjustSync(widget.track, deltaOffsetMs: delta),
              onAdjustScale: (delta) =>
                  _adjustSync(widget.track, deltaScale: delta),
              onReset: () => _adjustSync(widget.track, reset: true),
            ),
          Divider(height: 1, color: Colors.white.withValues(alpha: 0.10)),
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
                              Text(
                                'В песню не включен текст',
                                textAlign: TextAlign.center,
                                style: Theme.of(context)
                                    .textTheme
                                    .titleMedium
                                    ?.copyWith(
                                      color: scheme.onSurface
                                          .withValues(alpha: 0.9),
                                      fontWeight: FontWeight.w500,
                                    ),
                              ),
                              const SizedBox(height: 18),
                              FilledButton.icon(
                                onPressed: _downloading
                                    ? null
                                    : () => _downloadAndSaveFromInternet(
                                          widget.track,
                                        ),
                                icon: _downloading
                                    ? const SizedBox(
                                        width: 16,
                                        height: 16,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                        ),
                                      )
                                    : const Icon(
                                        Icons.cloud_download_rounded,
                                        size: 19,
                                      ),
                                label: Text(
                                  _downloading
                                      ? 'Загрузка текста...'
                                      : 'Загрузить из интернета',
                                ),
                              ),
                              const SizedBox(height: 10),
                              OutlinedButton(
                                style: OutlinedButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 22,
                                    vertical: 12,
                                  ),
                                  side: BorderSide(
                                    color:
                                        Colors.white.withValues(alpha: 0.35),
                                  ),
                                ),
                                onPressed: () =>
                                    _editLyricsDialog(context, widget.track),
                                child: const Text('Редактировать текст'),
                              ),
                            ],
                          ),
                        ),
                      )
                    : Listener(
                        behavior: HitTestBehavior.translucent,
                        onPointerDown: (_) => _onLyricsPointerDown(),
                        onPointerUp: (_) => _onLyricsPointerUp(),
                        onPointerCancel: (_) => _onLyricsPointerUp(),
                        child: Stack(
                          children: [
                            NotificationListener<UserScrollNotification>(
                              onNotification: (n) {
                                if (parsed.isSynced &&
                                    n.direction != ScrollDirection.idle) {
                                  _onUserDragScroll();
                                }
                                return false;
                              },
                              child: ShaderMask(
                                shaderCallback: (bounds) =>
                                    const LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [
                                    Colors.transparent,
                                    Colors.white,
                                    Colors.white,
                                    Colors.transparent,
                                  ],
                                  stops: [0.0, 0.06, 0.92, 1.0],
                                ).createShader(bounds),
                                blendMode: BlendMode.dstIn,
                                child: SingleChildScrollView(
                                  controller: _scrollCtrl,
                                  padding: const EdgeInsets.fromLTRB(
                                    20,
                                    28,
                                    20,
                                    160,
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: List.generate(
                                      parsed.lines.length,
                                      (idx) {
                                        final line = parsed.lines[idx];
                                        final isActive = idx == activeIdx;
                                        return InkWell(
                                          key: idx < _lineKeys.length
                                              ? _lineKeys[idx]
                                              : null,
                                          borderRadius:
                                              BorderRadius.circular(10),
                                          onTap: line.time == null
                                              ? null
                                              : () {
                                                  _resumeAutoScrollTimer
                                                      ?.cancel();
                                                  if (_userScrolling) {
                                                    setState(
                                                      () =>
                                                          _userScrolling = false,
                                                    );
                                                  }
                                                  ref
                                                      .read(
                                                        audioHandlerProvider,
                                                      )
                                                      .seek(line.time!);
                                                },
                                          child: Padding(
                                            padding: const EdgeInsets.symmetric(
                                              vertical: 9,
                                              horizontal: 6,
                                            ),
                                            child: AnimatedDefaultTextStyle(
                                              duration: speedAnimDur,
                                              curve: Curves.easeOutCubic,
                                              textAlign: TextAlign.center,
                                              style: (Theme.of(context)
                                                          .textTheme
                                                          .titleMedium ??
                                                      const TextStyle(
                                                        fontSize: 16,
                                                      ))
                                                  .copyWith(
                                                height: 1.38,
                                                fontSize: isActive ? 18.5 : 16,
                                                fontWeight: isActive
                                                    ? FontWeight.w800
                                                    : FontWeight.w500,
                                                color: parsed.isSynced
                                                    ? (isActive
                                                        ? scheme.primary
                                                        : scheme.onSurface
                                                            .withValues(
                                                              alpha: 0.45,
                                                            ))
                                                    : scheme.onSurface,
                                              ),
                                              child: Text(
                                                line.text,
                                                textAlign: TextAlign.center,
                                              ),
                                            ),
                                          ),
                                        );
                                      },
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            if (_userScrolling &&
                                parsed.isSynced &&
                                activeIdx >= 0)
                              Positioned(
                                left: 12,
                                bottom: 12,
                                child: FilledButton.tonalIcon(
                                  style: FilledButton.styleFrom(
                                    backgroundColor: scheme.surfaceContainerHigh
                                        .withValues(alpha: 0.85),
                                    visualDensity: VisualDensity.compact,
                                  ),
                                  onPressed: () {
                                    _resumeAutoScrollTimer?.cancel();
                                    setState(() => _userScrolling = false);
                                    _scrollToLine(activeIdx, animate: true);
                                  },
                                  icon: const Icon(
                                    Icons.my_location_rounded,
                                    size: 15,
                                  ),
                                  label: const Text('К текущей'),
                                ),
                              ),
                            Positioned(
                              right: 12,
                              bottom: 12,
                              child: AnimatedOpacity(
                                opacity: _editButtonVisible ? 1.0 : 0.0,
                                duration: Duration(
                                  milliseconds: _editButtonVisible ? 160 : 450,
                                ),
                                curve: Curves.easeOutCubic,
                                child: IgnorePointer(
                                  ignoring: !_editButtonVisible,
                                  child: FilledButton.tonalIcon(
                                    style: FilledButton.styleFrom(
                                      backgroundColor: scheme
                                          .surfaceContainerHigh
                                          .withValues(alpha: 0.78),
                                    ),
                                    onPressed: () => _editLyricsDialog(
                                      context,
                                      widget.track,
                                    ),
                                    icon: const Icon(
                                      Icons.edit_rounded,
                                      size: 16,
                                    ),
                                    label: const Text('Редактировать'),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
          ),
        ],
      ),
    );
  }

  String _statusSubtitle(ParsedLyrics parsed, LyricsSourceKind? source) {
    final parts = <String>[];
    switch (source) {
      case LyricsSourceKind.manual:
        parts.add('Сохранён офлайн');
      case LyricsSourceKind.localLrc:
        parts.add('Локальный .lrc');
      case LyricsSourceKind.embedded:
        parts.add('Тег файла');
      case LyricsSourceKind.lrclib:
        parts.add('LRCLIB');
      case LyricsSourceKind.none || null:
        break;
    }
    if (parsed.isSynced) {
      parts.add('Синхр.');
    }
    if ((widget.playbackSpeed - 1.0).abs() > 0.01) {
      parts.add('${widget.playbackSpeed.toStringAsFixed(2)}×');
    }
    if ((parsed.tempoScale - 1.0).abs() >= 0.005) {
      parts.add('темп ${parsed.tempoScale.toStringAsFixed(2)}×');
    }
    return parts.join(' • ');
  }

  void _showLyricsSettings(
    BuildContext context,
    Track track,
    bool lrclibEnabled,
  ) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) {
        return Consumer(
          builder: (context, ref, _) {
            final online = ref.watch(lrclibEnabledProvider);
            return SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ListTile(
                      leading: const Icon(Icons.cloud_download_rounded),
                      title: const Text('Загрузить текст из интернета'),
                      subtitle: const Text(
                        'Скачивает с LRCLIB и навсегда сохраняет офлайн',
                      ),
                      onTap: () {
                        Navigator.pop(ctx);
                        _downloadAndSaveFromInternet(track);
                      },
                    ),
                    ListTile(
                      leading: const Icon(Icons.edit_note_rounded),
                      title: const Text('Редактировать текст'),
                      onTap: () {
                        Navigator.pop(ctx);
                        _editLyricsDialog(this.context, track);
                      },
                    ),
                    SwitchListTile(
                      secondary: const Icon(Icons.cloud_outlined),
                      title: const Text('Автопоиск текстов (LRCLIB)'),
                      subtitle: const Text(
                        'Найденные тексты автоматически сохраняются в память',
                      ),
                      value: online,
                      onChanged: (v) async {
                        await ref
                            .read(lrclibEnabledProvider.notifier)
                            .setEnabled(v);
                        await _load(track);
                      },
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _editLyricsDialog(BuildContext context, Track track) async {
    final ctrl = TextEditingController(text: _result?.raw ?? '');
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Редактировать текст'),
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

class _LyricsSyncControlBar extends StatelessWidget {
  const _LyricsSyncControlBar({
    required this.offsetMs,
    required this.tempoScale,
    required this.playbackSpeed,
    required this.onAdjustOffset,
    required this.onAdjustScale,
    required this.onReset,
  });

  final int offsetMs;
  final double tempoScale;
  final double playbackSpeed;
  final ValueChanged<int> onAdjustOffset;
  final ValueChanged<double> onAdjustScale;
  final VoidCallback onReset;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    // User-friendly sign: positive delay = lyrics appear later, negative = earlier
    final delaySec = -offsetMs / 1000.0;
    final delayLabel =
        '${delaySec >= 0 ? '+' : ''}${delaySec.toStringAsFixed(2)}с';
    final hasCustom = offsetMs != 0 || (tempoScale - 1.0).abs() >= 0.005;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(12, 6, 12, 8),
      color: scheme.surfaceContainerHighest.withValues(alpha: 0.45),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Text(
                'Сдвиг',
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                      fontWeight: FontWeight.w700,
                    ),
              ),
              const Spacer(),
              _MiniSyncChip(
                label: '−0.5с',
                onTap: () => onAdjustOffset(500),
              ),
              const SizedBox(width: 4),
              _MiniSyncChip(
                label: '−0.25с',
                onTap: () => onAdjustOffset(250),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Text(
                  delayLabel,
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: offsetMs != 0 ? scheme.primary : scheme.onSurface,
                      ),
                ),
              ),
              _MiniSyncChip(
                label: '+0.25с',
                onTap: () => onAdjustOffset(-250),
              ),
              const SizedBox(width: 4),
              _MiniSyncChip(
                label: '+0.5с',
                onTap: () => onAdjustOffset(-500),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Text(
                'Темп текста',
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                      fontWeight: FontWeight.w700,
                    ),
              ),
              const Spacer(),
              _MiniSyncChip(
                label: '−0.05×',
                onTap: () => onAdjustScale(-0.05),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Text(
                  '${tempoScale.toStringAsFixed(2)}×',
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: (tempoScale - 1.0).abs() >= 0.005
                            ? scheme.primary
                            : scheme.onSurface,
                      ),
                ),
              ),
              _MiniSyncChip(
                label: '+0.05×',
                onTap: () => onAdjustScale(0.05),
              ),
              if (hasCustom) ...[
                const SizedBox(width: 6),
                _MiniSyncChip(
                  label: 'Сброс',
                  accent: true,
                  onTap: onReset,
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _MiniSyncChip extends StatelessWidget {
  const _MiniSyncChip({
    required this.label,
    required this.onTap,
    this.accent = false,
  });

  final String label;
  final VoidCallback onTap;
  final bool accent;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: accent
              ? scheme.primary.withValues(alpha: 0.22)
              : scheme.surface.withValues(alpha: 0.65),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: accent
                ? scheme.primary.withValues(alpha: 0.5)
                : Colors.white.withValues(alpha: 0.14),
          ),
        ),
        child: Text(
          label,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                fontWeight: FontWeight.w700,
                color: accent ? scheme.primary : scheme.onSurface,
              ),
        ),
      ),
    );
  }
}

class _PlayPauseButton extends StatelessWidget {
  const _PlayPauseButton({
    required this.playing,
    required this.isCardStyle,
    required this.cornerRadius,
    required this.onPressed,
  });

  final bool playing;
  final bool isCardStyle;
  final double cornerRadius;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = isDark ? Colors.white : scheme.primary;
    final fgColor = isDark ? Colors.black : scheme.onPrimary;

    return Container(
      decoration: BoxDecoration(
        shape: isCardStyle ? BoxShape.rectangle : BoxShape.circle,
        borderRadius: isCardStyle ? BorderRadius.circular(cornerRadius) : null,
        boxShadow: [
          BoxShadow(
            color: scheme.primary.withValues(alpha: 0.32),
            blurRadius: 22,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Material(
        color: bgColor,
        shape: isCardStyle
            ? RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(cornerRadius),
              )
            : const CircleBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onPressed,
          child: SizedBox(
            width: 68,
            height: 68,
            child: Icon(
              playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
              size: 38,
              color: fgColor,
            ),
          ),
        ),
      ),
    );
  }
}

class _BottomControlsDeck extends StatelessWidget {
  const _BottomControlsDeck({
    required this.cfg,
    required this.hasCustomBg,
    required this.isSongTab,
    required this.scheme,
    required this.isDark,
    required this.child,
  });

  final ThemeConfig cfg;
  final bool hasCustomBg;
  final bool isSongTab;
  final ColorScheme scheme;
  final bool isDark;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final useGlassDeck =
        cfg.playerStyle == PlayerStyle.cards || (hasCustomBg && cfg.glassPanels);

    if (!useGlassDeck) {
      return Padding(
        padding: EdgeInsets.only(bottom: isSongTab ? 12 : 10, top: 4),
        child: child,
      );
    }

    final panelBg = (isDark ? Colors.black : scheme.surfaceContainerHigh)
        .withValues(alpha: cfg.glassPanels ? 0.46 : 0.85);
    final radius = cfg.cornerRadius.clamp(14.0, 28.0);

    final inner = Container(
      padding: EdgeInsets.fromLTRB(4, isSongTab ? 14 : 10, 4, 10),
      decoration: BoxDecoration(
        color: panelBg,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.14),
        ),
      ),
      child: child,
    );

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
      child: cfg.glassPanels
          ? ClipRRect(
              borderRadius: BorderRadius.circular(radius),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                child: inner,
              ),
            )
          : inner,
    );
  }
}

class _PlayerNoteOverlay extends StatelessWidget {
  const _PlayerNoteOverlay({
    required this.note,
    required this.radius,
    required this.glass,
    required this.onClose,
    required this.onEdit,
  });

  final String note;
  final double radius;
  final bool glass;
  final VoidCallback onClose;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final hasText = note.trim().isNotEmpty;

    final card = Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 10, 12),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHigh
            .withValues(alpha: glass ? 0.72 : 0.94),
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.32),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          Icon(Icons.format_quote_rounded, color: scheme.primary),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              hasText
                  ? note
                  : 'Цитата не задана. Нажмите карандаш, чтобы добавить текст.',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: hasText
                        ? scheme.onSurface
                        : scheme.onSurfaceVariant,
                  ),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.edit_rounded, size: 19),
            tooltip: 'Редактировать',
            onPressed: onEdit,
          ),
          IconButton(
            icon: const Icon(Icons.close_rounded, size: 19),
            tooltip: 'Скрыть',
            onPressed: onClose,
          ),
        ],
      ),
    );

    if (!glass) return card;
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
        child: card,
      ),
    );
  }
}

class _UtilityIconButton extends StatelessWidget {
  const _UtilityIconButton({
    required this.icon,
    required this.label,
    required this.onTap,
    this.active = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = active ? scheme.primary : scheme.onSurfaceVariant;
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 22, color: color),
            const SizedBox(height: 3),
            Text(
              label,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: color,
                    fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}
