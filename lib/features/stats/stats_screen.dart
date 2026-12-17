import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import '../../core/providers.dart';
import '../../data/db/app_database.dart';
import '../../data/models/track.dart';
import '../../theme/theme_controller.dart';
import '../../widgets/blurred_background.dart';
import '../../widgets/cover_art.dart';
import '../library/library_controller.dart';

class StatsScreen extends ConsumerStatefulWidget {
  const StatsScreen({super.key});

  @override
  ConsumerState<StatsScreen> createState() => _StatsScreenState();
}

class _StatsScreenState extends ConsumerState<StatsScreen> {
  List<DbPlayHistoryData> _history = const [];
  bool _loadingHistory = true;

  @override
  void initState() {
    super.initState();
    _loadHistory();
  }

  Future<void> _loadHistory() async {
    try {
      final rows =
          await ref.read(libraryRepositoryProvider).loadPlayHistory(limit: 50);
      if (mounted) {
        setState(() {
          _history = rows;
          _loadingHistory = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loadingHistory = false);
    }
  }

  Future<void> _confirmReset() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Сбросить статистику?'),
        content: const Text(
          'История прослушиваний и счётчики воспроизведений будут очищены. Избранные треки и плейлисты сохранятся.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Отмена'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Сбросить'),
          ),
        ],
      ),
    );
    if (ok == true) {
      await ref.read(libraryControllerProvider.notifier).clearListeningStats();
      await _loadHistory();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Статистика очищена')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final lib = ref.watch(libraryControllerProvider);
    final cfg = ref.watch(themeControllerProvider).config;
    final scheme = Theme.of(context).colorScheme;
    final allTracks = lib.allTracks;
    final byKey = {for (final t in allTracks) t.key: t};

    final totalPlays = allTracks.fold<int>(0, (sum, t) => sum + t.playCount);
    final favoritesCount = allTracks.where((t) => t.favorite).length;
    final uniquePlayed = allTracks.where((t) => t.playCount > 0).length;

    // Combine real tracked listen time with duration estimate for legacy plays
    final totalListenMs = allTracks.fold<int>(0, (sum, t) {
      if (t.totalListenMs > 0) return sum + t.totalListenMs;
      if (t.playCount > 0) return sum + (t.playCount * t.durationMs);
      return sum;
    });

    final topTracks = allTracks.where((t) => t.playCount > 0).toList()
      ..sort((a, b) {
        final c = b.playCount.compareTo(a.playCount);
        if (c != 0) return c;
        return b.totalListenMs.compareTo(a.totalListenMs);
      });
    final top10Tracks = topTracks.take(10).toList();

    final artistStats = <String, _ArtistAgg>{};
    for (final t in allTracks) {
      if (t.playCount <= 0) continue;
      final listenMs =
          t.totalListenMs > 0 ? t.totalListenMs : t.playCount * t.durationMs;
      final prev = artistStats[t.artist];
      artistStats[t.artist] = _ArtistAgg(
        name: t.artist,
        plays: (prev?.plays ?? 0) + t.playCount,
        listenMs: (prev?.listenMs ?? 0) + listenMs,
        sampleTrack: prev?.sampleTrack ?? t,
      );
    }
    final topArtists = artistStats.values.toList()
      ..sort((a, b) => b.plays.compareTo(a.plays));
    final top8Artists = topArtists.take(8).toList();
    final maxArtistPlays = top8Artists.isEmpty ? 1 : top8Artists.first.plays;

    final cardColor = scheme.surfaceContainerHigh
        .withValues(alpha: cfg.glassPanels ? 0.54 : 0.88);

    return AmbientBackdrop(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          title: const Text(
            'Статистика',
            style: TextStyle(fontWeight: FontWeight.w800),
          ),
          actions: [
            if (totalPlays > 0 || _history.isNotEmpty)
              IconButton(
                icon: const Icon(Icons.delete_outline_rounded),
                tooltip: 'Сбросить статистику',
                onPressed: _confirmReset,
              ),
          ],
        ),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 36),
          children: [
            // Hero summary card
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(cfg.cornerRadius + 4),
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    scheme.primary.withValues(alpha: 0.28),
                    scheme.secondary.withValues(alpha: 0.16),
                    cardColor,
                  ],
                ),
                border: Border.all(
                  color: scheme.primary.withValues(alpha: 0.30),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.insights_rounded, color: scheme.primary),
                      const SizedBox(width: 8),
                      Text(
                        'Твои итоги (офлайн)',
                        style: Theme.of(context).textTheme.labelLarge?.copyWith(
                              color: scheme.primary,
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    _formatDurationLong(Duration(milliseconds: totalListenMs)),
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                          fontWeight: FontWeight.w900,
                        ),
                  ),
                  Text(
                    'общее время прослушивания',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: _StatPill(
                          label: 'Запусков',
                          value: '$totalPlays',
                          icon: Icons.play_arrow_rounded,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _StatPill(
                          label: 'Треков',
                          value: '$uniquePlayed',
                          icon: Icons.library_music_rounded,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _StatPill(
                          label: 'Лайков',
                          value: '$favoritesCount',
                          icon: Icons.favorite_rounded,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 22),
            _SectionHeader(
              icon: Icons.emoji_events_rounded,
              title: 'Топ треков',
              trailing: top10Tracks.isEmpty ? null : 'Топ ${top10Tracks.length}',
            ),
            const SizedBox(height: 8),
            if (top10Tracks.isEmpty)
              _EmptyStatsCard(
                color: cardColor,
                radius: cfg.cornerRadius,
                text: 'Послушай несколько треков — здесь появится твой личный чарт',
              )
            else
              Container(
                decoration: BoxDecoration(
                  color: cardColor,
                  borderRadius: BorderRadius.circular(cfg.cornerRadius),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.08),
                  ),
                ),
                child: Column(
                  children: List.generate(top10Tracks.length, (i) {
                    final track = top10Tracks[i];
                    final rankColor = switch (i) {
                      0 => const Color(0xFFFFD54F),
                      1 => const Color(0xFFCFD8DC),
                      2 => const Color(0xFFFFAB91),
                      _ => scheme.onSurfaceVariant,
                    };
                    final listenMs = track.totalListenMs > 0
                        ? track.totalListenMs
                        : track.playCount * track.durationMs;
                    return ListTile(
                      onTap: () {
                        ref
                            .read(audioHandlerProvider)
                            .playQueue(top10Tracks, initialIndex: i);
                        context.push('/player');
                      },
                      leading: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          SizedBox(
                            width: 24,
                            child: Text(
                              '#${i + 1}',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                color: rankColor,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          CoverArt(track: track, size: 44, borderRadius: 10),
                        ],
                      ),
                      title: Text(
                        track.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      subtitle: Text(
                        track.artist,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      trailing: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            '${track.playCount}×',
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              color: scheme.primary,
                            ),
                          ),
                          Text(
                            _formatDurationShort(
                              Duration(milliseconds: listenMs),
                            ),
                            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                                  color: scheme.onSurfaceVariant,
                                ),
                          ),
                        ],
                      ),
                    );
                  }),
                ),
              ),

            const SizedBox(height: 22),
            _SectionHeader(
              icon: Icons.person_rounded,
              title: 'Топ исполнителей',
            ),
            const SizedBox(height: 8),
            if (top8Artists.isEmpty)
              _EmptyStatsCard(
                color: cardColor,
                radius: cfg.cornerRadius,
                text: 'Пока нет данных по исполнителям',
              )
            else
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: cardColor,
                  borderRadius: BorderRadius.circular(cfg.cornerRadius),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.08),
                  ),
                ),
                child: Column(
                  children: top8Artists.map((a) {
                    final frac = (a.plays / maxArtistPlays).clamp(0.08, 1.0);
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 7),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  a.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                '${a.plays} раз • ${_formatDurationShort(Duration(milliseconds: a.listenMs))}',
                                style: Theme.of(context)
                                    .textTheme
                                    .labelSmall
                                    ?.copyWith(color: scheme.onSurfaceVariant),
                              ),
                            ],
                          ),
                          const SizedBox(height: 5),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(6),
                            child: LinearProgressIndicator(
                              value: frac,
                              minHeight: 7,
                              backgroundColor:
                                  scheme.onSurface.withValues(alpha: 0.08),
                            ),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ),
              ),

            const SizedBox(height: 22),
            _SectionHeader(
              icon: Icons.history_rounded,
              title: 'История прослушиваний',
            ),
            const SizedBox(height: 8),
            if (_loadingHistory)
              const Padding(
                padding: EdgeInsets.all(20),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_history.isEmpty)
              _EmptyStatsCard(
                color: cardColor,
                radius: cfg.cornerRadius,
                text: 'История прослушиваний пока пуста',
              )
            else
              Container(
                decoration: BoxDecoration(
                  color: cardColor,
                  borderRadius: BorderRadius.circular(cfg.cornerRadius),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.08),
                  ),
                ),
                child: Column(
                  children: _history.take(25).map((entry) {
                    final track = byKey[entry.trackKey];
                    if (track == null) return const SizedBox.shrink();
                    return ListTile(
                      dense: true,
                      onTap: () {
                        ref.read(audioHandlerProvider).playQueue(
                              [track],
                              initialIndex: 0,
                            );
                        context.push('/player');
                      },
                      leading: CoverArt(track: track, size: 40, borderRadius: 8),
                      title: Text(
                        track.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      subtitle: Text(
                        track.artist,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      trailing: Text(
                        _formatRelative(entry.playedAt),
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                      ),
                    );
                  }).toList(),
                ),
              ),
          ],
        ),
      ),
    );
  }

  String _formatDurationLong(Duration d) {
    final hours = d.inHours;
    final mins = d.inMinutes % 60;
    if (hours > 0) return '$hours ч $mins мин';
    if (mins > 0) return '$mins мин';
    return '${d.inSeconds} сек';
  }

  String _formatDurationShort(Duration d) {
    if (d.inHours > 0) return '${d.inHours}ч ${d.inMinutes % 60}м';
    if (d.inMinutes > 0) return '${d.inMinutes} мин';
    return '${d.inSeconds} сек';
  }

  String _formatRelative(int epochMs) {
    final dt = DateTime.fromMillisecondsSinceEpoch(epochMs);
    final diff = DateTime.now().difference(dt);
    if (diff.inMinutes < 1) return 'сейчас';
    if (diff.inMinutes < 60) return '${diff.inMinutes} мин назад';
    if (diff.inHours < 24) return '${diff.inHours} ч назад';
    final dd = dt.day.toString().padLeft(2, '0');
    final mm = dt.month.toString().padLeft(2, '0');
    final hh = dt.hour.toString().padLeft(2, '0');
    final mi = dt.minute.toString().padLeft(2, '0');
    return '$dd.$mm $hh:$mi';
  }
}

class _ArtistAgg {
  const _ArtistAgg({
    required this.name,
    required this.plays,
    required this.listenMs,
    required this.sampleTrack,
  });

  final String name;
  final int plays;
  final int listenMs;
  final Track sampleTrack;
}

class _StatPill extends StatelessWidget {
  const _StatPill({
    required this.label,
    required this.value,
    required this.icon,
  });

  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: BoxDecoration(
        color: scheme.surface.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 16, color: scheme.primary),
          const SizedBox(height: 4),
          Text(
            value,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
          ),
          Text(
            label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
          ),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({
    required this.icon,
    required this.title,
    this.trailing,
  });

  final IconData icon;
  final String title;
  final String? trailing;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Row(
      children: [
        Icon(icon, size: 19, color: scheme.primary),
        const SizedBox(width: 8),
        Text(
          title,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
              ),
        ),
        const Spacer(),
        if (trailing != null)
          Text(
            trailing!,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
          ),
      ],
    );
  }
}

class _EmptyStatsCard extends StatelessWidget {
  const _EmptyStatsCard({
    required this.color,
    required this.radius,
    required this.text,
  });

  final Color color;
  final double radius;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
      ),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
      ),
    );
  }
}
