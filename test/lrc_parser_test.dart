import 'package:flutter_test/flutter_test.dart';
import 'package:open_player/features/lyrics/lrc_parser.dart';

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
}
