import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/providers.dart';
import '../../data/models/track.dart';
import '../../data/sources/metadata_reader.dart';
import 'lrc_parser.dart';

enum LyricsSourceKind { manual, localLrc, embedded, lrclib, none }

class LyricsResult {
  const LyricsResult({
    required this.raw,
    required this.parsed,
    required this.source,
  });

  final String raw;
  final ParsedLyrics parsed;
  final LyricsSourceKind source;
}

class LrclibFetchResult {
  const LrclibFetchResult({
    required this.raw,
    required this.isSynced,
    this.sourceDurationSec,
    this.autoTempoScale = 1.0,
  });

  final String raw;
  final bool isSynced;
  final double? sourceDurationSec;
  final double autoTempoScale;
}

final lrclibEnabledProvider =
    NotifierProvider<LrclibEnabledController, bool>(LrclibEnabledController.new);

class LrclibEnabledController extends Notifier<bool> {
  static const _prefKey = 'lrclib_enabled';

  @override
  bool build() {
    Future.microtask(_load);
    return false;
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    state = prefs.getBool(_prefKey) ?? false;
  }

  Future<void> setEnabled(bool value) async {
    state = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_prefKey, value);
  }
}

final lyricsServiceProvider = Provider<LyricsService>((ref) {
  return LyricsService(ref.watch(metadataReaderProvider));
});

class LyricsService {
  LyricsService(this._metadataReader);

  final MetadataReaderService _metadataReader;

  static const _headers = {'User-Agent': 'OpenPlayer/1.0.5'};

  Future<LyricsResult> loadLyrics(
    Track track, {
    required bool allowLrclib,
  }) async {
    // 1. Saved / manual override in local SQLite DB (instant offline)
    if (track.overrideLyrics != null &&
        track.overrideLyrics!.trim().isNotEmpty) {
      final raw = track.overrideLyrics!;
      return LyricsResult(
        raw: raw,
        parsed: LrcParser.parse(raw),
        source: LyricsSourceKind.manual,
      );
    }

    // 2. Local .lrc sidecar file
    if (track.path.isNotEmpty) {
      final lrcPath = '${p.withoutExtension(track.path)}.lrc';
      final lrcFile = File(lrcPath);
      if (await lrcFile.exists()) {
        try {
          final raw = await lrcFile.readAsString();
          if (raw.trim().isNotEmpty) {
            return LyricsResult(
              raw: raw,
              parsed: LrcParser.parse(raw),
              source: LyricsSourceKind.localLrc,
            );
          }
        } catch (_) {}
      }
    }

    // 3. Embedded USLT / Vorbis lyrics tag
    if (track.path.isNotEmpty) {
      final embedded = await _metadataReader.readEmbeddedLyrics(track.path);
      if (embedded != null && embedded.isNotEmpty) {
        return LyricsResult(
          raw: embedded,
          parsed: LrcParser.parse(embedded),
          source: LyricsSourceKind.embedded,
        );
      }
    }

    // 4. Optional LRCLIB lookup (off by default unless user enabled or tapped download)
    if (allowLrclib) {
      final online = await fetchFromLrclibDetailed(track);
      if (online != null && online.raw.isNotEmpty) {
        return LyricsResult(
          raw: online.raw,
          parsed: LrcParser.parse(online.raw),
          source: LyricsSourceKind.lrclib,
        );
      }
    }

    return const LyricsResult(
      raw: '',
      parsed: ParsedLyrics(lines: [], isSynced: false),
      source: LyricsSourceKind.none,
    );
  }

  Future<String?> fetchFromLrclib(Track track) async {
    final res = await fetchFromLrclibDetailed(track);
    return res?.raw;
  }

