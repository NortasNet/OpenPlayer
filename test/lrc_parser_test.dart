import 'package:flutter_test/flutter_test.dart';
import 'package:open_player/features/lyrics/lrc_parser.dart';
import 'package:open_player/features/lyrics/lyrics_service.dart';

void main() {
  group('LrcParser', () {
    test('parses [mm:ss.xx], [mm:ss], multiple timestamps, and [offset:]', () {
      const sample = '''
[ti:Test Song]
[ar:OpenPlayer]
[offset:500]
[00:05.00]First line
[00:10.50][00:20.00]Chorus line
[00:15]Bridge line
''';

      final parsed = LrcParser.parse(sample);
      expect(parsed.isSynced, isTrue);
      expect(parsed.offsetMs, 500);
      expect(parsed.tempoScale, 1.0);
      expect(parsed.lines.length, 4);

      // [00:05.00] - 500ms offset = 4500ms
      expect(parsed.lines[0].time, const Duration(milliseconds: 4500));
      expect(parsed.lines[0].text, 'First line');

      // [00:10.50] - 500ms = 10000ms
      expect(parsed.lines[1].time, const Duration(milliseconds: 10000));
      expect(parsed.lines[1].text, 'Chorus line');

      // [00:15] - 500ms = 14500ms
      expect(parsed.lines[2].time, const Duration(milliseconds: 14500));
      expect(parsed.lines[2].text, 'Bridge line');

      // [00:20.00] - 500ms = 19500ms
      expect(parsed.lines[3].time, const Duration(milliseconds: 19500));
      expect(parsed.lines[3].text, 'Chorus line');
    });

    test('supports [op_scale:] tempo scaling and withSyncTags round-trip', () {
      const base = '''
[00:10.00]Verse one
[00:20.00]Verse two
''';
      final stretched = LrcParser.withSyncTags(
        base,
        offsetMs: -250,
        tempoScale: 1.25,
      );
      final parsed = LrcParser.parse(stretched);
      expect(parsed.isSynced, isTrue);
      expect(parsed.offsetMs, -250);
      expect(parsed.tempoScale, closeTo(1.25, 0.001));
      // 10000 * 1.25 - (-250) = 12750ms
      expect(parsed.lines[0].time, const Duration(milliseconds: 12750));
      // 20000 * 1.25 - (-250) = 25250ms
      expect(parsed.lines[1].time, const Duration(milliseconds: 25250));

      final reset = LrcParser.withSyncTags(
        stretched,
        offsetMs: 0,
        tempoScale: 1.0,
      );
      expect(reset.contains('[offset:'), isFalse);
      expect(reset.contains('[op_scale:'), isFalse);
      final reparsed = LrcParser.parse(reset);
      expect(reparsed.lines[0].time, const Duration(milliseconds: 10000));
    });

    test('effectiveLyricsPosition scales elapsed time by playbackSpeed', () {
      // Normal 1.0x speed: 10000 + 200 * 1.0 = 10200ms
      final p1 = LrcParser.effectiveLyricsPosition(
        anchorPosition: const Duration(seconds: 10),
        elapsedSinceAnchor: const Duration(milliseconds: 200),
        playbackSpeed: 1.0,
        isPlaying: true,
      );
      expect(p1, const Duration(milliseconds: 10200));

      // Slowed 0.75x: advances slower (200 * 0.75 = 150ms) and subtracts Sonic buffer latency
      final pSlow = LrcParser.effectiveLyricsPosition(
        anchorPosition: const Duration(seconds: 10),
        elapsedSinceAnchor: const Duration(milliseconds: 200),
        playbackSpeed: 0.75,
        isPlaying: true,
      );
      expect(pSlow.inMilliseconds, lessThan(p1.inMilliseconds));

      // Sped up 1.5x: advances faster than normal when elapsed is large enough
      final pFast = LrcParser.effectiveLyricsPosition(
        anchorPosition: const Duration(seconds: 10),
        elapsedSinceAnchor: const Duration(milliseconds: 400),
        playbackSpeed: 1.5,
        isPlaying: true,
      );
      expect(pFast.inMilliseconds, greaterThan(10400));

      // Paused stays strictly at anchor
      final pPaused = LrcParser.effectiveLyricsPosition(
        anchorPosition: const Duration(seconds: 10),
        elapsedSinceAnchor: const Duration(milliseconds: 500),
        playbackSpeed: 0.8,
        isPlaying: false,
      );
      expect(pPaused, const Duration(seconds: 10));
    });

    test('falls back to unsynced plain lines when no timestamps exist', () {
      const sample = 'Line one\n\nLine two\nLine three';
      final parsed = LrcParser.parse(sample);
      expect(parsed.isSynced, isFalse);
      expect(parsed.lines.map((e) => e.text).toList(), [
        'Line one',
        'Line two',
        'Line three',
      ]);
      expect(parsed.lines.every((e) => e.time == null), isTrue);
    });

    test('activeLineIndex tracks playback position', () {
      final parsed = LrcParser.parse('''
[00:05.00]A
[00:12.00]B
[00:20.00]C
''');
      expect(
        LrcParser.activeLineIndex(parsed.lines, const Duration(seconds: 2)),
        -1,
      );
      expect(
        LrcParser.activeLineIndex(parsed.lines, const Duration(seconds: 6)),
        0,
      );
      expect(
        LrcParser.activeLineIndex(parsed.lines, const Duration(seconds: 12)),
        1,
      );
      expect(
        LrcParser.activeLineIndex(parsed.lines, const Duration(seconds: 30)),
        2,
      );
    });
  });

  group('LyricsService query cleaning & auto tempo scale', () {
    test('cleans slowed/sped-up/channel tags from track titles and artists', () {
      expect(
        LyricsService.cleanSearchTerm('LOVESHOTS (Slowed + Reverb) @ChannelName'),
        'LOVESHOTS',
      );
      expect(
        LyricsService.cleanSearchTerm('Song Name [Official Audio] (Sped Up)'),
        'Song Name',
      );
      expect(
        LyricsService.cleanSearchTerm('XANAKIN SKYWOK @КаналМузыки'),
        'XANAKIN SKYWOK',
      );
    });

    test('computes auto tempo scale for pre-slowed / pre-sped-up MP3s', () {
      // Normal track within ±4.5% -> untouched 1.0
      expect(
        LyricsService.computeAutoTempoScale(
          trackDurationSec: 182,
          sourceDurationSec: 180,
        ),
        1.0,
      );
      // Slowed MP3 (225s vs 180s original) -> 1.25x stretch
      expect(
        LyricsService.computeAutoTempoScale(
          trackDurationSec: 225,
          sourceDurationSec: 180,
        ),
        closeTo(1.25, 0.001),
      );
      // Sped up MP3 (144s vs 180s original) -> 0.80x compress
      expect(
        LyricsService.computeAutoTempoScale(
          trackDurationSec: 144,
          sourceDurationSec: 180,
        ),
        closeTo(0.8, 0.001),
      );
    });
  });
}
