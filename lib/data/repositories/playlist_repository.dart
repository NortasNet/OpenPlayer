import 'package:drift/drift.dart';
import '../db/app_database.dart';

class PlaylistWithCount {
  const PlaylistWithCount({
    required this.playlist,
    required this.trackKeys,
  });

  final DbPlaylist playlist;
  final List<String> trackKeys;

  int get count => trackKeys.length;
}

class PlaylistRepository {
  PlaylistRepository(this._db);

  final AppDatabase _db;

  Stream<List<PlaylistWithCount>> watchPlaylists() {
    final playlistsStream = (_db.select(_db.dbPlaylists)
          ..orderBy([(p) => OrderingTerm.asc(p.sortIndex), (p) => OrderingTerm.asc(p.id)]))
        .watch();

    return playlistsStream.asyncMap((playlists) async {
      final entries = await (_db.select(_db.dbPlaylistEntries)
            ..orderBy([(e) => OrderingTerm.asc(e.position)]))
          .get();
      final byPlaylist = <int, List<String>>{};
      for (final e in entries) {
        byPlaylist.putIfAbsent(e.playlistId, () => []).add(e.trackKey);
      }
      return playlists
          .map((p) => PlaylistWithCount(
                playlist: p,
                trackKeys: byPlaylist[p.id] ?? const [],
              ))
          .toList();
    });
  }

  Future<int> createPlaylist({
    required String name,
    int? color,
    String? coverPath,
  }) async {
    final all = await _db.select(_db.dbPlaylists).get();
    final maxSort = all.isEmpty
        ? 0
        : all.map((e) => e.sortIndex).reduce((a, b) => a > b ? a : b) + 1;

    return _db.into(_db.dbPlaylists).insert(
          DbPlaylistsCompanion.insert(
            name: name.trim(),
            color: Value(color),
            coverPath: Value(coverPath),
            createdAt: DateTime.now().millisecondsSinceEpoch,
            sortIndex: Value(maxSort),
          ),
        );
  }

  Future<void> updatePlaylist({
    required int id,
    String? name,
    int? color,
    bool clearColor = false,
    String? coverPath,
    bool clearCover = false,
  }) async {
    await (_db.update(_db.dbPlaylists)..where((p) => p.id.equals(id))).write(
      DbPlaylistsCompanion(
        name: name != null ? Value(name.trim()) : const Value.absent(),
        color: clearColor
            ? const Value(null)
            : (color != null ? Value(color) : const Value.absent()),
        coverPath: clearCover
            ? const Value(null)
            : (coverPath != null ? Value(coverPath) : const Value.absent()),
      ),
    );
  }

  Future<void> deletePlaylist(int id) async {
    await _db.transaction(() async {
      await (_db.delete(_db.dbPlaylistEntries)
            ..where((e) => e.playlistId.equals(id)))
          .go();
      await (_db.delete(_db.dbPlaylists)..where((p) => p.id.equals(id))).go();
    });
  }

  Stream<List<DbPlaylistEntry>> watchEntries(int playlistId) {
    return (_db.select(_db.dbPlaylistEntries)
          ..where((e) => e.playlistId.equals(playlistId))
          ..orderBy([(e) => OrderingTerm.asc(e.position)]))
        .watch();
  }

  Future<List<DbPlaylistEntry>> getEntries(int playlistId) {
    return (_db.select(_db.dbPlaylistEntries)
          ..where((e) => e.playlistId.equals(playlistId))
          ..orderBy([(e) => OrderingTerm.asc(e.position)]))
        .get();
  }

  Future<void> addTracksToPlaylist(int playlistId, List<String> trackKeys) async {
    if (trackKeys.isEmpty) return;
    await _db.transaction(() async {
      final existing = await getEntries(playlistId);
      final existingKeys = existing.map((e) => e.trackKey).toSet();
      var nextPos = existing.isEmpty
          ? 0
          : existing.map((e) => e.position).reduce((a, b) => a > b ? a : b) + 1;

      for (final key in trackKeys) {
        if (existingKeys.add(key)) {
          await _db.into(_db.dbPlaylistEntries).insert(
                DbPlaylistEntriesCompanion.insert(
                  playlistId: playlistId,
                  trackKey: key,
                  position: nextPos++,
                ),
              );
        }
      }
    });
  }

  Future<void> removeEntry(int playlistId, int entryId) async {
    await _db.transaction(() async {
      await (_db.delete(_db.dbPlaylistEntries)
            ..where((e) => e.id.equals(entryId)))
          .go();
      final remaining = await getEntries(playlistId);
      for (var i = 0; i < remaining.length; i++) {
        if (remaining[i].position != i) {
          await (_db.update(_db.dbPlaylistEntries)
                ..where((e) => e.id.equals(remaining[i].id)))
              .write(DbPlaylistEntriesCompanion(position: Value(i)));
        }
      }
    });
  }

  Future<void> reorderPlaylist(
    int playlistId,
    int oldIndex,
    int targetIndex,
  ) async {
    await _db.transaction(() async {
      final entries = await getEntries(playlistId);
      if (oldIndex < 0 || oldIndex >= entries.length) return;
      final target = targetIndex.clamp(0, entries.length - 1);
      if (target == oldIndex) return;

      final moved = entries.removeAt(oldIndex);
      entries.insert(target, moved);

      for (var i = 0; i < entries.length; i++) {
        await (_db.update(_db.dbPlaylistEntries)
              ..where((e) => e.id.equals(entries[i].id)))
            .write(DbPlaylistEntriesCompanion(position: Value(i)));
      }
    });
  }
}
