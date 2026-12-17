import 'package:drift/drift.dart';
import '../db/app_database.dart';
import '../models/track.dart';

class LibraryRepository {
  LibraryRepository(this._db);

  final AppDatabase _db;

  Future<void> syncScannedTracks(List<Track> scanned) async {
    await _db.transaction(() async {
      final scannedKeys = scanned.map((t) => t.key).toSet();
      final existingKeys = await (_db.selectOnly(_db.dbTracks)
            ..addColumns([_db.dbTracks.key]))
          .map((row) => row.read(_db.dbTracks.key)!)
          .get();

      final toRemove =
          existingKeys.where((k) => !scannedKeys.contains(k)).toList();
      if (toRemove.isNotEmpty) {
        await (_db.delete(_db.dbTracks)
              ..where((t) => t.key.isIn(toRemove)))
            .go();
      }

      await _db.batch((batch) {
        batch.insertAllOnConflictUpdate(
          _db.dbTracks,
          scanned
              .map(
                (t) => DbTracksCompanion.insert(
                  key: t.key,
                  mediaStoreId: t.mediaStoreId,
                  uri: t.uri,
                  path: t.path,
                  folder: t.folder,
                  title: t.rawTitle,
                  artist: t.rawArtist,
                  album: t.rawAlbum,
                  albumId: t.albumId,
                  durationMs: t.durationMs,
                  size: t.size,
                  mime: t.mime,
                  dateAdded: t.dateAdded,
                ),
              )
              .toList(),
        );
      });
    });
  }

  Future<List<Track>> loadMergedTracks() async {
    final rows = await _db.select(_db.dbTracks).get();
    final overrides = await _db.select(_db.dbTrackOverrides).get();
    final stats = await _db.select(_db.dbTrackStats).get();

    final overrideByKey = {for (final o in overrides) o.trackKey: o};
    final statsByKey = {for (final s in stats) s.trackKey: s};

    return rows.map((r) {
      final ov = overrideByKey[r.key];
      final st = statsByKey[r.key];
      return Track(
        key: r.key,
        mediaStoreId: r.mediaStoreId,
        uri: r.uri,
        path: r.path,
        folder: r.folder,
        rawTitle: r.title,
        rawArtist: r.artist,
        rawAlbum: r.album,
        albumId: r.albumId,
        durationMs: r.durationMs,
        size: r.size,
        mime: r.mime,
        dateAdded: r.dateAdded,
        overrideTitle: ov?.title,
        overrideArtist: ov?.artist,
        overrideAlbum: ov?.album,
        overrideCoverPath: ov?.coverPath,
        overrideLyrics: ov?.lyrics,
        overrideBgPath: ov?.bgMediaPath,
        overrideBgFit: ov?.bgFit,
        playCount: st?.playCount ?? 0,
        lastPlayedAt: st?.lastPlayedAt,
        favorite: st?.favorite ?? false,
        totalListenMs: st?.totalListenMs ?? 0,
      );
    }).toList();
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
    final existing = await (_db.select(_db.dbTrackOverrides)
          ..where((o) => o.trackKey.equals(trackKey)))
        .getSingleOrNull();

    String? norm(String? v) =>
        (v == null || v.trim().isEmpty) ? null : v.trim();

    final nextTitle = norm(title);
    final nextArtist = norm(artist);
    final nextAlbum = norm(album);
    final nextCover =
        keepExistingCoverIfNull ? (coverPath ?? existing?.coverPath) : norm(coverPath);
    final nextLyrics =
        keepExistingLyricsIfNull ? (lyrics ?? existing?.lyrics) : norm(lyrics);
    final nextBg =
        keepExistingBgIfNull ? (bgMediaPath ?? existing?.bgMediaPath) : norm(bgMediaPath);
    final nextBgFit = nextBg == null
        ? null
        : (keepExistingBgIfNull ? (bgFit ?? existing?.bgFit) : norm(bgFit));

    if (nextTitle == null &&
        nextArtist == null &&
        nextAlbum == null &&
        nextCover == null &&
        nextLyrics == null &&
        nextBg == null) {
      await resetTrackOverride(trackKey);
      return;
    }

    await _db.into(_db.dbTrackOverrides).insertOnConflictUpdate(
          DbTrackOverridesCompanion.insert(
            trackKey: trackKey,
            title: Value(nextTitle),
            artist: Value(nextArtist),
            album: Value(nextAlbum),
            coverPath: Value(nextCover),
            lyrics: Value(nextLyrics),
            bgMediaPath: Value(nextBg),
            bgFit: Value(nextBgFit),
          ),
        );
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
    if (trackKeys.isEmpty) return;
    await _db.transaction(() async {
      final existingList = await (_db.select(_db.dbTrackOverrides)
            ..where((o) => o.trackKey.isIn(trackKeys)))
          .get();
      final byKey = {for (final e in existingList) e.trackKey: e};

      String? norm(String? v) =>
          (v == null || v.trim().isEmpty) ? null : v.trim();

      for (final key in trackKeys) {
        final prev = byKey[key];
        final nextArtist = updateArtist ? norm(artist) : prev?.artist;
        final nextAlbum = updateAlbum ? norm(album) : prev?.album;
        final nextCover = updateCover ? norm(coverPath) : prev?.coverPath;

        if (prev?.title == null &&
            nextArtist == null &&
            nextAlbum == null &&
            nextCover == null &&
            prev?.lyrics == null &&
            prev?.bgMediaPath == null) {
          await resetTrackOverride(key);
        } else {
          await _db.into(_db.dbTrackOverrides).insertOnConflictUpdate(
                DbTrackOverridesCompanion.insert(
                  trackKey: key,
                  title: Value(prev?.title),
                  artist: Value(nextArtist),
                  album: Value(nextAlbum),
                  coverPath: Value(nextCover),
                  lyrics: Value(prev?.lyrics),
                  bgMediaPath: Value(prev?.bgMediaPath),
                  bgFit: Value(prev?.bgFit),
                ),
              );
        }
      }
    });
  }

