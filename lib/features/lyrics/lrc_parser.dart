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
    this.offsetMs = 0,
    this.tempoScale = 1.0,
  });

  final List<LyricsLine> lines;
  final bool isSynced;
  final int offsetMs;
  final double tempoScale;

  bool get isEmpty => lines.isEmpty;
}

class LrcParser {
  static final _timeTagRegex =
      RegExp(r'\[(\d{1,3}):(\d{2})(?:[.:](\d{1,3}))?\]');
  static final _offsetRegex =
      RegExp(r'^\[offset:\s*([+-]?\d+)\s*\]$', caseSensitive: false);
  static final _scaleRegex =
      RegExp(r'^\[op_scale:\s*([0-9]+(?:\.[0-9]+)?)\s*\]$', caseSensitive: false);
  static final _metaTagRegex = RegExp(r'^\[[a-zA-Z_]+:.*\]$');

  static ParsedLyrics parse(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) {
      return const ParsedLyrics(lines: [], isSynced: false);
    }

    final rawLines = trimmed.split(RegExp(r'\r?\n'));
    var offsetMs = 0;
    var tempoScale = 1.0;

    // First pass: extract header tags ([offset:], [op_scale:]) anywhere in file
    for (final line in rawLines) {
      final t = line.trim();
      if (t.isEmpty) continue;
      final offMatch = _offsetRegex.firstMatch(t);
      if (offMatch != null) {
        offsetMs = int.tryParse(offMatch.group(1)!) ?? 0;
        continue;
      }
      final scaleMatch = _scaleRegex.firstMatch(t);
      if (scaleMatch != null) {
        final parsed = double.tryParse(scaleMatch.group(1)!);
        if (parsed != null && parsed >= 0.5 && parsed <= 2.0) {
          tempoScale = parsed;
        }
        continue;
      }
    }

    final syncedEntries = <LyricsLine>[];

    for (final line in rawLines) {
      final t = line.trim();
      if (t.isEmpty) continue;
      if (_offsetRegex.hasMatch(t) || _scaleRegex.hasMatch(t)) continue;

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
        final baseMs = mins * 60 * 1000 + secs * 1000 + ms;
        final scaledMs = (baseMs * tempoScale).round() - offsetMs;
        syncedEntries.add(
          LyricsLine(
            time: Duration(milliseconds: scaledMs < 0 ? 0 : scaledMs),
            text: text.isEmpty ? '♪' : text,
          ),
        );
      }
    }

    if (syncedEntries.isNotEmpty) {
      syncedEntries.sort((a, b) => a.time!.compareTo(b.time!));
      return ParsedLyrics(
        lines: syncedEntries,
        isSynced: true,
        offsetMs: offsetMs,
        tempoScale: tempoScale,
      );
    }

    final plain = rawLines
        .map((l) => l.trim())
        .where((l) =>
            l.isNotEmpty &&
            !_offsetRegex.hasMatch(l) &&
            !_scaleRegex.hasMatch(l))
        .map((l) => LyricsLine(time: null, text: l))
        .toList();
    return ParsedLyrics(lines: plain, isSynced: false);
  }

  /// Updates or inserts `[offset:]` and `[op_scale:]` metadata lines in raw LRC
  /// without modifying any lyric line text.
  static String withSyncTags(
    String raw, {
    required int offsetMs,
    required double tempoScale,
  }) {
    final safeScale = tempoScale.clamp(0.5, 2.0);
    final lines = raw.split(RegExp(r'\r?\n'));
    final kept = <String>[];
    for (final line in lines) {
      final t = line.trim();
      if (_offsetRegex.hasMatch(t) || _scaleRegex.hasMatch(t)) continue;
      kept.add(line);
    }

    final header = <String>[];
    if (offsetMs != 0) {
      header.add('[offset:$offsetMs]');
    }
    if ((safeScale - 1.0).abs() >= 0.005) {
      header.add('[op_scale:${safeScale.toStringAsFixed(3)}]');
    }
    if (header.isEmpty) return kept.join('\n').trim();
    return '${header.join('\n')}\n${kept.join('\n').trim()}';
  }

  /// Computes smooth speed-aware lyrics timeline position between discrete
  /// `just_audio` position ticks and compensates for ExoPlayer Sonic buffer
  /// latency whenever `playbackSpeed != 1.0`.
  static Duration effectiveLyricsPosition({
    required Duration anchorPosition,
    required Duration elapsedSinceAnchor,
    required double playbackSpeed,
    required bool isPlaying,
    Duration? duration,
  }) {
    final safeSpeed = playbackSpeed.clamp(0.5, 2.0);
    var ms = anchorPosition.inMilliseconds;
    if (isPlaying) {
      final clampedElapsedMs =
          elapsedSinceAnchor.inMilliseconds.clamp(0, 1500);
      ms += (clampedElapsedMs * safeSpeed).round();
      if ((safeSpeed - 1.0).abs() > 0.01) {
        final sonicLatencyMs = (95 / safeSpeed).round().clamp(50, 160);
        ms -= sonicLatencyMs;
      }
    }
    if (ms < 0) ms = 0;
    if (duration != null && duration.inMilliseconds > 0 && ms > duration.inMilliseconds) {
      ms = duration.inMilliseconds;
    }
    return Duration(milliseconds: ms);
  }

  /// Auto-scroll animation duration scaled naturally to playback speed.
  static Duration scrollDurationForSpeed(double playbackSpeed) {
    final safeSpeed = playbackSpeed.clamp(0.5, 2.0);
    return Duration(milliseconds: (240 / safeSpeed).round().clamp(110, 420));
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
