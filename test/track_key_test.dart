import 'package:flutter_test/flutter_test.dart';
import 'package:open_player/data/models/track.dart';

void main() {
  group('computeTrackKey', () {
    test('returns stable SHA-1 key for same path and size', () {
      final k1 = computeTrackKey('/storage/emulated/0/Music/song.mp3', 4201920);
      final k2 = computeTrackKey('/storage/emulated/0/Music/song.mp3', 4201920);
      expect(k1, equals(k2));
      expect(k1.length, equals(40));
    });

    test('changes when path or size changes', () {
      final k1 = computeTrackKey('/storage/emulated/0/Music/a.mp3', 1000);
      final k2 = computeTrackKey('/storage/emulated/0/Music/b.mp3', 1000);
      final k3 = computeTrackKey('/storage/emulated/0/Music/a.mp3', 2000);
      expect(k1, isNot(equals(k2)));
      expect(k1, isNot(equals(k3)));
    });
  });

  group('Track display getters', () {
    Track makeTrack({
      String rawTitle = '',
      String rawArtist = '<unknown>',
      String rawAlbum = '',
      String? overrideTitle,
      String? overrideArtist,
      String? overrideAlbum,
    }) {
      return Track(
        key: 'abc',
        mediaStoreId: 1,
        uri: 'content://media/external/audio/media/1',
        path: '/storage/emulated/0/Music/Midnight_Drive.mp3',
        folder: '/storage/emulated/0/Music',
        rawTitle: rawTitle,
        rawArtist: rawArtist,
        rawAlbum: rawAlbum,
        albumId: 1,
        durationMs: 185000,
        size: 5000000,
        mime: 'audio/mpeg',
        dateAdded: 1700000000,
        overrideTitle: overrideTitle,
        overrideArtist: overrideArtist,
        overrideAlbum: overrideAlbum,
      );
    }

    test('falls back to filename without extension when rawTitle is empty', () {
      final t = makeTrack(rawTitle: '');
      expect(t.title, equals('Midnight_Drive'));
    });

    test('falls back to Russian unknown artist/album placeholders', () {
      final t = makeTrack(rawArtist: '<unknown>', rawAlbum: '');
      expect(t.artist, equals('Неизвестный исполнитель'));
      expect(t.album, equals('Неизвестный альбом'));
    });

    test('prefers override fields over raw tags', () {
      final t = makeTrack(
        rawTitle: 'Old Title',
        rawArtist: 'Old Artist',
        rawAlbum: 'Old Album',
        overrideTitle: 'New Title',
        overrideArtist: 'New Artist',
        overrideAlbum: 'New Album',
      );
      expect(t.title, equals('New Title'));
      expect(t.artist, equals('New Artist'));
      expect(t.album, equals('New Album'));
      expect(t.hasOverrides, isTrue);
    });

    test('extracts folderName cleanly', () {
      final t = makeTrack();
      expect(t.folderName, equals('Music'));
    });
  });
}
