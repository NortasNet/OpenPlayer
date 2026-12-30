import 'package:flutter_test/flutter_test.dart';
import 'package:open_player/features/downloads/models/download_models.dart';
import 'package:open_player/features/downloads/sources/direct_url_source.dart';
import 'package:open_player/features/downloads/sources/internet_archive_source.dart';
import 'package:open_player/features/downloads/sources/jamendo_source.dart';
import 'package:open_player/features/downloads/sources/podcast_source.dart';

void main() {
  group('DirectUrlSource helpers', () {
    test('validates http/https URLs and rejects invalid schemes', () {
      expect(
        DirectUrlSource.parseValidHttpUri('https://example.com/song.mp3'),
        isNotNull,
      );
      expect(
        DirectUrlSource.parseValidHttpUri('http://cdn.test/audio.flac?dl=1'),
        isNotNull,
      );
      expect(DirectUrlSource.parseValidHttpUri('ftp://host/file.mp3'), isNull);
      expect(DirectUrlSource.parseValidHttpUri('not a url'), isNull);
      expect(DirectUrlSource.parseValidHttpUri(''), isNull);
    });

    test('sanitizes unsafe filenames and preserves known audio extensions', () {
      expect(
        DirectUrlSource.sanitizeFileName('Artist: Song? / Live*.mp3'),
        'Artist_ Song_ _ Live_.mp3',
      );
      expect(
        DirectUrlSource.sanitizeFileName('   ...hidden_track   ', fallbackExt: '.flac'),
        'hidden_track.flac',
      );
      expect(
        DirectUrlSource.sanitizeFileName('Track Name', fallbackExt: '.m4a'),
        'Track Name.m4a',
      );
    });

    test('extracts filename from Content-Disposition UTF-8 and quoted headers', () {
      expect(
        DirectUrlSource.extractFileNameFromDisposition(
          "attachment; filename*=UTF-8''%D0%A2%D1%80%D0%B5%D0%BA%2001.mp3",
        ),
        'Трек 01.mp3',
      );
      expect(
        DirectUrlSource.extractFileNameFromDisposition(
          'attachment; filename="ambient_mix.ogg"',
        ),
        'ambient_mix.ogg',
      );
    });

    test('derives MIME and extension cleanly', () {
      expect(
        DirectUrlSource.mimeFromExtOrHeader('mix.flac?token=1', null),
        'audio/flac',
      );
      expect(
        DirectUrlSource.mimeFromExtOrHeader('download', 'audio/mp3; charset=utf-8'),
        'audio/mpeg',
      );
      expect(
        DirectUrlSource.extFromMimeOrUrl('https://host/stream', 'audio/ogg'),
        '.ogg',
      );
    });
  });

  group('InternetArchiveSource parsing', () {
    test('parses search docs with string and list fields', () {
      final decoded = {
        'response': {
          'docs': [
            {
              'identifier': 'netlabel_synth_2025',
              'title': ['Midnight Highway EP'],
              'creator': 'Synth Artist',
              'downloads': 1420,
              'description': 'CC-BY synthwave',
            },
          ],
        },
      };

      final releases = InternetArchiveSource.parseSearchResponse(decoded);
      expect(releases, hasLength(1));
      expect(releases.first.id, 'netlabel_synth_2025');
      expect(releases.first.title, 'Midnight Highway EP');
      expect(releases.first.artist, 'Synth Artist');
      expect(releases.first.downloads, 1420);
      expect(
        releases.first.coverUrl,
        'https://archive.org/services/img/netlabel_synth_2025',
      );
    });

    test('deduplicates formats per stem and prefers MP3 over FLAC/OGG', () {
      final metadata = {
        'metadata': {
          'title': 'Night Drive',
          'creator': 'Neon Rider',
          'licenseurl': 'https://creativecommons.org/licenses/by/4.0/',
        },
        'files': [
          {
            'name': '01 Intro.flac',
            'title': 'Intro',
            'track': '1/2',
            'length': '2:30',
            'size': '25000000',
          },
          {
            'name': '01 Intro.mp3',
            'title': 'Intro',
            'track': '1/2',
            'length': '150.5',
            'size': '3500000',
          },
          {
            'name': '01 Intro.ogg',
            'title': 'Intro',
            'track': '1/2',
            'length': '150',
            'size': '2800000',
          },
          {
            'name': '02 Freeway.ogg',
            'title': 'Freeway',
            'track': '2/2',
            'length': '03:15',
            'size': '4100000',
          },
          {
            'name': 'cover.jpg',
            'size': '50000',
          },
          {
            'name': '01_sample.mp3',
            'size': '100000',
          },
        ],
      };

      final tracks = InternetArchiveSource.parseMetadataTracks(
        identifier: 'night_drive_id',
        decoded: metadata,
      );

      expect(tracks, hasLength(2));
      expect(tracks[0].title, 'Intro');
      expect(tracks[0].mimeType, 'audio/mpeg');
      expect(tracks[0].durationMs, 150500);
      expect(
        tracks[0].audioUrl,
        'https://archive.org/download/night_drive_id/01%20Intro.mp3',
      );
      expect(tracks[1].title, 'Freeway');
      expect(tracks[1].mimeType, 'audio/ogg');
      expect(tracks[1].durationMs, 195000);
    });
  });

  group('JamendoSource parsing', () {
    test('includes only downloadable tracks and maps fields', () {
      final decoded = {
        'headers': {'status': 'success'},
        'results': [
          {
            'id': '123',
            'name': 'Open Skies',
            'artist_name': 'Indie Band',
            'album_name': 'Horizon',
            'duration': 210,
            'audiodownload_allowed': true,
            'audiodownload': 'https://mp3d.jamendo.com/download/track/123/mp32/',
            'album_image': 'https://img.jamendo.com/123.jpg',
            'license_ccurl': 'http://creativecommons.org/licenses/by-nc-sa/3.0/',
          },
          {
            'id': '124',
            'name': 'Stream Only',
            'artist_name': 'Locked',
            'audiodownload_allowed': false,
            'audiodownload': 'https://mp3d.jamendo.com/download/track/124/mp32/',
          },
        ],
      };

      final tracks = JamendoSource.parseTracksResponse(decoded);
      expect(tracks, hasLength(1));
      expect(tracks.first.id, 'jamendo:123');
      expect(tracks.first.durationMs, 210000);
      expect(tracks.first.source, DownloadSourceKind.jamendo);
    });
  });

  group('PodcastSource RSS & Atom parsing', () {
    test('parses RSS 2.0 with CDATA, iTunes tags and audio enclosures', () {
      const rss = '''
<?xml version="1.0" encoding="UTF-8"?>
<rss version="2.0" xmlns:itunes="http://www.itunes.com/dtds/podcast-1.0.dtd">
  <channel>
    <title><![CDATA[Музыка и Звук]]></title>
    <itunes:author>Open Studio</itunes:author>
    <itunes:image href="https://example.com/podcast_cover.jpg"/>
    <description><![CDATA[<p>Разговор о музыке</p>]]></description>
    <item>
      <title><![CDATA[Выпуск #1: Синтезаторы]]></title>
      <guid>ep-1</guid>
      <pubDate>Mon, 01 Dec 2025 10:00:00 GMT</pubDate>
      <itunes:duration>1:02:05</itunes:duration>
      <enclosure url="https://cdn.example.com/ep1.mp3" length="15728640" type="audio/mpeg"/>
    </item>
    <item>
      <title>Видео-бонус (должен пропуститься)</title>
      <enclosure url="https://cdn.example.com/bonus.mp4" length="9000000" type="video/mp4"/>
    </item>
    <item>
      <title>Выпуск #2: Акустика</title>
      <itunes:duration>45:30</itunes:duration>
      <itunes:image href="https://example.com/ep2.png"/>
      <enclosure url="https://cdn.example.com/ep2.m4a" length="8388608" type="audio/mp4"/>
    </item>
  </channel>
</rss>
''';

      final feed = PodcastSource.parseRssOrAtomXml(
        rss,
        'https://example.com/feed.xml',
      );
      expect(feed.title, 'Музыка и Звук');
      expect(feed.author, 'Open Studio');
      expect(feed.coverUrl, 'https://example.com/podcast_cover.jpg');
      expect(feed.description, 'Разговор о музыке');
      expect(feed.episodes, hasLength(2));

      expect(feed.episodes[0].title, 'Выпуск #1: Синтезаторы');
      expect(feed.episodes[0].durationMs, (3600 + 120 + 5) * 1000);
      expect(feed.episodes[0].fileSizeBytes, 15728640);
      expect(feed.episodes[0].coverUrl, 'https://example.com/podcast_cover.jpg');

      expect(feed.episodes[1].title, 'Выпуск #2: Акустика');
      expect(feed.episodes[1].durationMs, (45 * 60 + 30) * 1000);
      expect(feed.episodes[1].coverUrl, 'https://example.com/ep2.png');
      expect(feed.episodes[1].mimeType, 'audio/mp4');
    });

    test('parses Atom podcast feed enclosures', () {
      const atom = '''
<?xml version="1.0" encoding="UTF-8"?>
<feed xmlns="http://www.w3.org/2005/Atom">
  <title>Atom Radio</title>
  <author><name>DJ Atom</name></author>
  <logo>https://example.com/atom.png</logo>
  <entry>
    <title>Session 42</title>
    <published>2025-11-10T12:00:00Z</published>
    <link rel="enclosure" type="audio/ogg" length="4096000" href="https://example.com/s42.ogg"/>
  </entry>
</feed>
''';

      final feed = PodcastSource.parseRssOrAtomXml(
        atom,
        'https://example.com/atom.xml',
      );
      expect(feed.title, 'Atom Radio');
      expect(feed.author, 'DJ Atom');
      expect(feed.episodes, hasLength(1));
      expect(feed.episodes.first.audioUrl, 'https://example.com/s42.ogg');
      expect(feed.episodes.first.mimeType, 'audio/ogg');
    });
  });
}
