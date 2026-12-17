import 'dart:async';
import 'dart:io';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/providers.dart';
import '../../data/models/track.dart';

enum TrackSortOrder { title, dateAdded, duration, playCount }

class LibraryState {
  const LibraryState({
    this.allTracks = const [],
    this.loading = false,
    this.permissionGranted = false,
    this.permissionPermanentlyDenied = false,
    this.searchQuery = '',
    this.sortOrder = TrackSortOrder.title,
    this.sortAscending = true,
    this.minDurationSec = 10,
    this.blacklistedFolders = const <String>{},
    this.error,
  });

  /// All merged tracks present in local DB before duration/folder filters.
  final List<Track> allTracks;
  final bool loading;
  final bool permissionGranted;
  final bool permissionPermanentlyDenied;
  final String searchQuery;
  final TrackSortOrder sortOrder;
  final bool sortAscending;
  final int minDurationSec;
  final Set<String> blacklistedFolders;
  final String? error;

  /// Visible tracks after applying min-duration filter and folder blacklist.
  List<Track> get tracks {
    final minMs = minDurationSec * 1000;
    if (minMs <= 0 && blacklistedFolders.isEmpty) return allTracks;
    return allTracks.where((t) {
      if (minMs > 0 && t.durationMs < minMs) return false;
      if (blacklistedFolders.contains(t.folder)) return false;
      return true;
    }).toList();
  }

  int get hiddenByDurationCount {
    final minMs = minDurationSec * 1000;
    if (minMs <= 0) return 0;
    return allTracks.where((t) => t.durationMs < minMs).length;
  }

  int get hiddenByFolderCount {
    if (blacklistedFolders.isEmpty) return 0;
    return allTracks.where((t) => blacklistedFolders.contains(t.folder)).length;
  }

  List<Track> get filteredTracks {
    final visible = tracks;
    final q = searchQuery.trim().toLowerCase();
    final list = q.isEmpty
        ? List<Track>.from(visible)
        : visible
            .where(
              (t) =>
                  t.title.toLowerCase().contains(q) ||
                  t.artist.toLowerCase().contains(q) ||
                  t.album.toLowerCase().contains(q) ||
                  t.folderName.toLowerCase().contains(q),
            )
            .toList();

    list.sort((a, b) {
      int cmp;
      switch (sortOrder) {
        case TrackSortOrder.title:
          cmp = a.title.toLowerCase().compareTo(b.title.toLowerCase());
        case TrackSortOrder.dateAdded:
          cmp = a.dateAdded.compareTo(b.dateAdded);
        case TrackSortOrder.duration:
          cmp = a.durationMs.compareTo(b.durationMs);
        case TrackSortOrder.playCount:
          cmp = a.playCount.compareTo(b.playCount);
      }
      return sortAscending ? cmp : -cmp;
    });
    return list;
  }