  Future<void> resetTrackOverride(String trackKey) async {
    await (_db.delete(_db.dbTrackOverrides)
          ..where((o) => o.trackKey.equals(trackKey)))
        .go();
  }

  Future<bool> toggleFavorite(String trackKey) async {
    final existing = await (_db.select(_db.dbTrackStats)
          ..where((s) => s.trackKey.equals(trackKey)))
        .getSingleOrNull();
    final nextFav = !(existing?.favorite ?? false);
    await _db.into(_db.dbTrackStats).insertOnConflictUpdate(
          DbTrackStatsCompanion.insert(
            trackKey: trackKey,
            playCount: Value(existing?.playCount ?? 0),
            lastPlayedAt: Value(existing?.lastPlayedAt),
            favorite: Value(nextFav),
            totalListenMs: Value(existing?.totalListenMs ?? 0),
          ),
        );
    return nextFav;
  }

  Future<void> recordPlay(String trackKey) async {
    final existing = await (_db.select(_db.dbTrackStats)
          ..where((s) => s.trackKey.equals(trackKey)))
        .getSingleOrNull();
    final now = DateTime.now().millisecondsSinceEpoch;
    await _db.transaction(() async {
      await _db.into(_db.dbTrackStats).insertOnConflictUpdate(
            DbTrackStatsCompanion.insert(
              trackKey: trackKey,
              playCount: Value((existing?.playCount ?? 0) + 1),
              lastPlayedAt: Value(now),
              favorite: Value(existing?.favorite ?? false),
              totalListenMs: Value(existing?.totalListenMs ?? 0),
            ),
          );
      await _db.into(_db.dbPlayHistory).insert(
            DbPlayHistoryCompanion.insert(
              trackKey: trackKey,
              playedAt: now,
              listenedMs: const Value(0),
            ),
          );
      // Keep history compact (newest 500 entries)
      final overflow = await (_db.select(_db.dbPlayHistory)
            ..orderBy([(h) => OrderingTerm.desc(h.playedAt)])
            ..limit(100, offset: 500))
          .get();
      if (overflow.isNotEmpty) {
        await (_db.delete(_db.dbPlayHistory)
              ..where((h) => h.id.isIn(overflow.map((e) => e.id).toList())))
            .go();
      }
    });
  }

  Future<void> addListeningTime(String trackKey, int deltaMs) async {
    if (deltaMs <= 0) return;
    final existing = await (_db.select(_db.dbTrackStats)
          ..where((s) => s.trackKey.equals(trackKey)))
        .getSingleOrNull();
    final now = DateTime.now().millisecondsSinceEpoch;
    await _db.into(_db.dbTrackStats).insertOnConflictUpdate(
          DbTrackStatsCompanion.insert(
            trackKey: trackKey,
            playCount: Value(existing?.playCount ?? 0),
            lastPlayedAt: Value(existing?.lastPlayedAt ?? now),
            favorite: Value(existing?.favorite ?? false),
            totalListenMs: Value((existing?.totalListenMs ?? 0) + deltaMs),
          ),
        );
  }

  Future<List<DbPlayHistoryData>> loadPlayHistory({int limit = 100}) {
    return (_db.select(_db.dbPlayHistory)
          ..orderBy([(h) => OrderingTerm.desc(h.playedAt)])
          ..limit(limit))
        .get();
  }

  Future<void> clearListeningStats() async {
    await _db.transaction(() async {
      await _db.delete(_db.dbPlayHistory).go();
      // Preserve favorites, reset play counts & listen time
      await _db.update(_db.dbTrackStats).write(
            const DbTrackStatsCompanion(
              playCount: Value(0),
              lastPlayedAt: Value(null),
              totalListenMs: Value(0),
            ),
          );
    });
  }
}
