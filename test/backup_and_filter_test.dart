import 'dart:io';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:open_player/data/backup/backup_service.dart';
import 'package:open_player/data/db/app_database.dart';
import 'package:open_player/data/models/track.dart';
import 'package:open_player/data/repositories/library_repository.dart';
import 'package:open_player/data/repositories/playlist_repository.dart';
import 'package:open_player/features/library/library_controller.dart';
import 'package:open_player/theme/theme_config.dart';

Track _mkTrack(
  String key, {
  required String folder,
  required int durationMs,
  String title = 'Track',
}) {
  return Track(
    key: key,
    mediaStoreId: key.hashCode,
    uri: '',
    path: '$folder/$key.mp3',
    folder: folder,
    rawTitle: title,
    rawArtist: 'Artist',
    rawAlbum: 'Album',
    albumId: 0,
    durationMs: durationMs,
    size: 4096,
    mime: 'audio/mpeg',
    dateAdded: 1000,
  );
}

void main() {
  group('LibraryState duration & folder blacklist filtering', () {
    test('filters short audio and blacklisted folders while reporting hidden counts', () {
      final all = [
        _mkTrack('voice', folder: '/storage/emulated/0/WhatsApp/Voice', durationMs: 6000),
        _mkTrack('ringtone', folder: '/storage/emulated/0/Ringtones', durationMs: 22000),
        _mkTrack('song1', folder: '/storage/emulated/0/Music', durationMs: 185000, title: 'Alpha'),
        _mkTrack('song2', folder: '/storage/emulated/0/Music', durationMs: 210000, title: 'Beta'),
      ];

      final state = LibraryState(
        allTracks: all,
        minDurationSec: 15,
        blacklistedFolders: {'/storage/emulated/0/Ringtones'},
      );

      expect(state.tracks.map((t) => t.key).toList(), equals(['song1', 'song2']));
      expect(state.hiddenByDurationCount, equals(1));
      expect(state.hiddenByFolderCount, equals(1));
    });
  });

  group('Listening stats & history', () {
    test('records plays, history, listen time, and clears stats without removing favorites', () async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final repo = LibraryRepository(db);

      final track = _mkTrack(
        'k1',
        folder: '/storage/emulated/0/Music',
        durationMs: 200000,
        title: 'Midnight',
      );
      await repo.syncScannedTracks([track]);
      await repo.toggleFavorite('k1');
      await repo.recordPlay('k1');
      await repo.addListeningTime('k1', 45000);

      var merged = await repo.loadMergedTracks();
      expect(merged.single.favorite, isTrue);
      expect(merged.single.playCount, equals(1));
      expect(merged.single.totalListenMs, equals(45000));

      var history = await repo.loadPlayHistory();
      expect(history.length, equals(1));
      expect(history.first.trackKey, equals('k1'));

      await repo.clearListeningStats();
      merged = await repo.loadMergedTracks();
      history = await repo.loadPlayHistory();
      expect(merged.single.favorite, isTrue);
      expect(merged.single.playCount, equals(0));
      expect(merged.single.totalListenMs, equals(0));
      expect(history, isEmpty);
    });
  });

  group('BackupService export & restore', () {
    test('round-trips playlists, overrides, embedded cover, stats, and theme config', () async {
      final tempDir = await Directory.systemTemp.createTemp('openplayer_backup_test_');
      addTearDown(() async {
        if (await tempDir.exists()) await tempDir.delete(recursive: true);
      });

      final coverFile = File('${tempDir.path}/custom_cover.jpg');
      await coverFile.writeAsBytes([0xFF, 0xD8, 0xFF, 0xE0, 1, 2, 3, 4, 5, 6]);

      final srcDb = AppDatabase(NativeDatabase.memory());
      addTearDown(srcDb.close);
      final srcLib = LibraryRepository(srcDb);
      final srcPl = PlaylistRepository(srcDb);

      final t1 = _mkTrack('t1', folder: '/Music', durationMs: 180000, title: 'Orig');
      await srcLib.syncScannedTracks([t1]);
      await srcLib.saveTrackOverride(
        trackKey: 't1',
        title: 'Renamed Track',
        artist: 'Custom Artist',
        coverPath: coverFile.path,
        lyrics: '[00:01.00]Hello world',
      );
      await srcLib.toggleFavorite('t1');
      await srcLib.recordPlay('t1');
      await srcLib.addListeningTime('t1', 90000);
      final plId = await srcPl.createPlaylist(name: 'Night Drive');
      await srcPl.addTracksToPlaylist(plId, ['t1']);

      const theme = ThemeConfig(
        seed: Color(0xFF00E5A3),
        widgetStyle: WidgetStyle.glassCompact,
        widgetOpacity: 0.7,
        shakeToSkip: true,
      );

      final exporter = BackupService(srcDb);
      final backupJson = await exporter.buildBackupJson(
        activeTheme: theme,
        minDurationSec: 30,
        blacklistedFolders: {'/Ringtones'},
      );

      final summary = BackupService.inspectBackupJson(backupJson);
      expect(summary, isNotNull);
      expect(summary!.playlistsCount, equals(1));
      expect(summary.favoritesCount, equals(1));
      expect(summary.overridesCount, equals(1));
      expect(summary.hasThemeConfig, isTrue);

      // Delete original cover to verify base64 cover restoration works on a fresh device
      await coverFile.delete();

      final dstDb = AppDatabase(NativeDatabase.memory());
      addTearDown(dstDb.close);
      final dstLib = LibraryRepository(dstDb);
      final dstPl = PlaylistRepository(dstDb);
      await dstLib.syncScannedTracks([t1]);

      final restoredCovers = Directory('${tempDir.path}/restored');
      await restoredCovers.create();

      final importer = BackupService(dstDb);
      final restoredTheme = await importer.restoreFromJson(
        backupJson,
        restoredCoversDir: restoredCovers,
        applyPreferences: false,
      );

      expect(restoredTheme, equals(theme));

      final merged = await dstLib.loadMergedTracks();
      expect(merged.single.title, equals('Renamed Track'));
      expect(merged.single.artist, equals('Custom Artist'));
      expect(merged.single.overrideLyrics, equals('[00:01.00]Hello world'));
      expect(merged.single.overrideCoverPath, isNotNull);
      expect(File(merged.single.overrideCoverPath!).existsSync(), isTrue);
      expect(merged.single.favorite, isTrue);
      expect(merged.single.playCount, equals(1));
      expect(merged.single.totalListenMs, equals(90000));

      final playlists = await dstPl.watchPlaylists().first;
      expect(playlists.length, equals(1));
      expect(playlists.first.playlist.name, equals('Night Drive'));
      expect(playlists.first.count, equals(1));
    });
  });
}
