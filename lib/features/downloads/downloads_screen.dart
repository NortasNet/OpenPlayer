import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import '../../core/providers.dart';
import '../../widgets/blurred_background.dart';
import '../library/library_controller.dart';
import '../library/library_screen.dart';
import '../player/mini_player.dart';
import 'download_controller.dart';
import 'models/download_models.dart';
import 'sources/direct_url_source.dart';
import 'sources/internet_archive_source.dart';
import 'sources/jamendo_source.dart';
import 'sources/podcast_source.dart';

class DownloadsScreen extends ConsumerStatefulWidget {
  const DownloadsScreen({super.key});

  @override
  ConsumerState<DownloadsScreen> createState() => _DownloadsScreenState();
}

class _DownloadsScreenState extends ConsumerState<DownloadsScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  late final DownloadController _downloadCtrl;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _downloadCtrl = ref.read(downloadControllerProvider.notifier);
  }

  @override
  void dispose() {
    _downloadCtrl.stopPreview();
    _tabController.dispose();
    super.dispose();
  }

  void _openPodcastFeed(PodcastFeed feed) {
    Navigator.of(context).push(
      instantRoute(_PodcastEpisodesScreen(initialFeed: feed)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final dlState = ref.watch(downloadControllerProvider);
    final activeCount = dlState.activeCount;
    final scheme = Theme.of(context).colorScheme;

    return AmbientBackdrop(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          title: const Text('Загрузка музыки'),
          bottom: TabBar(
            controller: _tabController,
            isScrollable: false,
            labelPadding: const EdgeInsets.symmetric(horizontal: 4),
            tabs: [
              const Tab(
                icon: Icon(Icons.library_music_rounded, size: 20),
                text: 'Каталог',
              ),
              const Tab(
                icon: Icon(Icons.podcasts_rounded, size: 20),
                text: 'Подкасты',
              ),
              const Tab(
                icon: Icon(Icons.link_rounded, size: 20),
                text: 'Ссылка',
              ),
              Tab(
                icon: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    const Icon(Icons.download_rounded, size: 20),
                    if (activeCount > 0)
                      Positioned(
                        right: -10,
                        top: -5,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 5,
                            vertical: 1,
                          ),
                          decoration: BoxDecoration(
                            color: scheme.primary,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            '$activeCount',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              color: scheme.onPrimary,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                text: 'Загрузки',
              ),
            ],
          ),
        ),
        body: Column(
          children: [
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [
                  _CatalogTab(
                    onSwitchToDownloads: () => _tabController.animateTo(3),
                  ),
                  _PodcastsTab(onOpenFeed: _openPodcastFeed),
                  _DirectUrlTab(
                    onOpenPodcastUrl: (url) => _openPodcastFeed(
                      PodcastFeed(feedUrl: url, title: 'Подкаст', author: ''),
                    ),
                    onDownloadStarted: () => _tabController.animateTo(3),
                  ),
                  const _DownloadsQueueTab(),
                ],
              ),
            ),
            const MiniPlayer(),
          ],
        ),
      ),
    );
  }
}

enum _CatalogProvider { internetArchive, jamendo }

class _CatalogTab extends ConsumerStatefulWidget {
  const _CatalogTab({required this.onSwitchToDownloads});
  final VoidCallback onSwitchToDownloads;

  @override
  ConsumerState<_CatalogTab> createState() => _CatalogTabState();
}

