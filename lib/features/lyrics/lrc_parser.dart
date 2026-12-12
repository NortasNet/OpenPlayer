class LyricsLine {
  const LyricsLine({
    required this.time,
    required this.text,
  });

  final Duration? time;
  final String text;
}

class ParsedLyrics {
  const ParsedLyrics({
    required this.lines,
    required this.isSynced,
  });

  final List<LyricsLine> lines;
  final bool isSynced;

  bool get isEmpty => lines.isEmpty;
}

class LrcParser {
  static final _timeTagRegex = RegExp(r'\[(\d{1,3}):(\d{2})(?:[.:](\d{1,3}))?\]');
  static final _offsetRegex = RegExp(r'^\[offset:\s*([+-]?\d+)\s*\]$', caseSensitive: false);
  static final _metaTagRegex = RegExp(r'^\[[a-zA-Z]+:.*\]$');

  static ParsedLyrics parse(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) {
      return const ParsedLyrics(lines: [], isSynced: false);
    }

    final rawLines = trimmed.split(RegExp(r'\r?\n'));
    var offsetMs = 0;
    final syncedEntries = <LyricsLine>[];

    for (final line in rawLines) {
      final t = line.trim();
      if (t.isEmpty) continue;

      final offMatch = _offsetRegex.firstMatch(t);
      if (offMatch != null) {
        offsetMs = int.tryParse(offMatch.group(1)!) ?? 0;
        continue;
      }

      final matches = _timeTagRegex.allMatches(t).toList();
      if (matches.isEmpty) {
        if (_metaTagRegex.hasMatch(t)) continue;
        continue;
      }

      final text = t.replaceAll(_timeTagRegex, '').trim();
      for (final m in matches) {
        final mins = int.parse(m.group(1)!);
        final secs = int.parse(m.group(2)!);
        final fracStr = m.group(3);
        var ms = 0;
        if (fracStr != null) {
          if (fracStr.length == 1) {
            ms = int.parse(fracStr) * 100;
          } else if (fracStr.length == 2) {
            ms = int.parse(fracStr) * 10;
          } else {
            ms = int.parse(fracStr.substring(0, 3));
          }
        }
        final totalMs = (mins * 60 * 1000 + secs * 1000 + ms) - offsetMs;
        syncedEntries.add(
          LyricsLine(
            time: Duration(milliseconds: totalMs < 0 ? 0 : totalMs),
            text: text.isEmpty ? '♪' : text,
          ),
        );
      }
    }

    if (syncedEntries.isNotEmpty) {
      syncedEntries.sort((a, b) => a.time!.compareTo(b.time!));
      return ParsedLyrics(lines: syncedEntries, isSynced: true);
    }

    final plain = rawLines
        .map((l) => l.trim())
        .where((l) => l.isNotEmpty)
        .map((l) => LyricsLine(time: null, text: l))
        .toList();
    return ParsedLyrics(lines: plain, isSynced: false);
  }

  static int activeLineIndex(List<LyricsLine> lines, Duration position) {
    if (lines.isEmpty) return -1;
    var active = -1;
    for (var i = 0; i < lines.length; i++) {
      final t = lines[i].time;
      if (t == null) continue;
      if (t <= position) {
        active = i;
      } else {
        break;
      }
    }
    return active;
  }
}
