import 'dart:async';
import 'dart:io';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/providers.dart';
import '../../data/models/track.dart';

enum TrackSortOrder { title, dateAdded, duration, playCount }

class LibraryState {
  const LibraryState({
    this.tracks = const [],
    this.loading = false,
    this.permissionGranted = false,
    this.permissionPermanentlyDenied = false,
    this.searchQuery = '',
    this.sortOrder = TrackSortOrder.title,
    this.sortAscending = true,
    this.error,
  });

  final List<Track> tracks;
  final bool loading;
  final bool permissionGranted;
  final bool permissionPermanentlyDenied;
  final String searchQuery;
  final TrackSortOrder sortOrder;
  final bool sortAscending;
  final String? error;

  List<Track> get filteredTracks {
    final q = searchQuery.trim().toLowerCase();
    final list = q.isEmpty
        ? List<Track>.from(tracks)
        : tracks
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
    List<Track>? tracks,
    bool? loading,
    bool? permissionGranted,
    bool? permissionPermanentlyDenied,
    String? searchQuery,
    TrackSortOrder? sortOrder,
    bool? sortAscending,
    String? error,
    bool clearError = false,
  }) {
    return LibraryState(
      tracks: tracks ?? this.tracks,
      loading: loading ?? this.loading,
      permissionGranted: permissionGranted ?? this.permissionGranted,
      permissionPermanentlyDenied:
          permissionPermanentlyDenied ?? this.permissionPermanentlyDenied,
      searchQuery: searchQuery ?? this.searchQuery,
      sortOrder: sortOrder ?? this.sortOrder,
      sortAscending: sortAscending ?? this.sortAscending,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

final libraryControllerProvider =
    NotifierProvider<LibraryController, LibraryState>(LibraryController.new);

class LibraryController extends Notifier<LibraryState> {
  static const _prefSortOrder = 'library_sort_order';
  static const _prefSortAsc = 'library_sort_asc';

  StreamSubscription<Track?>? _trackSub;
  String? _lastRecordedKey;

  @override
  LibraryState build() {
    ref.onDispose(() {
      _trackSub?.cancel();
    });
    Future.microtask(initAndScan);
    _listenPlayHistory();
    return const LibraryState(loading: true);
  }

  void _listenPlayHistory() {
    final handler = ref.read(audioHandlerProvider);
    _trackSub?.cancel();
    _trackSub = handler.currentTrackStream.listen((track) async {
      if (track == null || !handler.isPlaying) return;
      if (_lastRecordedKey == track.key) return;
      _lastRecordedKey = track.key;
      await ref.read(libraryRepositoryProvider).recordPlay(track.key);
      await reloadFromDb();
    });
  }

  Future<bool> _hasAudioPermission() async {
    if (!Platform.isAndroid) return true;
    final audioStatus = await Permission.audio.status;
    if (audioStatus.isGranted) return true;
    final storageStatus = await Permission.storage.status;
    return storageStatus.isGranted;
  }

  Future<void> _loadSavedSortPrefs() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final orderIdx = prefs.getInt(_prefSortOrder);
      final asc = prefs.getBool(_prefSortAsc);
      if (orderIdx != null &&
          orderIdx >= 0 &&
          orderIdx < TrackSortOrder.values.length) {
        state = state.copyWith(
          sortOrder: TrackSortOrder.values[orderIdx],
          sortAscending: asc ?? state.sortAscending,
        );
      }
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
    await _loadSavedSortPrefs();
    final cached = await ref.read(libraryRepositoryProvider).loadMergedTracks();
    if (cached.isNotEmpty) {
      state = state.copyWith(tracks: cached);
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

  Future<void> scanLibrary({int minDurationMs = 10000}) async {
    state = state.copyWith(
      loading: state.tracks.isEmpty,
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
        tracks: merged,
        loading: false,
        permissionGranted: true,
      );
      await ref.read(audioHandlerProvider).restoreSavedQueue(merged);
    } catch (e) {
      state = state.copyWith(
        loading: false,
        error: 'Ошибка сканирования: $e',
      );
    }
  }

  Future<void> reloadFromDb() async {
    final merged = await ref.read(libraryRepositoryProvider).loadMergedTracks();
    state = state.copyWith(tracks: merged);
    final byKey = {for (final t in merged) t.key: t};
    await ref.read(audioHandlerProvider).updateTracksMetadata(byKey);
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