class _CatalogTabState extends ConsumerState<_CatalogTab>
    with AutomaticKeepAliveClientMixin {
  final TextEditingController _searchCtrl = TextEditingController();
  _CatalogProvider _provider = _CatalogProvider.internetArchive;
  ArchiveCategory _archiveCategory = ArchiveCategory.allMusic;

  bool _loading = false;
  String? _error;
  List<RemoteRelease> _archiveReleases = const [];
  List<RemoteAudioItem> _jamendoTracks = const [];

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    Future.microtask(_runSearch);
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _runSearch() async {
    if (!mounted) return;
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      if (_provider == _CatalogProvider.internetArchive) {
        final results = await InternetArchiveSource.search(
          _searchCtrl.text,
          category: _archiveCategory,
        );
        if (!mounted) return;
        setState(() {
          _archiveReleases = results;
          _loading = false;
        });
      } else {
        final cid = ref.read(downloadControllerProvider).jamendoClientId;
        if (cid.trim().isEmpty) {
          setState(() {
            _jamendoTracks = const [];
            _loading = false;
          });
          return;
        }
        final results = await JamendoSource.searchTracks(
          clientId: cid,
          query: _searchCtrl.text,
        );
        if (!mounted) return;
        setState(() {
          _jamendoTracks = results;
          _loading = false;
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString().replaceFirst('Exception: ', '');
        _loading = false;
      });
    }
  }

  Future<void> _editJamendoClientId() async {
    final current = ref.read(downloadControllerProvider).jamendoClientId;
    final ctrl = TextEditingController(text: current);
    final saved = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Jamendo Client ID'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Для поиска треков Creative Commons на Jamendo требуется бесплатный Client ID с сайта devportal.jamendo.com.',
              style: TextStyle(fontSize: 13),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: ctrl,
              autofocus: true,
              decoration: const InputDecoration(
                labelText: 'Client ID',
                hintText: 'Например: 56d30c95',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Отмена'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(ctrl.text.trim()),
            child: const Text('Сохранить'),
          ),
        ],
      ),
    );
    ctrl.dispose();
    if (saved != null) {
      await ref
          .read(downloadControllerProvider.notifier)
          .setJamendoClientId(saved);
      if (mounted && _provider == _CatalogProvider.jamendo) {
        _runSearch();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final scheme = Theme.of(context).colorScheme;
    final dlState = ref.watch(downloadControllerProvider);

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
          child: Row(
            children: [
              Expanded(
                child: SegmentedButton<_CatalogProvider>(
                  showSelectedIcon: false,
                  segments: const [
                    ButtonSegment(
                      value: _CatalogProvider.internetArchive,
                      label: Text('Internet Archive'),
                    ),
                    ButtonSegment(
                      value: _CatalogProvider.jamendo,
                      label: Text('Jamendo CC'),
                    ),
                  ],
                  selected: {_provider},
                  onSelectionChanged: (sel) {
                    setState(() => _provider = sel.first);
                    _runSearch();
                  },
                ),
              ),
              if (_provider == _CatalogProvider.jamendo) ...[
                const SizedBox(width: 8),
                IconButton(
                  tooltip: 'Настроить Jamendo Client ID',
                  icon: const Icon(Icons.key_rounded),
                  onPressed: _editJamendoClientId,
                ),
              ],
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          child: TextField(
            controller: _searchCtrl,
            textInputAction: TextInputAction.search,
            onSubmitted: (_) => _runSearch(),
            decoration: InputDecoration(
              hintText: _provider == _CatalogProvider.internetArchive
                  ? 'Поиск релизов (lo-fi, synthwave, Bach...)'
                  : 'Поиск треков Jamendo CC...',
              prefixIcon: const Icon(Icons.search_rounded),
              suffixIcon: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (_searchCtrl.text.isNotEmpty)
                    IconButton(
                      icon: const Icon(Icons.clear_rounded),
                      onPressed: () {
                        _searchCtrl.clear();
                        setState(() {});
                        _runSearch();
                      },
                    ),
                  IconButton(
                    icon: const Icon(Icons.arrow_forward_rounded),
                    onPressed: _runSearch,
                  ),
                ],
              ),
              filled: true,
              fillColor: scheme.surfaceContainerHigh.withValues(alpha: 0.65),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide.none,
              ),
              contentPadding: const EdgeInsets.symmetric(vertical: 12),
            ),
            onChanged: (_) => setState(() {}),
          ),
        ),
        if (_provider == _CatalogProvider.internetArchive)
          SizedBox(
            height: 44,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: ArchiveCategory.values.map((cat) {
                final selected = cat == _archiveCategory;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(cat.label),
                    selected: selected,
                    onSelected: (_) {
                      setState(() => _archiveCategory = cat);
                      _runSearch();
                    },
                  ),
                );
              }).toList(),
            ),
          ),
        const SizedBox(height: 4),
        Expanded(
          child: _buildBody(context, scheme, dlState),
        ),
      ],
    );
  }

  Widget _buildBody(
    BuildContext context,
    ColorScheme scheme,
    DownloadsState dlState,
  ) {
    if (_provider == _CatalogProvider.jamendo &&
        dlState.jamendoClientId.trim().isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: scheme.surfaceContainerHigh.withValues(alpha: 0.68),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.music_note_rounded, size: 42, color: scheme.primary),
                const SizedBox(height: 12),
                const Text(
                  'Подключение Jamendo CC',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                Text(
                  'Jamendo предоставляет десятки тысяч бесплатных Creative Commons треков. Для работы API укажите ваш бесплатный Client ID с devportal.jamendo.com.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: _editJamendoClientId,
                  icon: const Icon(Icons.key_rounded),
                  label: const Text('Указать Client ID'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_error != null) {
      return _ErrorState(
        message: _error!,
        onRetry: _runSearch,
      );
    }

    if (_provider == _CatalogProvider.internetArchive) {
      if (_archiveReleases.isEmpty) {
        return const Center(
          child: Text('Ничего не найдено. Попробуйте другой запрос.'),
        );
      }
      return ListView.builder(
        padding: const EdgeInsets.fromLTRB(12, 4, 12, 20),
        itemCount: _archiveReleases.length,
        itemBuilder: (context, idx) {
          final release = _archiveReleases[idx];
          return Card(
            color: scheme.surfaceContainerHigh.withValues(alpha: 0.58),
            elevation: 0,
            margin: const EdgeInsets.symmetric(vertical: 4),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
            child: ListTile(
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              leading: _RemoteCoverThumb(
                url: release.coverUrl,
                fallbackIcon: Icons.album_rounded,
              ),
              title: Text(
                release.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              subtitle: Text(
                '${release.artist}${release.downloads > 0 ? ' • ${_formatCount(release.downloads)} скач.' : ''}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () {
                Navigator.of(context).push(
                  instantRoute(_ArchiveReleaseScreen(release: release)),
                );
              },
            ),
          );
        },
      );
    }

    if (_jamendoTracks.isEmpty) {
      return const Center(
        child: Text('Треки не найдены. Попробуйте другой запрос.'),
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 20),
      itemCount: _jamendoTracks.length,
      itemBuilder: (context, idx) {
        return _RemoteTrackTile(item: _jamendoTracks[idx]);
      },
    );
  }
}

class _ArchiveReleaseScreen extends ConsumerStatefulWidget {
  const _ArchiveReleaseScreen({required this.release});
  final RemoteRelease release;

  @override
  ConsumerState<_ArchiveReleaseScreen> createState() =>
      _ArchiveReleaseScreenState();
}

class _ArchiveReleaseScreenState extends ConsumerState<_ArchiveReleaseScreen> {
  bool _loading = true;
  String? _error;
  List<RemoteAudioItem> _tracks = const [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final list = await InternetArchiveSource.loadReleaseTracks(widget.release);
      if (!mounted) return;
      setState(() {
        _tracks = list;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString().replaceFirst('Exception: ', '');
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return AmbientBackdrop(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          title: Text(
            widget.release.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          actions: [
            if (_tracks.isNotEmpty)
              TextButton.icon(
                onPressed: () {
                  ref
                      .read(downloadControllerProvider.notifier)
                      .enqueueAll(_tracks);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        'Добавлено в загрузки: ${_tracks.length} трек(ов)',
                      ),
                    ),
                  );
                },
                icon: const Icon(Icons.download_for_offline_rounded),
                label: const Text('Все'),
              ),
          ],
        ),
        body: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: scheme.surfaceContainerHigh.withValues(alpha: 0.62),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Row(
                  children: [
                    _RemoteCoverThumb(
                      url: widget.release.coverUrl,
                      size: 68,
                      fallbackIcon: Icons.album_rounded,
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.release.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 15,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            widget.release.artist,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(color: scheme.onSurfaceVariant),
                          ),
                          if (_tracks.isNotEmpty) ...[
                            const SizedBox(height: 4),
                            Text(
                              'Треков: ${_tracks.length}',
                              style: TextStyle(
                                fontSize: 12,
                                color: scheme.primary,
                                fontWeight: FontWeight.w600,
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
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : _error != null
                      ? _ErrorState(message: _error!, onRetry: _load)
                      : _tracks.isEmpty
                          ? const Center(
                              child: Text(
                                'В этом релизе нет поддерживаемых аудиофайлов',
                              ),
                            )
                          : ListView.builder(
                              padding: const EdgeInsets.fromLTRB(12, 0, 12, 20),
                              itemCount: _tracks.length,
                              itemBuilder: (context, idx) =>
                                  _RemoteTrackTile(item: _tracks[idx]),
                            ),
            ),
            const MiniPlayer(),
          ],
        ),
      ),
    );
  }
}

class _PodcastsTab extends ConsumerStatefulWidget {
  const _PodcastsTab({required this.onOpenFeed});
  final ValueChanged<PodcastFeed> onOpenFeed;

  @override
  ConsumerState<_PodcastsTab> createState() => _PodcastsTabState();
}

class _PodcastsTabState extends ConsumerState<_PodcastsTab>
    with AutomaticKeepAliveClientMixin {
  final TextEditingController _searchCtrl = TextEditingController();
  bool _loading = false;
  String? _error;
  List<PodcastFeed> _results = const [];

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    Future.microtask(_search);
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _search() async {
    if (!mounted) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final list = await PodcastSource.searchPodcasts(_searchCtrl.text);
      if (!mounted) return;
      setState(() {
        _results = list;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString().replaceFirst('Exception: ', '');
        _loading = false;
      });
    }
  }

  Future<void> _showAddRssDialog() async {
    final ctrl = TextEditingController();
    final rssUrl = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Добавить RSS-подкаст'),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          keyboardType: TextInputType.url,
          decoration: const InputDecoration(
            labelText: 'URL RSS / Atom ленты',
            hintText: 'https://example.com/podcast.rss',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Отмена'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(ctrl.text.trim()),
            child: const Text('Открыть'),
          ),
        ],
      ),
    );
    ctrl.dispose();
    if (rssUrl != null && rssUrl.isNotEmpty) {
      if (DirectUrlSource.parseValidHttpUri(rssUrl) == null) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Введите корректную http/https ссылку')),
        );
        return;
      }
      widget.onOpenFeed(
        PodcastFeed(feedUrl: rssUrl, title: 'RSS-подкаст', author: ''),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final scheme = Theme.of(context).colorScheme;
    final subs = ref.watch(downloadControllerProvider).subscriptions;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _searchCtrl,
                  textInputAction: TextInputAction.search,
                  onSubmitted: (_) => _search(),
                  decoration: InputDecoration(
                    hintText: 'Поиск подкастов...',
                    prefixIcon: const Icon(Icons.search_rounded),
                    suffixIcon: IconButton(
                      icon: const Icon(Icons.arrow_forward_rounded),
                      onPressed: _search,
                    ),
                    filled: true,
                    fillColor:
                        scheme.surfaceContainerHigh.withValues(alpha: 0.65),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide.none,
                    ),
                    contentPadding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              IconButton.filledTonal(
                tooltip: 'Добавить по RSS-ссылке',
                onPressed: _showAddRssDialog,
                icon: const Icon(Icons.rss_feed_rounded),
              ),
            ],
          ),
        ),
        if (subs.isNotEmpty) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 2, 16, 6),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Мои подписки (${subs.length})',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: scheme.primary,
                ),
              ),
            ),
          ),
          SizedBox(
            height: 112,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              itemCount: subs.length,
              itemBuilder: (context, idx) {
                final pod = subs[idx];
                return InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: () => widget.onOpenFeed(pod),
                  child: Container(
                    width: 88,
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    child: Column(
                      children: [
                        _RemoteCoverThumb(
                          url: pod.coverUrl,
                          size: 68,
                          fallbackIcon: Icons.podcasts_rounded,
                        ),
                        const SizedBox(height: 6),
                        Text(
                          pod.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
        Expanded(
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : _error != null
                  ? _ErrorState(message: _error!, onRetry: _search)
                  : _results.isEmpty
                      ? const Center(child: Text('Подкасты не найдены'))
                      : ListView.builder(
                          padding: const EdgeInsets.fromLTRB(12, 4, 12, 20),
                          itemCount: _results.length,
                          itemBuilder: (context, idx) {
                            final pod = _results[idx];
                            final isSub = ref
                                .watch(downloadControllerProvider)
                                .isSubscribed(pod.feedUrl);
                            return Card(
                              color: scheme.surfaceContainerHigh
                                  .withValues(alpha: 0.58),
                              elevation: 0,
                              margin: const EdgeInsets.symmetric(vertical: 4),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: ListTile(
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 4,
                                ),
                                leading: _RemoteCoverThumb(
                                  url: pod.coverUrl,
                                  fallbackIcon: Icons.podcasts_rounded,
                                ),
                                title: Text(
                                  pod.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                subtitle: Text(
                                  pod.author.isNotEmpty
                                      ? pod.author
                                      : pod.feedUrl,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    if (isSub)
                                      Icon(
                                        Icons.bookmark_rounded,
                                        size: 18,
                                        color: scheme.primary,
                                      ),
                                    const Icon(Icons.chevron_right_rounded),
                                  ],
                                ),
                                onTap: () => widget.onOpenFeed(pod),
                              ),
                            );
                          },
                        ),
        ),
      ],
    );
  }
}

class _PodcastEpisodesScreen extends ConsumerStatefulWidget {
  const _PodcastEpisodesScreen({required this.initialFeed});
  final PodcastFeed initialFeed;

  @override
  ConsumerState<_PodcastEpisodesScreen> createState() =>
      _PodcastEpisodesScreenState();
}

class _PodcastEpisodesScreenState
    extends ConsumerState<_PodcastEpisodesScreen> {
  late PodcastFeed _feed;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _feed = widget.initialFeed;
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final parsed = await PodcastSource.fetchFeed(_feed.feedUrl);
      if (!mounted) return;
      setState(() {
        _feed = parsed.copyWith(
          coverUrl: parsed.coverUrl ?? _feed.coverUrl,
          author: parsed.author.isNotEmpty ? parsed.author : _feed.author,
        );
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString().replaceFirst('Exception: ', '');
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isSub = ref
        .watch(downloadControllerProvider)
        .isSubscribed(_feed.feedUrl);

    return AmbientBackdrop(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          title: Text(
            _feed.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          actions: [
            IconButton(
              tooltip: isSub ? 'Убрать из подписок' : 'Подписаться',
              icon: Icon(
                isSub
                    ? Icons.bookmark_rounded
                    : Icons.bookmark_add_outlined,
                color: isSub ? scheme.primary : null,
              ),
              onPressed: () {
                ref
                    .read(downloadControllerProvider.notifier)
                    .toggleSubscription(_feed);
              },
            ),
          ],
        ),
        body: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: scheme.surfaceContainerHigh.withValues(alpha: 0.62),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Row(
                  children: [
                    _RemoteCoverThumb(
                      url: _feed.coverUrl,
                      size: 68,
                      fallbackIcon: Icons.podcasts_rounded,
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _feed.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 15,
                            ),
                          ),
                          if (_feed.author.isNotEmpty) ...[
                            const SizedBox(height: 3),
                            Text(
                              _feed.author,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(color: scheme.onSurfaceVariant),
                            ),
                          ],
                          if (_feed.episodes.isNotEmpty) ...[
                            const SizedBox(height: 4),
                            Text(
                              'Выпусков: ${_feed.episodes.length}',
                              style: TextStyle(
                                fontSize: 12,
                                color: scheme.primary,
                                fontWeight: FontWeight.w600,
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
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : _error != null
                      ? _ErrorState(message: _error!, onRetry: _load)
                      : _feed.episodes.isEmpty
                          ? const Center(
                              child: Text('В RSS-ленте не найдено аудиовыпусков'),
                            )
                          : ListView.builder(
                              padding: const EdgeInsets.fromLTRB(12, 0, 12, 20),
                              itemCount: _feed.episodes.length,
                              itemBuilder: (context, idx) =>
                                  _RemoteTrackTile(item: _feed.episodes[idx]),
                            ),
            ),
            const MiniPlayer(),
          ],
        ),
      ),
    );
  }
}

class _DirectUrlTab extends ConsumerStatefulWidget {
  const _DirectUrlTab({
    required this.onOpenPodcastUrl,
    required this.onDownloadStarted,
  });

  final ValueChanged<String> onOpenPodcastUrl;
  final VoidCallback onDownloadStarted;

  @override
  ConsumerState<_DirectUrlTab> createState() => _DirectUrlTabState();
}

class _DirectUrlTabState extends ConsumerState<_DirectUrlTab>
    with AutomaticKeepAliveClientMixin {
  final TextEditingController _urlCtrl = TextEditingController();
  final TextEditingController _titleCtrl = TextEditingController();
  final TextEditingController _artistCtrl = TextEditingController();

  bool _probing = false;
  UrlProbeResult? _probe;

  @override
  bool get wantKeepAlive => true;

  @override
  void dispose() {
    _urlCtrl.dispose();
    _titleCtrl.dispose();
    _artistCtrl.dispose();
    super.dispose();
  }

  Future<void> _pasteClipboard() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final text = data?.text?.trim() ?? '';
    if (text.isNotEmpty) {
      _urlCtrl.text = text;
      setState(() => _probe = null);
    }
  }

  Future<UrlProbeResult?> _runProbe() async {
    final raw = _urlCtrl.text.trim();
    if (raw.isEmpty) return null;
    setState(() {
      _probing = true;
      _probe = null;
    });
    final res = await DirectUrlSource.probeUrl(raw);
    if (!mounted) return null;
    if (res.kind == UrlProbeKind.audio &&
        _titleCtrl.text.trim().isEmpty &&
        res.suggestedTitle.isNotEmpty) {
      _titleCtrl.text = res.suggestedTitle;
    }
    setState(() {
      _probing = false;
      _probe = res;
    });
    return res;
  }

  Future<void> _downloadDirect() async {
    final probe = _probe ?? await _runProbe();
    if (!mounted || probe == null) return;

    if (probe.kind == UrlProbeKind.podcastFeed) {
      widget.onOpenPodcastUrl(probe.resolvedUrl);
      return;
    }
    if (probe.kind != UrlProbeKind.audio) return;

    final title = _titleCtrl.text.trim().isNotEmpty
        ? _titleCtrl.text.trim()
        : (probe.suggestedTitle.isNotEmpty
            ? probe.suggestedTitle
            : 'Аудио по ссылке');
    final artist = _artistCtrl.text.trim().isNotEmpty
        ? _artistCtrl.text.trim()
        : 'Загружено в OpenPlayer';
    final ext = DirectUrlSource.extFromMimeOrUrl(
      probe.fileName,
      probe.mimeType,
    );

    final item = RemoteAudioItem(
      id: 'url:${probe.resolvedUrl.hashCode}',
      title: title,
      artist: artist,
      album: 'OpenPlayer',
      audioUrl: probe.resolvedUrl,
      fileSizeBytes: probe.contentLength,
      mimeType: probe.mimeType,
      suggestedFileName: _titleCtrl.text.trim().isNotEmpty
          ? DirectUrlSource.sanitizeFileName(
              _artistCtrl.text.trim().isNotEmpty
                  ? '${_artistCtrl.text.trim()} - $title'
                  : title,
              fallbackExt: ext,
            )
          : probe.fileName,
      source: DownloadSourceKind.directUrl,
    );

    await ref.read(downloadControllerProvider.notifier).enqueue(item);
    if (!mounted) return;
    _urlCtrl.clear();
    _titleCtrl.clear();
    _artistCtrl.clear();
    setState(() => _probe = null);
    widget.onDownloadStarted();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final scheme = Theme.of(context).colorScheme;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: scheme.surfaceContainerHigh.withValues(alpha: 0.65),
            borderRadius: BorderRadius.circular(18),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.link_rounded, color: scheme.primary),
                  const SizedBox(width: 8),
                  const Text(
                    'Прямая ссылка на аудио или RSS',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                'Поддерживаются прямые ссылки на .mp3, .flac, .m4a, .aac, .ogg, .opus, .wav, а также RSS-ленты подкастов. Файлы сохраняются в Music/OpenPlayer/ и сразу появляются в медиатеке.',
                style: TextStyle(fontSize: 12.5, color: scheme.onSurfaceVariant),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _urlCtrl,
                keyboardType: TextInputType.url,
                onChanged: (_) {
                  if (_probe != null) setState(() => _probe = null);
                },
                decoration: InputDecoration(
                  labelText: 'URL файла или RSS-подкаста',
                  hintText: 'https://example.com/track.mp3',
                  border: const OutlineInputBorder(),
                  suffixIcon: IconButton(
                    tooltip: 'Вставить из буфера',
                    icon: const Icon(Icons.content_paste_rounded),
                    onPressed: _pasteClipboard,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _titleCtrl,
                decoration: const InputDecoration(
                  labelText: 'Название трека (необязательно)',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _artistCtrl,
                decoration: const InputDecoration(
                  labelText: 'Исполнитель (необязательно)',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _probing ? null : _runProbe,
                      icon: _probing
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.fact_check_outlined),
                      label: const Text('Проверить'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: _probing ? null : _downloadDirect,
                      icon: const Icon(Icons.download_rounded),
                      label: const Text('Скачать'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        if (_probe != null) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: _probe!.kind == UrlProbeKind.unsupported
                  ? scheme.errorContainer.withValues(alpha: 0.72)
                  : scheme.primaryContainer.withValues(alpha: 0.55),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (_probe!.kind == UrlProbeKind.audio) ...[
                  Text(
                    'Аудиофайл готов к загрузке',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: scheme.onPrimaryContainer,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Файл: ${_probe!.fileName}\nТип: ${_probe!.mimeType}${_probe!.contentLength > 0 ? ' • ${_formatBytes(_probe!.contentLength)}' : ''}',
                    style: TextStyle(
                      fontSize: 12.5,
                      color: scheme.onPrimaryContainer,
                    ),
                  ),
                ] else if (_probe!.kind == UrlProbeKind.podcastFeed) ...[
                  Text(
                    'Обнаружена RSS-лента подкаста',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: scheme.onPrimaryContainer,
                    ),
                  ),
                  const SizedBox(height: 8),
                  FilledButton.icon(
                    onPressed: () =>
                        widget.onOpenPodcastUrl(_probe!.resolvedUrl),
                    icon: const Icon(Icons.podcasts_rounded),
                    label: const Text('Открыть выпуски подкаста'),
                  ),
                ] else ...[
                  Text(
                    _probe!.message ?? 'Ссылка не поддерживается',
                    style: TextStyle(
                      color: scheme.onErrorContainer,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _DownloadsQueueTab extends ConsumerWidget {
  const _DownloadsQueueTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dlState = ref.watch(downloadControllerProvider);
    final dlCtrl = ref.read(downloadControllerProvider.notifier);
    final scheme = Theme.of(context).colorScheme;
    final tasks = dlState.tasks;

    if (tasks.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.cloud_download_outlined,
                size: 54,
                color: scheme.onSurfaceVariant.withValues(alpha: 0.6),
              ),
              const SizedBox(height: 12),
              const Text(
                'Пока нет загрузок',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 6),
              Text(
                'Выберите трек в каталоге, выпуск подкаста или вставьте прямую ссылку — файлы сохранятся в Music/OpenPlayer/.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13,
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      );
    }

    final hasFinished = tasks.any((t) => !t.isActive);

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 12, 4),
          child: Row(
            children: [
              Text(
                dlState.activeCount > 0
                    ? 'Активных загрузок: ${dlState.activeCount}'
                    : 'История загрузок (${tasks.length})',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: scheme.primary,
                ),
              ),
              const Spacer(),
              if (hasFinished)
                TextButton.icon(
                  onPressed: dlCtrl.clearFinishedHistory,
                  icon: const Icon(Icons.delete_sweep_rounded, size: 18),
                  label: const Text('Очистить'),
                ),
            ],
          ),
        ),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 20),
            itemCount: tasks.length,
            itemBuilder: (context, idx) {
              final task = tasks[idx];
              return _DownloadTaskCard(task: task);
            },
          ),
        ),
      ],
    );
  }
}