  LibraryState copyWith({
    List<Track>? allTracks,
    bool? loading,
    bool? permissionGranted,
    bool? permissionPermanentlyDenied,
    String? searchQuery,
    TrackSortOrder? sortOrder,
    bool? sortAscending,
    int? minDurationSec,
    Set<String>? blacklistedFolders,
    String? error,
    bool clearError = false,
  }) {
    return LibraryState(
      allTracks: allTracks ?? this.allTracks,
      loading: loading ?? this.loading,
      permissionGranted: permissionGranted ?? this.permissionGranted,
      permissionPermanentlyDenied:
          permissionPermanentlyDenied ?? this.permissionPermanentlyDenied,
      searchQuery: searchQuery ?? this.searchQuery,
      sortOrder: sortOrder ?? this.sortOrder,
      sortAscending: sortAscending ?? this.sortAscending,
      minDurationSec: minDurationSec ?? this.minDurationSec,
      blacklistedFolders: blacklistedFolders ?? this.blacklistedFolders,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

final libraryControllerProvider =
    NotifierProvider<LibraryController, LibraryState>(LibraryController.new);

class LibraryController extends Notifier<LibraryState> {
  static const _prefSortOrder = 'library_sort_order';
  static const _prefSortAsc = 'library_sort_asc';
  static const _prefMinDurationSec = 'library_min_duration_sec';
  static const _prefBlacklistedFolders = 'library_blacklisted_folders';
  static const _widgetCmdChannel = MethodChannel('openplayer/widget_cmd');

  StreamSubscription<Track?>? _trackSub;
  StreamSubscription<bool>? _playingSub;
  Timer? _listenTicker;
  String? _lastRecordedKey;
  String? _accumulatingKey;
  int _accumulatedMs = 0;

  @override
  LibraryState build() {
    ref.onDispose(() {
      _trackSub?.cancel();
      _playingSub?.cancel();
      _listenTicker?.cancel();
      unawaited(_flushListeningTime());
    });
    Future.microtask(initAndScan);
    _listenPlayHistory();
    _bindWidgetCommands();
    return const LibraryState(loading: true);
  }

  void _bindWidgetCommands() {
    if (!Platform.isAndroid) return;
    _widgetCmdChannel.setMethodCallHandler((call) async {
      if (call.method == 'toggleFavorite') {
        final cur = ref.read(audioHandlerProvider).currentTrack;
        if (cur != null) {
          await toggleFavorite(cur.key);
        }
        return true;
      }
      return null;
    });
  }

  void _listenPlayHistory() {
    final handler = ref.read(audioHandlerProvider);
    _trackSub?.cancel();
    _playingSub?.cancel();
    _listenTicker?.cancel();

    _trackSub = handler.currentTrackStream.listen((track) async {
      if (_accumulatingKey != null && _accumulatingKey != track?.key) {
        await _flushListeningTime();
      }
      if (track == null || !handler.isPlaying) return;
      if (_lastRecordedKey == track.key) return;
      _lastRecordedKey = track.key;
      await ref.read(libraryRepositoryProvider).recordPlay(track.key);
      await reloadFromDb();
    });

    _playingSub = handler.playingStream.listen((playing) async {
      if (playing) {
        final cur = handler.currentTrack;
        if (cur != null && _lastRecordedKey != cur.key) {
          _lastRecordedKey = cur.key;
          await ref.read(libraryRepositoryProvider).recordPlay(cur.key);
          await reloadFromDb();
        }
      } else {
        await _flushListeningTime();
      }
    });

    _listenTicker = Timer.periodic(const Duration(seconds: 5), (_) async {
      if (!handler.isPlaying) return;
      final cur = handler.currentTrack;
      if (cur == null) return;
      if (_accumulatingKey != null && _accumulatingKey != cur.key) {
        await _flushListeningTime();
      }
      _accumulatingKey = cur.key;
      _accumulatedMs += 5000;
      if (_accumulatedMs >= 15000) {
        await _flushListeningTime();
      }
    });
  }

  Future<void> _flushListeningTime() async {
    final key = _accumulatingKey;
    final ms = _accumulatedMs;
    _accumulatedMs = 0;
    if (key == null || ms <= 0) return;
    try {
      await ref.read(libraryRepositoryProvider).addListeningTime(key, ms);
      await reloadFromDb();
    } catch (_) {}
  }

  Future<bool> _hasAudioPermission() async {
    if (!Platform.isAndroid) return true;
    final audioStatus = await Permission.audio.status;
    if (audioStatus.isGranted) return true;
    final storageStatus = await Permission.storage.status;
    return storageStatus.isGranted;
  }

  Future<void> _loadSavedPrefs() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final orderIdx = prefs.getInt(_prefSortOrder);
      final asc = prefs.getBool(_prefSortAsc);
      final minDur = prefs.getInt(_prefMinDurationSec);
      final blocked = prefs.getStringList(_prefBlacklistedFolders);
      state = state.copyWith(
        sortOrder: (orderIdx != null &&
                orderIdx >= 0 &&
                orderIdx < TrackSortOrder.values.length)
            ? TrackSortOrder.values[orderIdx]
            : state.sortOrder,
        sortAscending: asc ?? state.sortAscending,
        minDurationSec: (minDur ?? state.minDurationSec).clamp(0, 600),
        blacklistedFolders:
            blocked != null ? Set<String>.from(blocked) : state.blacklistedFolders,
      );
    } catch (_) {}
  }

  Future<void> _ensureNotificationPermission() async {
    if (!Platform.isAndroid) return;
    try {
      final status = await Permission.notification.status;
      if (!status.isGranted && !status.isPermanentlyDenied) {
        await Permission.notification.request();
      }
    } catch (_) {}
  }

  Future<void> initAndScan() async {
    await _loadSavedPrefs();
    final cached = await ref.read(libraryRepositoryProvider).loadMergedTracks();
    if (cached.isNotEmpty) {
      state = state.copyWith(allTracks: cached);
    }

    final granted = await _hasAudioPermission();
    if (!granted) {
      await requestPermissionsAndScan();
      return;
    }
    await _ensureNotificationPermission();
    state = state.copyWith(permissionGranted: true, loading: cached.isEmpty);
    await scanLibrary();
  }

  Future<void> requestPermissionsAndScan() async {
    if (!Platform.isAndroid) {
      state = state.copyWith(permissionGranted: true);
      await scanLibrary();
      return;
    }

    var audioRes = await Permission.audio.request();
    if (!audioRes.isGranted) {
      final storageRes = await Permission.storage.request();
      if (storageRes.isGranted) {
        audioRes = storageRes;
      }
    }

    await Permission.notification.request();

    if (audioRes.isGranted) {
      state = state.copyWith(
        permissionGranted: true,
        permissionPermanentlyDenied: false,
      );
      await scanLibrary();
    } else {
      state = state.copyWith(
        loading: false,
        permissionGranted: false,
        permissionPermanentlyDenied: audioRes.isPermanentlyDenied,
      );
    }
  }

  Future<void> scanLibrary({int minDurationMs = 0}) async {
    state = state.copyWith(
      loading: state.allTracks.isEmpty,
      clearError: true,
    );
    try {
      ref.read(metadataReaderProvider).clearMemoryCache();
      final scanner = ref.read(mediaScannerProvider);
      final repo = ref.read(libraryRepositoryProvider);
      final scanned = await scanner.scan(minDurationMs: minDurationMs);
      await repo.syncScannedTracks(scanned);
      final merged = await repo.loadMergedTracks();
      state = state.copyWith(
        allTracks: merged,
        loading: false,
        permissionGranted: true,
      );
      await ref.read(audioHandlerProvider).restoreSavedQueue(state.tracks);
    } catch (e) {
      state = state.copyWith(
        loading: false,
        error: 'Ошибка сканирования: $e',
      );
    }
  }

  Future<void> reloadFromDb() async {
    final merged = await ref.read(libraryRepositoryProvider).loadMergedTracks();
    state = state.copyWith(allTracks: merged);
    final byKey = {for (final t in merged) t.key: t};
    await ref.read(audioHandlerProvider).updateTracksMetadata(byKey);
  }

  Future<void> reloadPrefsAndDb() async {
    await _loadSavedPrefs();
    await reloadFromDb();
  }

  Future<void> setMinDurationSec(int seconds) async {
    final clamped = seconds.clamp(0, 600);
    state = state.copyWith(minDurationSec: clamped);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_prefMinDurationSec, clamped);
    } catch (_) {}
  }

  Future<void> toggleFolderBlacklist(String folderPath) async {
    final next = Set<String>.from(state.blacklistedFolders);
    if (!next.add(folderPath)) {
      next.remove(folderPath);
    }
    await setBlacklistedFolders(next);
  }

  Future<void> setBlacklistedFolders(Set<String> folders) async {
    state = state.copyWith(blacklistedFolders: Set<String>.unmodifiable(folders));
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(_prefBlacklistedFolders, folders.toList());
    } catch (_) {}
  }

  Future<void> clearFilters() async {
    state = state.copyWith(
      minDurationSec: 0,
      blacklistedFolders: const <String>{},
    );
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_prefMinDurationSec, 0);
      await prefs.setStringList(_prefBlacklistedFolders, const []);
    } catch (_) {}
  }

  Future<void> clearListeningStats() async {
    _accumulatedMs = 0;
    await ref.read(libraryRepositoryProvider).clearListeningStats();
    await reloadFromDb();
  }

  Future<void> saveTrackOverride({
    required String trackKey,
    String? title,
    String? artist,
    String? album,
    String? coverPath,
    String? lyrics,
    String? bgMediaPath,
    String? bgFit,
    bool keepExistingCoverIfNull = false,
    bool keepExistingLyricsIfNull = false,
    bool keepExistingBgIfNull = false,
  }) async {
    await ref.read(libraryRepositoryProvider).saveTrackOverride(
          trackKey: trackKey,
          title: title,
          artist: artist,
          album: album,
          coverPath: coverPath,
          lyrics: lyrics,
          bgMediaPath: bgMediaPath,
          bgFit: bgFit,
          keepExistingCoverIfNull: keepExistingCoverIfNull,
          keepExistingLyricsIfNull: keepExistingLyricsIfNull,
          keepExistingBgIfNull: keepExistingBgIfNull,
        );
    ref.read(metadataReaderProvider).invalidateCoverCache(trackKey);
    await reloadFromDb();
  }

  Future<void> saveBatchOverrides({
    required List<String> trackKeys,
    String? artist,
    String? album,
    String? coverPath,
    bool updateArtist = false,
    bool updateAlbum = false,
    bool updateCover = false,
  }) async {
    await ref.read(libraryRepositoryProvider).saveBatchOverrides(
          trackKeys: trackKeys,
          artist: artist,
          album: album,
          coverPath: coverPath,
          updateArtist: updateArtist,
          updateAlbum: updateAlbum,
          updateCover: updateCover,
        );
    for (final k in trackKeys) {
      ref.read(metadataReaderProvider).invalidateCoverCache(k);
    }
    await reloadFromDb();
  }

  Future<void> resetTrackOverride(String trackKey) async {
    await ref.read(libraryRepositoryProvider).resetTrackOverride(trackKey);
    ref.read(metadataReaderProvider).invalidateCoverCache(trackKey);
    await reloadFromDb();
  }

  Future<bool> toggleFavorite(String trackKey) async {
    final fav = await ref.read(libraryRepositoryProvider).toggleFavorite(trackKey);
    await reloadFromDb();
    return fav;
  }

  void setSearchQuery(String q) {
    state = state.copyWith(searchQuery: q);
  }

  void setSortOrder(TrackSortOrder order) {
    final nextOrder = order;
    final nextAsc = state.sortOrder == order
        ? !state.sortAscending
        : order == TrackSortOrder.title;
    state = state.copyWith(
      sortOrder: nextOrder,
      sortAscending: nextAsc,
    );
    SharedPreferences.getInstance().then((prefs) {
      prefs.setInt(_prefSortOrder, nextOrder.index);
      prefs.setBool(_prefSortAsc, nextAsc);
    }).catchError((_) {});
  }
}