  /// Downloads lyrics from LRCLIB using exact `/api/get` first, then falling
  /// back to cleaned `/api/search` (handling Telegram `@channel`, `(Slowed)`,
  /// `(Sped Up)`, `(Official Audio)`, etc.). For pre-slowed / pre-sped-up MP3s,
  /// automatically embeds `[op_scale:...]` when track duration differs from
  /// LRCLIB's original duration so synced lyrics stay aligned end-to-end.
  Future<LrclibFetchResult?> fetchFromLrclibDetailed(Track track) async {
    final trackDurSec = track.durationMs / 1000.0;
    final knownArtist = track.artist != 'Неизвестный исполнитель' &&
        track.artist.trim().isNotEmpty;

    // 1. Exact /api/get lookup
    if (knownArtist) {
      final exact = await _queryGetEndpoint(
        artist: track.artist,
        title: track.title,
        durationSec: trackDurSec > 0 ? trackDurSec.round() : null,
      );
      if (exact != null) {
        return _finalizeFetch(exact, trackDurSec);
      }
    }

    // 2. Cleaned /api/search with cleaned title + artist
    final cleanTitle = cleanSearchTerm(track.title);
    final cleanArtist = knownArtist ? cleanSearchTerm(track.artist) : '';
    if (cleanTitle.isEmpty) return null;

    if (cleanArtist.isNotEmpty) {
      final candidates = await _querySearchEndpoint({
        'track_name': cleanTitle,
        'artist_name': cleanArtist,
      });
      final picked = _pickBestCandidate(
        candidates,
        cleanTitle: cleanTitle,
        cleanArtist: cleanArtist,
        trackDurSec: trackDurSec,
      );
      if (picked != null) {
        return _finalizeFetch(picked, trackDurSec);
      }
    }

    // 3. Broad /api/search?q=... fallback (great for unknown artist or combined filenames)
    final q = cleanArtist.isNotEmpty ? '$cleanArtist $cleanTitle' : cleanTitle;
    final broadCandidates = await _querySearchEndpoint({'q': q});
    final broadPicked = _pickBestCandidate(
      broadCandidates,
      cleanTitle: cleanTitle,
      cleanArtist: cleanArtist,
      trackDurSec: trackDurSec,
    );
    if (broadPicked != null) {
      return _finalizeFetch(broadPicked, trackDurSec);
    }
    return null;
  }

  Future<Map<String, dynamic>?> _queryGetEndpoint({
    required String artist,
    required String title,
    int? durationSec,
  }) async {
    try {
      final uri = Uri.https('lrclib.net', '/api/get', {
        'artist_name': artist,
        'track_name': title,
        if (durationSec != null && durationSec > 0)
          'duration': durationSec.toString(),
      });
      final resp = await http
          .get(uri, headers: _headers)
          .timeout(const Duration(seconds: 8));
      if (resp.statusCode != 200) return null;
      final data = jsonDecode(resp.body);
      if (data is Map<String, dynamic> && _hasLyrics(data)) {
        return data;
      }
    } catch (_) {}
    return null;
  }

  Future<List<Map<String, dynamic>>> _querySearchEndpoint(
    Map<String, String> params,
  ) async {
    try {
      final uri = Uri.https('lrclib.net', '/api/search', params);
      final resp = await http
          .get(uri, headers: _headers)
          .timeout(const Duration(seconds: 8));
      if (resp.statusCode != 200) return const [];
      final data = jsonDecode(resp.body);
      if (data is List) {
        return data
            .whereType<Map>()
            .map((m) => Map<String, dynamic>.from(m))
            .where(_hasLyrics)
            .toList();
      }
    } catch (_) {}
    return const [];
  }

  bool _hasLyrics(Map<String, dynamic> item) {
    final s = (item['syncedLyrics'] as String?)?.trim() ?? '';
    final p = (item['plainLyrics'] as String?)?.trim() ?? '';
    return s.isNotEmpty || p.isNotEmpty;
  }

  Map<String, dynamic>? _pickBestCandidate(
    List<Map<String, dynamic>> candidates, {
    required String cleanTitle,
    required String cleanArtist,
    required double trackDurSec,
  }) {
    if (candidates.isEmpty) return null;
    final normTitle = cleanTitle.toLowerCase();
    final normArtist = cleanArtist.toLowerCase();

    Map<String, dynamic>? best;
    var bestScore = -1e9;

    for (final c in candidates) {
      var score = 0.0;
      final synced = ((c['syncedLyrics'] as String?) ?? '').trim();
      if (synced.isNotEmpty) {
        score += 100.0;
      }
      final cTitle = ((c['trackName'] as String?) ?? '').toLowerCase();
      final cArtist = ((c['artistName'] as String?) ?? '').toLowerCase();
      if (cTitle == normTitle) {
        score += 40.0;
      } else if (cTitle.contains(normTitle) || normTitle.contains(cTitle)) {
        score += 20.0;
      }
      if (normArtist.isNotEmpty) {
        if (cArtist == normArtist) {
          score += 30.0;
        } else if (cArtist.contains(normArtist) ||
            normArtist.contains(cArtist)) {
          score += 15.0;
        }
      }
      final cDur = (c['duration'] as num?)?.toDouble();
      if (cDur != null && cDur > 0 && trackDurSec > 0) {
        final diff = (cDur - trackDurSec).abs();
        score -= (diff * 0.25).clamp(0.0, 25.0);
      }
      if (score > bestScore) {
        bestScore = score;
        best = c;
      }
    }
    return best;
  }