class _DownloadTaskCard extends ConsumerWidget {
  const _DownloadTaskCard({required this.task});
  final DownloadTask task;

  Future<void> _playCompleted(BuildContext context, WidgetRef ref) async {
    var tracks = ref.read(libraryControllerProvider).allTracks;
    var found = tracks.where((t) {
      if (task.trackKey != null && t.key == task.trackKey) return true;
      if (task.savedPath != null &&
          task.savedPath!.isNotEmpty &&
          t.path == task.savedPath) {
        return true;
      }
      return false;
    }).firstOrNull;

    if (found == null) {
      await ref.read(libraryControllerProvider.notifier).scanLibrary();
      tracks = ref.read(libraryControllerProvider).allTracks;
      found = tracks.where((t) {
        if (task.trackKey != null && t.key == task.trackKey) return true;
        if (task.savedPath != null &&
            task.savedPath!.isNotEmpty &&
            t.path == task.savedPath) {
          return true;
        }
        return false;
      }).firstOrNull;
    }

    if (!context.mounted) return;
    if (found == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Трек сохранён, обновите медиатеку если не появился'),
        ),
      );
      return;
    }
    await ref.read(downloadControllerProvider.notifier).stopPreview();
    await ref
        .read(audioHandlerProvider)
        .playQueue([found], initialIndex: 0);
    if (context.mounted) {
      context.push('/player');
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    final ctrl = ref.read(downloadControllerProvider.notifier);

    return Card(
      color: scheme.surfaceContainerHigh.withValues(alpha: 0.62),
      elevation: 0,
      margin: const EdgeInsets.symmetric(vertical: 4),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                _RemoteCoverThumb(
                  url: task.item.coverUrl,
                  size: 46,
                  fallbackIcon: _sourceIcon(task.item.source),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        task.item.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${task.item.artist} • ${_sourceLabel(task.item.source)}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                if (task.isActive)
                  IconButton(
                    tooltip: 'Отменить',
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () => ctrl.cancel(task.id),
                  )
                else if (task.status == DownloadStatus.completed)
                  FilledButton.tonalIcon(
                    onPressed: () => _playCompleted(context, ref),
                    icon: const Icon(Icons.play_arrow_rounded, size: 18),
                    label: const Text('Играть'),
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      visualDensity: VisualDensity.compact,
                    ),
                  )
                else
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        tooltip: 'Повторить',
                        icon: const Icon(Icons.refresh_rounded),
                        onPressed: () => ctrl.retry(task.id),
                      ),
                      IconButton(
                        tooltip: 'Удалить',
                        icon: const Icon(Icons.delete_outline_rounded),
                        onPressed: () => ctrl.removeTask(task.id),
                      ),
                    ],
                  ),
              ],
            ),
            if (task.isActive) ...[
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: task.status == DownloadStatus.saving
                      ? null
                      : task.progress,
                  minHeight: 5,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                _statusSubtitle(task),
                style: TextStyle(
                  fontSize: 11.5,
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ] else if (task.status == DownloadStatus.failed &&
                task.error != null) ...[
              const SizedBox(height: 6),
              Text(
                'Ошибка: ${task.error}',
                style: TextStyle(fontSize: 12, color: scheme.error),
              ),
            ] else if (task.status == DownloadStatus.cancelled) ...[
              const SizedBox(height: 4),
              Text(
                'Отменено',
                style: TextStyle(
                  fontSize: 12,
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ] else if (task.status == DownloadStatus.completed) ...[
              const SizedBox(height: 4),
              Text(
                'Сохранено в Music/OpenPlayer • ${_formatBytes(task.totalBytes > 0 ? task.totalBytes : task.receivedBytes)}',
                style: TextStyle(
                  fontSize: 11.5,
                  color: scheme.primary,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  String _statusSubtitle(DownloadTask task) {
    if (task.status == DownloadStatus.queued) return 'В очереди...';
    if (task.status == DownloadStatus.saving) {
      return 'Сохранение в Music/OpenPlayer и обновление медиатеки...';
    }
    final pct = task.progress != null ? ' (${(task.progress! * 100).round()}%)' : '';
    final total =
        task.totalBytes > 0 ? ' / ${_formatBytes(task.totalBytes)}' : '';
    return '${_formatBytes(task.receivedBytes)}$total$pct';
  }
}

class _RemoteTrackTile extends ConsumerWidget {
  const _RemoteTrackTile({required this.item});
  final RemoteAudioItem item;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    final dlState = ref.watch(downloadControllerProvider);
    final dlCtrl = ref.read(downloadControllerProvider.notifier);
    final task = dlState.taskForUrl(item.audioUrl);
    final isPreviewing = dlState.previewingUrl == item.audioUrl;

    final metaParts = <String>[
      if (item.artist.isNotEmpty) item.artist,
      if (item.durationMs > 0) _formatDuration(item.durationMs),
      if (item.fileSizeBytes > 0) _formatBytes(item.fileSizeBytes),
    ];

    return Card(
      color: scheme.surfaceContainerHigh.withValues(alpha: 0.56),
      elevation: 0,
      margin: const EdgeInsets.symmetric(vertical: 4),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
        leading: _RemoteCoverThumb(
          url: item.coverUrl,
          size: 46,
          fallbackIcon: _sourceIcon(item.source),
        ),
        title: Text(
          item.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
        ),
        subtitle: Text(
          metaParts.join(' • '),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              tooltip: isPreviewing ? 'Остановить превью' : 'Предпрослушать',
              onPressed: () => dlCtrl.togglePreview(item),
              icon: (isPreviewing && dlState.previewLoading)
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Icon(
                      isPreviewing
                          ? Icons.stop_circle_rounded
                          : Icons.play_circle_outline_rounded,
                      color: isPreviewing ? scheme.primary : null,
                    ),
            ),
            if (task != null && task.isActive)
              SizedBox(
                width: 40,
                height: 40,
                child: IconButton(
                  tooltip: 'Отменить загрузку',
                  onPressed: () => dlCtrl.cancel(task.id),
                  icon: SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                      value: task.progress,
                      strokeWidth: 2.5,
                    ),
                  ),
                ),
              )
            else if (task != null && task.status == DownloadStatus.completed)
              IconButton(
                tooltip: 'Уже скачано',
                onPressed: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Трек уже скачан в Music/OpenPlayer/'),
                    ),
                  );
                },
                icon: Icon(
                  Icons.check_circle_rounded,
                  color: scheme.primary,
                ),
              )
            else
              IconButton(
                tooltip: 'Скачать',
                onPressed: () {
                  dlCtrl.enqueue(item);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      duration: const Duration(seconds: 2),
                      content: Text('Загрузка: ${item.title}'),
                    ),
                  );
                },
                icon: const Icon(Icons.download_rounded),
              ),
          ],
        ),
      ),
    );
  }
}

