import 'dart:convert';
import 'dart:io';
import 'package:drift/drift.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../theme/theme_config.dart';
import '../db/app_database.dart';

class BackupSummary {
  const BackupSummary({
    required this.version,
    required this.exportedAtMs,
    required this.playlistsCount,
    required this.favoritesCount,
    required this.overridesCount,
    required this.themePresetsCount,
    required this.eqPresetsCount,
    required this.hasThemeConfig,
  });

  final int version;
  final int exportedAtMs;
  final int playlistsCount;
  final int favoritesCount;
  final int overridesCount;
  final int themePresetsCount;
  final int eqPresetsCount;
  final bool hasThemeConfig;
}

class BackupService {
  BackupService(this._db);

  final AppDatabase _db;

  static const int currentVersion = 1;
  static const int _maxEmbeddedImageBytes = 1500 * 1024; // 1.5 MB

  Future<String> buildBackupJson({
    required ThemeConfig activeTheme,
    int minDurationSec = 10,
    Set<String> blacklistedFolders = const {},
    int sortOrder = 0,
    bool sortAscending = true,
    int sleepFadeOutSec = 20,
  }) async {
    final overrides = await _db.select(_db.dbTrackOverrides).get();
    final stats = await _db.select(_db.dbTrackStats).get();
    final playlists = await (_db.select(_db.dbPlaylists)
          ..orderBy([(p) => OrderingTerm.asc(p.sortIndex)]))
        .get();
    final entries = await (_db.select(_db.dbPlaylistEntries)
          ..orderBy([(e) => OrderingTerm.asc(e.position)]))
        .get();
    final themePresets = await (_db.select(_db.dbThemePresets)
          ..where((t) => t.isBuiltIn.equals(false)))
        .get();
    final eqPresets = await (_db.select(_db.dbEqPresets)
          ..where((e) => e.isBuiltIn.equals(false)))
        .get();

    final entriesByPlaylist = <int, List<String>>{};
    for (final e in entries) {
      entriesByPlaylist.putIfAbsent(e.playlistId, () => []).add(e.trackKey);
    }

    final overrideMaps = <Map<String, dynamic>>[];
    for (final o in overrides) {
      String? coverB64;
      String? coverExt;
      final cp = o.coverPath;
      if (cp != null && cp.isNotEmpty) {
        final f = File(cp);
        if (await f.exists()) {
          final len = await f.length();
          if (len > 0 && len <= _maxEmbeddedImageBytes) {
            coverB64 = base64Encode(await f.readAsBytes());
            coverExt = p.extension(cp).isEmpty ? '.jpg' : p.extension(cp);
          }
        }
      }
      overrideMaps.add({
        'trackKey': o.trackKey,
        'title': o.title,
        'artist': o.artist,
        'album': o.album,
        'coverPath': o.coverPath,
        'coverBase64': ?coverB64,
        'coverExt': ?coverExt,
        'lyrics': o.lyrics,
        'bgMediaPath': o.bgMediaPath,
        'bgFit': o.bgFit,
      });
    }

    final payload = {
      'app': 'OpenPlayer',
      'version': currentVersion,
      'exportedAt': DateTime.now().millisecondsSinceEpoch,
      'themeConfig': activeTheme.toJson(),
      'libraryPrefs': {
        'minDurationSec': minDurationSec,
        'blacklistedFolders': blacklistedFolders.toList(),
        'sortOrder': sortOrder,
        'sortAscending': sortAscending,
        'sleepFadeOutSec': sleepFadeOutSec,
      },
      'trackOverrides': overrideMaps,
      'trackStats': stats
          .map(
            (s) => {
              'trackKey': s.trackKey,
              'playCount': s.playCount,
              'lastPlayedAt': s.lastPlayedAt,
              'favorite': s.favorite,
              'totalListenMs': s.totalListenMs,
            },
          )
          .toList(),
      'playlists': playlists
          .map(
            (pl) => {
              'name': pl.name,
              'color': pl.color,
              'coverPath': pl.coverPath,
              'createdAt': pl.createdAt,
              'sortIndex': pl.sortIndex,
              'trackKeys': entriesByPlaylist[pl.id] ?? const <String>[],
            },
          )
          .toList(),
      'themePresets': themePresets
          .map(
            (tp) => {
              'id': tp.id,
              'name': tp.name,
              'json': tp.json,
              'createdAt': tp.createdAt,
            },
          )
          .toList(),
      'eqPresets': eqPresets
          .map(
            (eq) => {
              'id': eq.id,
              'name': eq.name,
              'gainsJson': eq.gainsJson,
              'bassBoost': eq.bassBoost,
              'loudness': eq.loudness,
              'virtualizer': eq.virtualizer,
            },
          )
          .toList(),
    };

    return const JsonEncoder.withIndent('  ').convert(payload);
  }

