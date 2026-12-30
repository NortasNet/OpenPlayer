import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:permission_handler/permission_handler.dart';
import '../../audio/sleep_timer.dart';
import '../../core/providers.dart';
import '../../data/models/track.dart';
import '../../theme/theme_config.dart';
import '../../theme/theme_controller.dart';
import '../../widgets/blurred_background.dart';
import '../../widgets/cover_art.dart';
import '../downloads/download_controller.dart';
import '../edit/edit_track_sheet.dart';
import '../player/mini_player.dart';
import '../playlists/add_to_playlist_sheet.dart';
import '../playlists/playlist_detail_screen.dart';
import '../playlists/playlists_tab.dart';
import '../settings/backup_sheet.dart';
import '../settings/library_filter_sheet.dart';
import 'library_controller.dart';

Route<T> instantRoute<T>(Widget page) {
  return PageRouteBuilder<T>(
    pageBuilder: (_, _, _) => page,
    transitionDuration: Duration.zero,
    reverseTransitionDuration: Duration.zero,
  );
}

class LibraryScreen extends ConsumerStatefulWidget {
  const LibraryScreen({super.key});

  @override
  ConsumerState<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends ConsumerState<LibraryScreen>
    with SingleTickerProviderStateMixin {
  static const _appChannel = MethodChannel('openplayer/app');
  late final TabController _tabController;
  final TextEditingController _searchController = TextEditingController();
  bool _searching = false;
  final Set<String> _selectedKeys = {};
  int _tabIndex = 0;

  bool get _selectionMode => _selectedKeys.isNotEmpty;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 5, vsync: this);
    _tabController.addListener(() {
      if (_tabController.index != _tabIndex) {
        setState(() => _tabIndex = _tabController.index);
      }
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _toggleSelect(String key) {
    setState(() {
      if (!_selectedKeys.add(key)) {
        _selectedKeys.remove(key);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final lib = ref.watch(libraryControllerProvider);
    final ctrl = ref.read(libraryControllerProvider.notifier);
    final cfg = ref.watch(themeControllerProvider).config;
    final scheme = Theme.of(context).colorScheme;
    final useBottomNav = cfg.nav == NavStyle.bottomBar;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        if (_selectionMode) {
          setState(_selectedKeys.clear);
          return;
        }
        if (_searching) {
          setState(() {
            _searching = false;
            _searchController.clear();
            ctrl.setSearchQuery('');
          });
          return;
        }
        // Minimize app to background instead of destroying Activity & stopping playback
        _appChannel.invokeMethod('moveToBack').catchError((_) {});
      },
      child: AmbientBackdrop(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: _selectionMode
            ? AppBar(
                backgroundColor: Colors.transparent,
                leading: IconButton(
                  icon: const Icon(Icons.close_rounded),
                  onPressed: () => setState(_selectedKeys.clear),
                ),
                title: Text('Выбрано: ${_selectedKeys.length}'),
                actions: [
                  IconButton(
                    icon: const Icon(Icons.select_all_rounded),
                    tooltip: 'Выбрать все',
                    onPressed: () {
                      setState(() {
                        _selectedKeys
                          ..clear()
                          ..addAll(lib.filteredTracks.map((t) => t.key));
                      });
                    },
                  ),
                  IconButton(
                    icon: const Icon(Icons.edit_rounded),
                    tooltip: 'Редактировать выбранные',
                    onPressed: () {
                      final picked = lib.tracks
                          .where((t) => _selectedKeys.contains(t.key))
                          .toList();
                      setState(_selectedKeys.clear);
                      showBatchEditSheet(context, picked);
                    },
                  ),
                  IconButton(
                    icon: const Icon(Icons.playlist_add_rounded),
                    tooltip: 'Добавить в плейлист',
                    onPressed: () {
                      final keys = _selectedKeys.toList();
                      setState(_selectedKeys.clear);
                      showAddToPlaylistSheet(context, keys);
                    },
                  ),
                ],
              )
            : AppBar(
                backgroundColor: Colors.transparent,
                titleSpacing: 12,
                title: _searching
                    ? Container(
                        height: 40,
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        decoration: BoxDecoration(
                          color: scheme.surfaceContainerHigh
                              .withValues(alpha: 0.72),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: TextField(
                          controller: _searchController,
                          autofocus: true,
                          decoration: const InputDecoration(
                            hintText: 'Треки, артисты, альбомы...',
                            border: InputBorder.none,
                            isDense: true,
                          ),
                          onChanged: ctrl.setSearchQuery,
                        ),
                      )
                    : Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 30,
                            height: 30,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: LinearGradient(
                                colors: [scheme.primary, scheme.secondary],
                              ),
                            ),
                            child: Icon(
                              Icons.graphic_eq_rounded,
                              size: 18,
                              color: scheme.onPrimary,
                            ),
                          ),
                          const SizedBox(width: 9),
                          const Flexible(
                            child: Text(
                              'OpenPlayer',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 19,
                              ),
                            ),
                          ),
                        ],
                      ),
                actions: [
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    icon: Icon(
                      _searching ? Icons.close_rounded : Icons.search_rounded,
                    ),
                    tooltip: 'Поиск',
                    onPressed: () {
                      setState(() {
                        _searching = !_searching;
                        if (!_searching) {
                          _searchController.clear();
                          ctrl.setSearchQuery('');
                        }
                      });
                    },
                  ),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    icon: Badge(
                      isLabelVisible:
                          ref.watch(downloadControllerProvider).activeCount > 0,
                      label: Text(
                        '${ref.watch(downloadControllerProvider).activeCount}',
                      ),
                      child: const Icon(Icons.cloud_download_outlined),
                    ),
                    tooltip: 'Загрузка музыки',
                    onPressed: () => context.push('/downloads'),
                  ),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    icon: const Icon(Icons.palette_rounded),
                    tooltip: 'Внешний вид',
                    onPressed: () => context.push('/appearance'),
                  ),
                  PopupMenuButton<String>(
                    padding: EdgeInsets.zero,
                    icon: const Icon(Icons.more_vert_rounded),
                    onSelected: (v) {
                      switch (v) {
                        case 'downloads':
                          context.push('/downloads');
                        case 'stats':
                          context.push('/stats');
                        case 'filter':
                          showLibraryFilterSheet(context);
                        case 'eq':
                          context.push('/equalizer');
                        case 'timer':
                          showSleepTimerSheet(context, ref);
                        case 'backup':
                          showBackupRestoreSheet(context);
                        case 'rescan':
                          ctrl.scanLibrary();
                      }
                    },
                    itemBuilder: (_) => [
                      const PopupMenuItem(
                        value: 'downloads',
                        child: ListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          leading: Icon(Icons.cloud_download_outlined),
                          title: Text('Загрузка музыки'),
                        ),
                      ),
                      const PopupMenuItem(
                        value: 'stats',
                        child: ListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          leading: Icon(Icons.insights_rounded),
                          title: Text('Статистика'),
                        ),
                      ),
                      PopupMenuItem(
                        value: 'filter',
                        child: ListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          leading: Icon(
                            (lib.minDurationSec > 0 ||
                                    lib.blacklistedFolders.isNotEmpty)
                                ? Icons.filter_alt_rounded
                                : Icons.filter_alt_outlined,
                          ),
                          title: const Text('Фильтр аудио и папок'),
                        ),
                      ),
                      const PopupMenuItem(
                        value: 'eq',
                        child: ListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          leading: Icon(Icons.equalizer_rounded),
                          title: Text('Эквалайзер и Crossfade'),
                        ),
                      ),
                      PopupMenuItem(
                        value: 'timer',
                        child: ListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          leading: Icon(
                            ref.watch(sleepTimerProvider).active
                                ? Icons.bedtime_rounded
                                : Icons.bedtime_outlined,
                          ),
                          title: const Text('Таймер сна'),
                        ),
                      ),
                      const PopupMenuItem(
                        value: 'backup',
                        child: ListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          leading: Icon(Icons.backup_rounded),
                          title: Text('Резервная копия'),
                        ),
                      ),
                      const PopupMenuItem(
                        value: 'rescan',
                        child: ListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          leading: Icon(Icons.refresh_rounded),
                          title: Text('Пересканировать музыку'),
                        ),
                      ),
                    ],
                  ),
                ],
                bottom: useBottomNav
                    ? null
                    : TabBar(
                        controller: _tabController,
                        isScrollable: true,
                        tabAlignment: TabAlignment.start,
                        dividerColor: Colors.transparent,
                        indicatorSize: TabBarIndicatorSize.tab,
                        indicator: BoxDecoration(
                          color: scheme.primary.withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: scheme.primary.withValues(alpha: 0.40),
                          ),
                        ),
                        labelColor: scheme.onSurface,
                        unselectedLabelColor: scheme.onSurfaceVariant,
                        labelStyle: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 13.5,
                        ),
                        padding: const EdgeInsets.fromLTRB(12, 0, 12, 6),
                        tabs: const [
                          Tab(height: 34, text: 'Треки'),
                          Tab(height: 34, text: 'Альбомы'),
                          Tab(height: 34, text: 'Артисты'),
                          Tab(height: 34, text: 'Папки'),
                          Tab(height: 34, text: 'Плейлисты'),
                        ],
                      ),
              ),
        body: Column(
          children: [
            Expanded(
              child: !lib.permissionGranted && !lib.loading
                  ? _PermissionScreen(
                      permanentlyDenied: lib.permissionPermanentlyDenied,
                      onRequest: ctrl.requestPermissionsAndScan,
                    )
                  : lib.loading && lib.tracks.isEmpty
                      ? const Center(child: CircularProgressIndicator())
                      : lib.error != null && lib.tracks.isEmpty
                          ? Center(
                              child: Padding(
                                padding: const EdgeInsets.all(24),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(lib.error!,
                                        textAlign: TextAlign.center),
                                    const SizedBox(height: 12),
                                    FilledButton(
                                      onPressed: () => ctrl.scanLibrary(),
                                      child: const Text('Повторить'),
                                    ),
                                  ],
                                ),
                              ),
                            )
                          : TabBarView(
                              controller: _tabController,
                              children: [
                                _TracksTab(
                                  tracks: lib.filteredTracks,
                                  allTracks: lib.tracks,
                                  selectedKeys: _selectedKeys,
                                  onToggleSelect: _toggleSelect,
                                  onRefresh: ctrl.scanLibrary,
                                ),
                                _AlbumsGridTab(tracks: lib.filteredTracks),
                                _GroupedTab(
                                  tracks: lib.filteredTracks,
                                  groupBy: (t) => t.artist,
                                  circleCover: true,
                                  emptyText: 'Исполнители не найдены',
                                ),
                                _GroupedTab(
                                  tracks: lib.filteredTracks,
                                  groupBy: (t) => t.folderName,
                                  subtitleBuilder: (groupTracks) =>
                                      groupTracks.first.folder,
                                  emptyText: 'Папки не найдены',
                                ),
                                const PlaylistsTab(),
                              ],
                            ),
            ),
            const MiniPlayer(),
          ],
        ),
        bottomNavigationBar: useBottomNav
            ? NavigationBar(
                backgroundColor: cfg.glassPanels
                    ? scheme.surfaceContainer.withValues(alpha: 0.72)
                    : scheme.surfaceContainer,
                selectedIndex: _tabIndex,
                onDestinationSelected: (idx) {
                  _tabController.animateTo(idx);
                  setState(() => _tabIndex = idx);
                },
                destinations: const [
                  NavigationDestination(
                    icon: Icon(Icons.music_note_rounded),
                    label: 'Треки',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.album_rounded),
                    label: 'Альбомы',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.person_rounded),
                    label: 'Артисты',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.folder_rounded),
                    label: 'Папки',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.queue_music_rounded),
                    label: 'Плейлисты',
                  ),
                ],
              )
            : null,
      ),
    ),
    );
  }
}