  LrclibFetchResult? _finalizeFetch(
    Map<String, dynamic> data,
    double trackDurSec,
  ) {
    final synced = (data['syncedLyrics'] as String?)?.trim();
    final plain = (data['plainLyrics'] as String?)?.trim();
    final sourceDur = (data['duration'] as num?)?.toDouble();

    if (synced != null && synced.isNotEmpty) {
      final scale = computeAutoTempoScale(
        trackDurationSec: trackDurSec,
        sourceDurationSec: sourceDur,
      );
      final finalRaw = (scale - 1.0).abs() >= 0.005
          ? LrcParser.withSyncTags(synced, offsetMs: 0, tempoScale: scale)
          : synced;
      return LrclibFetchResult(
        raw: finalRaw,
        isSynced: true,
        sourceDurationSec: sourceDur,
        autoTempoScale: scale,
      );
    }
    if (plain != null && plain.isNotEmpty) {
      return LrclibFetchResult(
        raw: plain,
        isSynced: false,
        sourceDurationSec: sourceDur,
      );
    }
    return null;
  }

  /// Strips Telegram channel tags, `(Slowed + Reverb)`, `(Sped Up)`, `[Official]`,
  /// etc. so LRCLIB search reliably finds the original song lyrics.
  @visibleForTesting
  static String cleanSearchTerm(String input) {
    var s = input;
    // Remove Telegram/social @handles and anything after them if trailing
    s = s.replaceAll(RegExp(r'@\S+'), ' ');
    // Remove bracketed modifiers like (Slowed + Reverb), [Official Audio], (Sped Up)
    s = s.replaceAll(
      RegExp(
        r'[\(\[\{][^)\]\}]*(slowed|sped\s*up|speed\s*up|reverb|nightcore|bass\s*boost|official|audio|video|lyrics?|remix|tik\s*tok|edit|prod\.|feat\.|ft\.)[^)\]\}]*[\)\]\}]',
        caseSensitive: false,
      ),
      ' ',
    );
    // Remove bare trailing modifiers like "- slowed", "slowed + reverb", "sped up"
    s = s.replaceAll(
      RegExp(
        r'\b(slowed(\s*\+\s*reverb)?|ultra\s*slowed|sped\s*up|speed\s*up|nightcore|reverb|bass\s*boosted)\b',
        caseSensitive: false,
      ),
      ' ',
    );
    s = s.replaceAll(RegExp(r'[\(\)\[\]]'), ' ');
    s = s.replaceAll(RegExp(r'\s+'), ' ').trim();
    s = s.replaceAll(RegExp(r'^[-–—\s]+|[-–—\s]+$'), '').trim();
    return s;
  }

  /// Computes automatic LRC tempo scaling when a local audio file is a slowed
  /// or sped-up version compared to the original duration reported by LRCLIB.
  @visibleForTesting
  static double computeAutoTempoScale({
    required double trackDurationSec,
    required double? sourceDurationSec,
  }) {
    if (sourceDurationSec == null ||
        sourceDurationSec < 20 ||
        trackDurationSec < 20) {
      return 1.0;
    }
    final ratio = trackDurationSec / sourceDurationSec;
    // Only auto-scale when clearly slowed/sped-up (>4.5% difference) within sane bounds
    if ((ratio - 1.0).abs() >= 0.045 && ratio >= 0.60 && ratio <= 1.65) {
      return double.parse(ratio.toStringAsFixed(3));
    }
    return 1.0;
  }
}