class _RemoteCoverThumb extends StatelessWidget {
  const _RemoteCoverThumb({
    required this.url,
    required this.fallbackIcon,
    this.size = 50,
  });

  final String? url;
  final IconData fallbackIcon;
  final double size;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final placeholder = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: scheme.primaryContainer.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Icon(fallbackIcon, color: scheme.primary, size: size * 0.5),
    );

    if (url == null || url!.trim().isEmpty) return placeholder;

    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: Image.network(
        url!,
        width: size,
        height: size,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => placeholder,
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.message, required this.onRetry});
  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.cloud_off_rounded, size: 44, color: scheme.error),
            const SizedBox(height: 10),
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(color: scheme.onSurfaceVariant),
            ),
            const SizedBox(height: 14),
            FilledButton.tonalIcon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Повторить'),
            ),
          ],
        ),
      ),
    );
  }
}

IconData _sourceIcon(DownloadSourceKind source) {
  switch (source) {
    case DownloadSourceKind.internetArchive:
      return Icons.library_music_rounded;
    case DownloadSourceKind.jamendo:
      return Icons.music_note_rounded;
    case DownloadSourceKind.podcast:
      return Icons.podcasts_rounded;
    case DownloadSourceKind.directUrl:
      return Icons.link_rounded;
  }
}

String _sourceLabel(DownloadSourceKind source) {
  switch (source) {
    case DownloadSourceKind.internetArchive:
      return 'Archive.org';
    case DownloadSourceKind.jamendo:
      return 'Jamendo CC';
    case DownloadSourceKind.podcast:
      return 'Подкаст';
    case DownloadSourceKind.directUrl:
      return 'По ссылке';
  }
}

String _formatBytes(int bytes) {
  if (bytes <= 0) return '0 Б';
  if (bytes < 1024) return '$bytes Б';
  if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(0)} КБ';
  return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} МБ';
}

String _formatDuration(int ms) {
  if (ms <= 0) return '';
  final sec = ms ~/ 1000;
  final h = sec ~/ 3600;
  final m = (sec % 3600) ~/ 60;
  final s = sec % 60;
  final mm = m.toString().padLeft(2, '0');
  final ss = s.toString().padLeft(2, '0');
  return h > 0 ? '$h:$mm:$ss' : '$m:$ss';
}

String _formatCount(int n) {
  if (n >= 1000000) return '${(n / 1000000).toStringAsFixed(1)}M';
  if (n >= 1000) return '${(n / 1000).toStringAsFixed(1)}K';
  return '$n';
}
