import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:open_player/data/db/app_database.dart';
import 'package:open_player/data/models/track.dart';
import 'package:open_player/data/repositories/library_repository.dart';

void main() {
  late AppDatabase db;
  late LibraryRepository repo;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repo = LibraryRepository(db);
  });

  tearDown(() async {
    await db.close();
  });

  Track sampleTrack() => Track(
        key: computeTrackKey('/music/track1.mp3', 123456),
        mediaStoreId: 10,
        uri: 'content://media/external/audio/media/10',
        path: '/music/track1.mp3',
        folder: '/music',
        rawTitle: 'Original Title',
        rawArtist: 'Original Artist',
        rawAlbum: 'Original Album',
        albumId: 5,
        durationMs: 210000,
        size: 123456,
        mime: 'audio/mpeg',
        dateAdded: 1700000000,
      );

  test('COALESCE override replaces raw tags and persists across rescan', () async {
    final t = sampleTrack();
    await repo.syncScannedTracks([t]);
    await repo.saveTrackOverride(
      trackKey: t.key,
      title: 'Custom Title',
      artist: 'Custom Artist',
      album: '',
      bgMediaPath: '/tmp/loop.mp4',
      bgFit: 'fill',
    );

    // Simulate rescan returning original raw tags
    await repo.syncScannedTracks([sampleTrack()]);
    final merged = await repo.loadMergedTracks();

    expect(merged.length, 1);
    expect(merged.first.title, 'Custom Title');
    expect(merged.first.artist, 'Custom Artist');
    expect(merged.first.album, 'Original Album');
    expect(merged.first.overrideBgPath, '/tmp/loop.mp4');
    expect(merged.first.overrideBgFit, 'fill');
    expect(merged.first.hasOverrides, isTrue);
  });

  test('resetTrackOverride restores original tags', () async {
    final t = sampleTrack();
    await repo.syncScannedTracks([t]);
    await repo.saveTrackOverride(
      trackKey: t.key,
      title: 'Renamed',
      artist: 'Someone',
    );
    await repo.resetTrackOverride(t.key);

    final merged = await repo.loadMergedTracks();
    expect(merged.first.title, 'Original Title');
    expect(merged.first.artist, 'Original Artist');
    expect(merged.first.hasOverrides, isFalse);
  });

  test('batch override updates album/artist without clearing individual titles', () async {
    final t1 = sampleTrack();
    final t2 = Track(
      key: computeTrackKey('/music/track2.mp3', 999),
      mediaStoreId: 11,
      uri: 'content://media/external/audio/media/11',
      path: '/music/track2.mp3',
      folder: '/music',
      rawTitle: 'Second',
      rawArtist: 'Old',
      rawAlbum: 'Old',
      albumId: 5,
      durationMs: 180000,
      size: 999,
      mime: 'audio/mpeg',
      dateAdded: 1700000001,
    );
    await repo.syncScannedTracks([t1, t2]);
    await repo.saveTrackOverride(trackKey: t1.key, title: 'Custom 1');

    await repo.saveBatchOverrides(
      trackKeys: [t1.key, t2.key],
      album: 'Night Anthology',
      updateAlbum: true,
    );

    final merged = await repo.loadMergedTracks();
    final m1 = merged.firstWhere((e) => e.key == t1.key);
    final m2 = merged.firstWhere((e) => e.key == t2.key);
    expect(m1.title, 'Custom 1');
    expect(m1.album, 'Night Anthology');
    expect(m2.album, 'Night Anthology');
  });
}