PopupMenuItem<TrackSortOrder> _buildSortItem(
  TrackSortOrder order,
  String label,
  LibraryState lib,
) {
  final active = lib.sortOrder == order;
  return PopupMenuItem(
    value: order,
    child: Row(
      children: [
        Expanded(child: Text(label)),
        if (active)
          Icon(
            lib.sortAscending
                ? Icons.arrow_upward_rounded
                : Icons.arrow_downward_rounded,
            size: 18,
          ),
      ],
    ),
  );
}

class _PermissionScreen extends StatelessWidget {
  const _PermissionScreen({
    required this.permanentlyDenied,
    required this.onRequest,
  });

  final bool permanentlyDenied;
  final VoidCallback onRequest;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.library_music_rounded, size: 72, color: scheme.primary),
            const SizedBox(height: 16),
            Text(
              'Доступ к вашей музыке',
              style: Theme.of(context)
                  .textTheme
                  .titleLarge
                  ?.copyWith(fontWeight: FontWeight.w700),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              'OpenPlayer работает полностью офлайн и без рекламы. Разрешите доступ к аудиофайлам, чтобы найти треки на устройстве.',
              style: Theme.of(context)
                  .textTheme
                  .bodyMedium
                  ?.copyWith(color: scheme.onSurfaceVariant),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: permanentlyDenied ? openAppSettings : onRequest,
              icon: const Icon(Icons.lock_open_rounded),
              label: Text(
                permanentlyDenied ? 'Открыть настройки' : 'Дать доступ',
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TracksTab extends ConsumerStatefulWidget {
  const _TracksTab({
    required this.tracks,
    required this.allTracks,
    required this.selectedKeys,
    required this.onToggleSelect,
    required this.onRefresh,
  });

  final List<Track> tracks;
  final List<Track> allTracks;
  final Set<String> selectedKeys;
  final void Function(String key) onToggleSelect;
  final Future<void> Function() onRefresh;

  @override
  ConsumerState<_TracksTab> createState() => _TracksTabState();
}

class _TracksTabState extends ConsumerState<_TracksTab> {
  final ScrollController _scrollController = ScrollController();

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.tracks.isEmpty) {
      return RefreshIndicator(
        onRefresh: widget.onRefresh,
        child: ListView(
          children: const [
            SizedBox(height: 140),
            Center(child: Text('Треки не найдены')),
          ],
        ),
      );
    }

    final currentTrack = ref.watch(currentTrackProvider).value;
    final handler = ref.read(audioHandlerProvider);
    final scheme = Theme.of(context).colorScheme;
    final cfg = ref.watch(themeControllerProvider).config;
    final selectionActive = widget.selectedKeys.isNotEmpty;

    return RefreshIndicator(
      onRefresh: widget.onRefresh,
      child: Scrollbar(
        controller: _scrollController,
        interactive: true,
        thickness: 6,
        radius: const Radius.circular(8),
        child: ListView.builder(
          controller: _scrollController,
          padding: const EdgeInsets.only(bottom: 16),
          itemCount: widget.tracks.length + 1,
          itemBuilder: (context, index) {
            if (index == 0) {
              final favCount =
                  widget.allTracks.where((t) => t.favorite).length;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    height: 92,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.fromLTRB(14, 10, 14, 4),
                      children: [
                        _CollectionCard(
                          icon: Icons.auto_awesome_rounded,
                          color: scheme.primary,
                          title: 'Моя волна',
                          subtitle: 'Случайный микс',
                          glass: cfg.glassPanels,
                          onTap: () {
                            if (widget.allTracks.isEmpty) return;
                            final shuffled = List<Track>.from(widget.allTracks)
                              ..shuffle();
                            handler.playQueue(shuffled, initialIndex: 0);
                          },
                        ),
                        const SizedBox(width: 10),
                        _CollectionCard(
                          icon: Icons.favorite_rounded,
                          color: const Color(0xFFF43F5E),
                          title: 'Мне нравится',
                          subtitle: '$favCount треков',
                          glass: cfg.glassPanels,
                          onTap: () => Navigator.push(
                            context,
                            instantRoute<void>(
                              SmartPlaylistDetailScreen(
                                title: 'Избранное',
                                icon: Icons.favorite_rounded,
                                accentColor: const Color(0xFFF43F5E),
                                filter: (all) =>
                                    all.where((t) => t.favorite).toList(),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        _CollectionCard(
                          icon: Icons.local_fire_department_rounded,
                          color: const Color(0xFFF59E0B),
                          title: 'Топ треки',
                          subtitle: 'Часто слушаю',
                          glass: cfg.glassPanels,
                          onTap: () => Navigator.push(
                            context,
                            instantRoute<void>(
                              SmartPlaylistDetailScreen(
                                title: 'Часто слушаю',
                                icon: Icons.local_fire_department_rounded,
                                accentColor: const Color(0xFFF59E0B),
                                filter: (all) {
                                  final list = all
                                      .where((t) => t.playCount > 0)
                                      .toList()
                                    ..sort((a, b) =>
                                        b.playCount.compareTo(a.playCount));
                                  return list;
                                },
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        _CollectionCard(
                          icon: Icons.new_releases_rounded,
                          color: const Color(0xFF38BDF8),
                          title: 'Недавние',
                          subtitle: 'Новые файлы',
                          glass: cfg.glassPanels,
                          onTap: () => Navigator.push(
                            context,
                            instantRoute<void>(
                              SmartPlaylistDetailScreen(
                                title: 'Недавно добавлено',
                                icon: Icons.new_releases_rounded,
                                accentColor: const Color(0xFF38BDF8),
                                filter: (all) {
                                  final list = List<Track>.from(all)
                                    ..sort((a, b) =>
                                        b.dateAdded.compareTo(a.dateAdded));
                                  return list.take(50).toList();
                                },
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 10, 12, 4),
                    child: Row(
                      children: [
                        Text(
                          'Все треки · ${widget.tracks.length}',
                          style: Theme.of(context)
                              .textTheme
                              .titleSmall
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                        const Spacer(),
                        PopupMenuButton<TrackSortOrder>(
                          icon: const Icon(Icons.sort_rounded, size: 22),
                          tooltip: 'Сортировка',
                          onSelected: ref
                              .read(libraryControllerProvider.notifier)
                              .setSortOrder,
                          itemBuilder: (_) {
                            final lib = ref.read(libraryControllerProvider);
                            return [
                              _buildSortItem(
                                TrackSortOrder.title,
                                'По названию',
                                lib,
                              ),
                              _buildSortItem(
                                TrackSortOrder.dateAdded,
                                'По дате добавления',
                                lib,
                              ),
                              _buildSortItem(
                                TrackSortOrder.duration,
                                'По длительности',
                                lib,
                              ),
                              _buildSortItem(
                                TrackSortOrder.playCount,
                                'По частоте',
                                lib,
                              ),
                            ];
                          },
                        ),
                        const SizedBox(width: 2),
                        FilledButton.tonalIcon(
                          style: FilledButton.styleFrom(
                            backgroundColor: cfg.glassPanels
                                ? scheme.primary.withValues(alpha: 0.18)
                                : null,
                          ),
                          onPressed: () {
                            handler.playQueue(widget.tracks, initialIndex: 0);
                          },
                          icon: const Icon(Icons.play_arrow_rounded, size: 18),
                          label: const Text('Играть все'),
                        ),
                      ],
                    ),
                  ),
                ],
              );
            }
            final trackIdx = index - 1;
            final track = widget.tracks[trackIdx];
            final isPlayingTrack = currentTrack?.key == track.key;
            final selected = widget.selectedKeys.contains(track.key);
            return TrackListTile(
              track: track,
              isCurrent: isPlayingTrack,
              selected: selected,
              selectionMode: selectionActive,
              onTap: () {
                if (selectionActive) {
                  widget.onToggleSelect(track.key);
                } else {
                  handler.playQueue(widget.tracks, initialIndex: trackIdx);
                }
              },
              onLongPress: () => widget.onToggleSelect(track.key),
            );
          },
        ),
      ),
    );
  }
}

class _CollectionCard extends StatelessWidget {
  const _CollectionCard({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.glass,
    required this.onTap,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final bool glass;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: onTap,
      child: Container(
        width: 148,
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              color.withValues(alpha: glass ? 0.22 : 0.30),
              scheme.surfaceContainerHigh.withValues(alpha: glass ? 0.62 : 0.92),
            ],
          ),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: color.withValues(alpha: 0.28),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Container(
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.22),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon, size: 17, color: color),
                ),
                const Spacer(),
                Icon(
                  Icons.chevron_right_rounded,
                  size: 16,
                  color: scheme.onSurfaceVariant,
                ),
              ],
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                ),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class TrackListTile extends ConsumerWidget {
  const TrackListTile({
    super.key,
    required this.track,
    required this.isCurrent,
    required this.onTap,
    this.selected = false,
    this.selectionMode = false,
    this.onLongPress,
  });

  final Track track;
  final bool isCurrent;
  final bool selected;
  final bool selectionMode;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    final cfg = ref.watch(themeControllerProvider).config;
    final dur = track.duration;
    final durText =
        '${dur.inMinutes}:${(dur.inSeconds % 60).toString().padLeft(2, '0')}';

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
      decoration: BoxDecoration(
        color: selected
            ? scheme.primary.withValues(alpha: 0.18)
            : (isCurrent
                ? scheme.primary.withValues(alpha: 0.10)
                : (cfg.glassPanels
                    ? scheme.surfaceContainer.withValues(alpha: 0.34)
                    : Colors.transparent)),
        borderRadius: BorderRadius.circular((cfg.cornerRadius * 0.85).clamp(8, 22)),
      ),
      child: ListTile(
        leading: selectionMode
            ? Checkbox(value: selected, onChanged: (_) => onTap())
            : CoverArt(
                track: track,
                size: 50,
                borderRadius: (cfg.cornerRadius * 0.65).clamp(4, 22),
                shape: cfg.coverShape,
              ),
        title: Text(
          track.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontWeight: isCurrent ? FontWeight.w700 : FontWeight.w500,
            color: isCurrent ? scheme.primary : null,
          ),
        ),
        subtitle: Text(
          '${track.artist} • $durText',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(color: scheme.onSurfaceVariant),
        ),
        trailing: selectionMode
            ? null
            : Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (isCurrent)
                    Padding(
                      padding: const EdgeInsets.only(right: 4),
                      child:
                          Icon(Icons.graphic_eq_rounded, color: scheme.primary),
                    ),
                  PopupMenuButton<String>(
                    icon: const Icon(Icons.more_vert_rounded, size: 20),
                    onSelected: (action) async {
                      switch (action) {
                        case 'edit':
                          await showEditTrackSheet(context, track);
                        case 'track_bg':
                          await showTrackWallpaperSheet(context, track);
                        case 'fav':
                          await ref
                              .read(libraryControllerProvider.notifier)
                              .toggleFavorite(track.key);
                        case 'playlist':
                          await showAddToPlaylistSheet(context, [track.key]);
                        case 'info':
                          _showInfoDialog(context, track);
                      }
                    },
                    itemBuilder: (_) => [
                      const PopupMenuItem(
                        value: 'edit',
                        child: Text('Редактировать теги'),
                      ),
                      const PopupMenuItem(
                        value: 'track_bg',
                        child: Text('Обои для трека'),
                      ),
                      PopupMenuItem(
                        value: 'fav',
                        child: Text(
                          track.favorite
                              ? 'Убрать из избранного'
                              : 'В избранное',
                        ),
                      ),
                      const PopupMenuItem(
                        value: 'playlist',
                        child: Text('Добавить в плейлист'),
                      ),
                      const PopupMenuItem(
                        value: 'info',
                        child: Text('Сведения о файле'),
                      ),
                    ],
                  ),
                ],
              ),
        onTap: onTap,
        onLongPress: onLongPress,
      ),
    );
  }

  void _showInfoDialog(BuildContext context, Track t) {
    final mb = (t.size / (1024 * 1024)).toStringAsFixed(2);
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(t.title),
        content: SelectableText(
          'Исполнитель: ${t.artist}\n'
          'Альбом: ${t.album}\n'
          'Формат: ${t.mime}\n'
          'Размер: $mb МБ\n'
          'Прослушиваний: ${t.playCount}\n'
          'Путь: ${t.path}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Закрыть'),
          ),
        ],
      ),
    );
  }
}