  Future<File> exportToTempFile({
    required ThemeConfig activeTheme,
    int minDurationSec = 10,
    Set<String> blacklistedFolders = const {},
    int sortOrder = 0,
    bool sortAscending = true,
    int sleepFadeOutSec = 20,
  }) async {
    final jsonStr = await buildBackupJson(
      activeTheme: activeTheme,
      minDurationSec: minDurationSec,
      blacklistedFolders: blacklistedFolders,
      sortOrder: sortOrder,
      sortAscending: sortAscending,
      sleepFadeOutSec: sleepFadeOutSec,
    );
    final dir = await getTemporaryDirectory();
    final now = DateTime.now();
    final stamp =
        '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
    final file = File(p.join(dir.path, 'OpenPlayer_backup_$stamp.opbackup'));
    await file.writeAsString(jsonStr);
    return file;
  }

  Future<void> exportAndShare({
    required ThemeConfig activeTheme,
    int minDurationSec = 10,
    Set<String> blacklistedFolders = const {},
    int sortOrder = 0,
    bool sortAscending = true,
    int sleepFadeOutSec = 20,
  }) async {
    final file = await exportToTempFile(
      activeTheme: activeTheme,
      minDurationSec: minDurationSec,
      blacklistedFolders: blacklistedFolders,
      sortOrder: sortOrder,
      sortAscending: sortAscending,
      sleepFadeOutSec: sleepFadeOutSec,
    );
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(file.path)],
        subject: 'OpenPlayer Backup',
      ),
    );
  }

  static BackupSummary? inspectBackupJson(String raw) {
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return null;
      if (decoded['app'] != 'OpenPlayer') return null;
      final playlists = decoded['playlists'] as List<dynamic>? ?? const [];
      final stats = decoded['trackStats'] as List<dynamic>? ?? const [];
      final overrides = decoded['trackOverrides'] as List<dynamic>? ?? const [];
      final themePresets =
          decoded['themePresets'] as List<dynamic>? ?? const [];
      final eqPresets = decoded['eqPresets'] as List<dynamic>? ?? const [];
      final favCount = stats
          .where((s) => s is Map && s['favorite'] == true)
          .length;
      return BackupSummary(
        version: (decoded['version'] as num?)?.toInt() ?? 1,
        exportedAtMs: (decoded['exportedAt'] as num?)?.toInt() ?? 0,
        playlistsCount: playlists.length,
        favoritesCount: favCount,
        overridesCount: overrides.length,
        themePresetsCount: themePresets.length,
        eqPresetsCount: eqPresets.length,
        hasThemeConfig: decoded['themeConfig'] is Map,
      );
    } catch (_) {
      return null;
    }
  }

  /// Restores database tables, embedded covers, and SharedPreferences from [raw].
  /// Returns the restored [ThemeConfig] if present in the backup.
  Future<ThemeConfig?> restoreFromJson(
    String raw, {
    Directory? restoredCoversDir,
    bool applyPreferences = true,
  }) async {
    final decoded = jsonDecode(raw);
    if (decoded is! Map<String, dynamic> || decoded['app'] != 'OpenPlayer') {
      throw const FormatException('Неверный формат файла резервной копии OpenPlayer');
    }

    Directory? coversDir = restoredCoversDir;

    await _db.transaction(() async {
      // 1. Track overrides (upsert)
      final overrides = decoded['trackOverrides'] as List<dynamic>? ?? const [];
      for (final item in overrides) {
        if (item is! Map) continue;
        final key = item['trackKey'] as String?;
        if (key == null || key.isEmpty) continue;

        String? coverPath = item['coverPath'] as String?;
        final coverB64 = item['coverBase64'] as String?;
        if ((coverPath == null || !File(coverPath).existsSync()) &&
            coverB64 != null &&
            coverB64.isNotEmpty) {
          try {
            coversDir ??= await _defaultRestoredCoversDir();
            final ext = (item['coverExt'] as String?) ?? '.jpg';
            final dest = File(p.join(coversDir!.path, 'cov_$key$ext'));
            await dest.writeAsBytes(base64Decode(coverB64));
            coverPath = dest.path;
          } catch (_) {}
        }

        final bgPath = item['bgMediaPath'] as String?;
        final validBg = (bgPath != null && File(bgPath).existsSync()) ? bgPath : null;

        await _db.into(_db.dbTrackOverrides).insertOnConflictUpdate(
              DbTrackOverridesCompanion.insert(
                trackKey: key,
                title: Value(item['title'] as String?),
                artist: Value(item['artist'] as String?),
                album: Value(item['album'] as String?),
                coverPath: Value(coverPath),
                lyrics: Value(item['lyrics'] as String?),
                bgMediaPath: Value(validBg ?? bgPath),
                bgFit: Value(item['bgFit'] as String?),
              ),
            );
      }

      // 2. Track stats (merge keeping higher playCount / listenMs and OR favorite)
      final stats = decoded['trackStats'] as List<dynamic>? ?? const [];
      for (final item in stats) {
        if (item is! Map) continue;
        final key = item['trackKey'] as String?;
        if (key == null || key.isEmpty) continue;
        final existing = await (_db.select(_db.dbTrackStats)
              ..where((s) => s.trackKey.equals(key)))
            .getSingleOrNull();
        final nextPlays = (item['playCount'] as num?)?.toInt() ?? 0;
        final nextListen = (item['totalListenMs'] as num?)?.toInt() ?? 0;
        final nextLast = (item['lastPlayedAt'] as num?)?.toInt();
        final nextFav = item['favorite'] == true;

        await _db.into(_db.dbTrackStats).insertOnConflictUpdate(
              DbTrackStatsCompanion.insert(
                trackKey: key,
                playCount: Value(
                  (existing?.playCount ?? 0) > nextPlays
                      ? existing!.playCount
                      : nextPlays,
                ),
                lastPlayedAt: Value(nextLast ?? existing?.lastPlayedAt),
                favorite: Value((existing?.favorite ?? false) || nextFav),
                totalListenMs: Value(
                  (existing?.totalListenMs ?? 0) > nextListen
                      ? existing!.totalListenMs
                      : nextListen,
                ),
              ),
            );
      }

      // 3. Playlists (skip duplicate playlist names, or replace entries cleanly)
      final playlists = decoded['playlists'] as List<dynamic>? ?? const [];
      if (playlists.isNotEmpty) {
        final existingPls = await _db.select(_db.dbPlaylists).get();
        final existingByName = {for (final pl in existingPls) pl.name: pl};
        for (final item in playlists) {
          if (item is! Map) continue;
          final name = (item['name'] as String?)?.trim();
          if (name == null || name.isEmpty) continue;
          final keys = (item['trackKeys'] as List<dynamic>? ?? const [])
              .whereType<String>()
              .toList();

          int playlistId;
          final existing = existingByName[name];
          if (existing != null) {
            playlistId = existing.id;
            await (_db.delete(_db.dbPlaylistEntries)
                  ..where((e) => e.playlistId.equals(playlistId)))
                .go();
          } else {
            playlistId = await _db.into(_db.dbPlaylists).insert(
                  DbPlaylistsCompanion.insert(
                    name: name,
                    color: Value((item['color'] as num?)?.toInt()),
                    coverPath: Value(item['coverPath'] as String?),
                    createdAt: (item['createdAt'] as num?)?.toInt() ??
                        DateTime.now().millisecondsSinceEpoch,
                    sortIndex: Value((item['sortIndex'] as num?)?.toInt() ?? 0),
                  ),
                );
          }

          for (var i = 0; i < keys.length; i++) {
            await _db.into(_db.dbPlaylistEntries).insert(
                  DbPlaylistEntriesCompanion.insert(
                    playlistId: playlistId,
                    trackKey: keys[i],
                    position: i,
                  ),
                );
          }
        }
      }

      // 4. User theme presets
      final themePresets =
          decoded['themePresets'] as List<dynamic>? ?? const [];
      for (final item in themePresets) {
        if (item is! Map) continue;
        final id = item['id'] as String?;
        final name = item['name'] as String?;
        final json = item['json'] as String?;
        if (id == null || name == null || json == null) continue;
        await _db.into(_db.dbThemePresets).insertOnConflictUpdate(
              DbThemePresetsCompanion.insert(
                id: id,
                name: name,
                json: json,
                isBuiltIn: const Value(false),
                createdAt: (item['createdAt'] as num?)?.toInt() ??
                    DateTime.now().millisecondsSinceEpoch,
              ),
            );
      }

      // 5. User EQ presets
      final eqPresets = decoded['eqPresets'] as List<dynamic>? ?? const [];
      for (final item in eqPresets) {
        if (item is! Map) continue;
        final id = item['id'] as String?;
        final name = item['name'] as String?;
        final gains = item['gainsJson'] as String?;
        if (id == null || name == null || gains == null) continue;
        await _db.into(_db.dbEqPresets).insertOnConflictUpdate(
              DbEqPresetsCompanion.insert(
                id: id,
                name: name,
                gainsJson: gains,
                bassBoost: Value((item['bassBoost'] as num?)?.toInt() ?? 0),
                loudness: Value((item['loudness'] as num?)?.toInt() ?? 0),
                virtualizer: Value((item['virtualizer'] as num?)?.toInt() ?? 0),
                isBuiltIn: const Value(false),
              ),
            );
      }
    });

    // 6. Restore library filter & sleep timer prefs
    if (applyPreferences && decoded['libraryPrefs'] is Map) {
      try {
        final prefsMap = Map<String, dynamic>.from(decoded['libraryPrefs'] as Map);
        final prefs = await SharedPreferences.getInstance();
        if (prefsMap['minDurationSec'] is num) {
          await prefs.setInt(
            'library_min_duration_sec',
            (prefsMap['minDurationSec'] as num).toInt().clamp(0, 600),
          );
        }
        if (prefsMap['blacklistedFolders'] is List) {
          await prefs.setStringList(
            'library_blacklisted_folders',
            (prefsMap['blacklistedFolders'] as List).whereType<String>().toList(),
          );
        }
        if (prefsMap['sortOrder'] is num) {
          await prefs.setInt(
            'library_sort_order',
            (prefsMap['sortOrder'] as num).toInt(),
          );
        }
        if (prefsMap['sortAscending'] is bool) {
          await prefs.setBool(
            'library_sort_asc',
            prefsMap['sortAscending'] as bool,
          );
        }
        if (prefsMap['sleepFadeOutSec'] is num) {
          await prefs.setInt(
            'sleep_timer_fade_sec',
            (prefsMap['sleepFadeOutSec'] as num).toInt().clamp(0, 60),
          );
        }
      } catch (_) {}
    }

    if (decoded['themeConfig'] is Map) {
      return ThemeConfig.fromJson(
        Map<String, dynamic>.from(decoded['themeConfig'] as Map),
      );
    }
    return null;
  }

  Future<Directory> _defaultRestoredCoversDir() async {
    final base = await getApplicationSupportDirectory();
    final dir = Directory(p.join(base.path, 'restored_covers'));
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }
}