class _AlbumsGridTab extends ConsumerWidget {
  const _AlbumsGridTab({required this.tracks});

  final List<Track> tracks;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (tracks.isEmpty) {
      return const Center(child: Text('Альбомы не найдены'));
    }
    final cfg = ref.watch(themeControllerProvider).config;
    final scheme = Theme.of(context).colorScheme;
    final grouped = <String, List<Track>>{};
    for (final t in tracks) {
      grouped.putIfAbsent(t.album, () => []).add(t);
    }
    final keys = grouped.keys.toList()
      ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));

    return GridView.builder(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 20),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        childAspectRatio: 0.78,
      ),
      itemCount: keys.length,
      itemBuilder: (context, idx) {
        final name = keys[idx];
        final items = grouped[name]!;
        return InkWell(
          borderRadius: BorderRadius.circular(cfg.cornerRadius),
          onTap: () => Navigator.of(context).push(
            instantRoute<void>(
              _GroupDetailScreen(title: name, tracks: items),
            ),
          ),
          child: Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: cfg.glassPanels
                  ? scheme.surfaceContainerHigh.withValues(alpha: 0.45)
                  : scheme.surfaceContainer,
              borderRadius: BorderRadius.circular(cfg.cornerRadius),
              border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: LayoutBuilder(
                    builder: (_, box) => Center(
                      child: CoverArt(
                        track: items.first,
                        size: box.maxWidth,
                        borderRadius: (cfg.cornerRadius * 0.75).clamp(6, 22),
                        shape: cfg.coverShape,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                Text(
                  '${items.first.artist} • ${items.length} тр.',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _GroupedTab extends ConsumerWidget {
  const _GroupedTab({
    required this.tracks,
    required this.groupBy,
    required this.emptyText,
    this.subtitleBuilder,
    this.circleCover = false,
  });

  final List<Track> tracks;
  final String Function(Track) groupBy;
  final String Function(List<Track>)? subtitleBuilder;
  final String emptyText;
  final bool circleCover;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (tracks.isEmpty) {
      return Center(child: Text(emptyText));
    }

    final cfg = ref.watch(themeControllerProvider).config;
    final scheme = Theme.of(context).colorScheme;
    final grouped = <String, List<Track>>{};
    for (final t in tracks) {
      final key = groupBy(t);
      grouped.putIfAbsent(key, () => []).add(t);
    }
    final keys = grouped.keys.toList()
      ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));

    return ListView.builder(
      padding: const EdgeInsets.only(top: 6, bottom: 16),
      itemCount: keys.length,
      itemBuilder: (context, idx) {
        final name = keys[idx];
        final items = grouped[name]!;
        final subtitle = subtitleBuilder?.call(items) ?? '${items.length} треков';
        return Container(
          margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
          decoration: BoxDecoration(
            color: cfg.glassPanels
                ? scheme.surfaceContainer.withValues(alpha: 0.36)
                : Colors.transparent,
            borderRadius:
                BorderRadius.circular((cfg.cornerRadius * 0.85).clamp(8, 22)),
          ),
          child: ListTile(
            leading: CoverArt(
              track: items.first,
              size: 48,
              borderRadius: 12,
              shape: circleCover ? CoverShape.circle : cfg.coverShape,
            ),
            title: Text(
              name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            subtitle: Text(
              subtitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            trailing: Text(
              '${items.length}',
              style: Theme.of(context).textTheme.labelMedium,
            ),
            onTap: () {
              Navigator.of(context).push(
                instantRoute<void>(
                  _GroupDetailScreen(
                    title: name,
                    tracks: items,
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }
}

class _GroupDetailScreen extends ConsumerWidget {
  const _GroupDetailScreen({
    required this.title,
    required this.tracks,
  });

  final String title;
  final List<Track> tracks;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentTrack = ref.watch(currentTrackProvider).value;
    final handler = ref.read(audioHandlerProvider);

    return AmbientBackdrop(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          title: Text(title),
          actions: [
            IconButton(
              icon: const Icon(Icons.play_arrow_rounded),
              tooltip: 'Играть все',
              onPressed: () => handler.playQueue(tracks, initialIndex: 0),
            ),
          ],
        ),
        body: Column(
          children: [
            Expanded(
              child: ListView.builder(
                itemCount: tracks.length,
                itemBuilder: (context, idx) {
                  final track = tracks[idx];
                  return TrackListTile(
                    track: track,
                    isCurrent: currentTrack?.key == track.key,
                    onTap: () => handler.playQueue(tracks, initialIndex: idx),
                  );
                },
              ),
            ),
            const MiniPlayer(),
          ],
        ),
      ),
    );
  }
}
