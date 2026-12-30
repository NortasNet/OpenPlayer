import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:just_audio/just_audio.dart' as ja;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/providers.dart';
import '../../data/models/track.dart';
import '../library/library_controller.dart';
import 'models/download_models.dart';
import 'sources/direct_url_source.dart';

class DownloadsState {
  const DownloadsState({
    this.tasks = const [],
    this.subscriptions = const [],
    this.jamendoClientId = '',
    this.previewingUrl,
    this.previewLoading = false,
  });

  final List<DownloadTask> tasks;
  final List<PodcastFeed> subscriptions;
  final String jamendoClientId;
  final String? previewingUrl;
  final bool previewLoading;

  int get activeCount => tasks.where((t) => t.isActive).length;

  DownloadTask? taskForUrl(String audioUrl) {
    for (final t in tasks) {
      if (t.item.audioUrl == audioUrl) return t;
    }
    return null;
  }

  bool isSubscribed(String feedUrl) {
    final norm = feedUrl.trim().toLowerCase();
    return subscriptions.any((s) => s.feedUrl.trim().toLowerCase() == norm);
  }

  DownloadsState copyWith({
    List<DownloadTask>? tasks,
    List<PodcastFeed>? subscriptions,
    String? jamendoClientId,
    String? previewingUrl,
    bool clearPreviewingUrl = false,
    bool? previewLoading,
  }) {
    return DownloadsState(
      tasks: tasks ?? this.tasks,
      subscriptions: subscriptions ?? this.subscriptions,
      jamendoClientId: jamendoClientId ?? this.jamendoClientId,
      previewingUrl:
          clearPreviewingUrl ? null : (previewingUrl ?? this.previewingUrl),
      previewLoading: previewLoading ?? this.previewLoading,
    );
  }
}

final downloadControllerProvider =
    NotifierProvider<DownloadController, DownloadsState>(
  DownloadController.new,
);

class DownloadController extends Notifier<DownloadsState> {
  static const _prefHistory = 'openplayer_download_history_v1';
  static const _prefSubscriptions = 'openplayer_podcast_subscriptions_v1';
  static const _prefJamendoClientId = 'openplayer_jamendo_client_id';
  static const _maxHistory = 100;

  final Map<String, http.Client> _activeClients = {};
  final Set<String> _cancelledIds = {};
  ja.AudioPlayer? _previewPlayer;
  StreamSubscription<ja.PlayerState>? _previewSub;

  @override
  DownloadsState build() {
    ref.onDispose(() {
      for (final c in _activeClients.values) {
        c.close();
      }
      _activeClients.clear();
      _previewSub?.cancel();
      _previewPlayer?.dispose();
    });
    Future.microtask(_loadPersisted);
    return const DownloadsState();
  }

  Future<void> _loadPersisted() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final historyRaw = prefs.getString(_prefHistory);
      final subsRaw = prefs.getString(_prefSubscriptions);
      final jamendoId = prefs.getString(_prefJamendoClientId) ?? '';

      var tasks = const <DownloadTask>[];
      if (historyRaw != null && historyRaw.isNotEmpty) {
        final list = jsonDecode(historyRaw);
        if (list is List) {
          tasks = list
              .whereType<Map>()
              .map((m) => DownloadTask.fromJson(Map<String, dynamic>.from(m)))
              .toList();
        }
      }

      var subs = const <PodcastFeed>[];
      if (subsRaw != null && subsRaw.isNotEmpty) {
        final list = jsonDecode(subsRaw);
        if (list is List) {
          subs = list
              .whereType<Map>()
              .map(
                (m) => PodcastFeed.fromSubscriptionJson(
                  Map<String, dynamic>.from(m),
                ),
              )
              .where((f) => f.feedUrl.isNotEmpty)
              .toList();
        }
      }

      state = state.copyWith(
        tasks: tasks,
        subscriptions: subs,
        jamendoClientId: jamendoId,
      );
    } catch (_) {}
  }

  Future<void> _persistHistory() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final trimmed = state.tasks.take(_maxHistory).toList();
      final encoded = jsonEncode(trimmed.map((t) => t.toJson()).toList());
      await prefs.setString(_prefHistory, encoded);
    } catch (_) {}
  }

  Future<void> _persistSubscriptions() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final encoded = jsonEncode(
        state.subscriptions.map((s) => s.toSubscriptionJson()).toList(),
      );
      await prefs.setString(_prefSubscriptions, encoded);
    } catch (_) {}
  }

  Future<void> setJamendoClientId(String id) async {
    final trimmed = id.trim();
    state = state.copyWith(jamendoClientId: trimmed);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_prefJamendoClientId, trimmed);
    } catch (_) {}
  }

  Future<void> toggleSubscription(PodcastFeed feed) async {
    final norm = feed.feedUrl.trim().toLowerCase();
    final exists =
        state.subscriptions.any((s) => s.feedUrl.trim().toLowerCase() == norm);
    final next = exists
        ? state.subscriptions
            .where((s) => s.feedUrl.trim().toLowerCase() != norm)
            .toList()
        : [feed, ...state.subscriptions];
    state = state.copyWith(subscriptions: next);
    await _persistSubscriptions();
  }

  Future<void> togglePreview(RemoteAudioItem item) async {
    if (state.previewingUrl == item.audioUrl) {
      await stopPreview();
      return;
    }

    await stopPreview();
    state = state.copyWith(
      previewingUrl: item.audioUrl,
      previewLoading: true,
    );

    try {
      // Pause main playback so preview audio never overlaps
      final handler = ref.read(audioHandlerProvider);
      if (handler.isPlaying) {
        await handler.pause();
      }

      final player = _previewPlayer ??= ja.AudioPlayer();
      _previewSub?.cancel();
      _previewSub = player.playerStateStream.listen((ps) {
        if (ps.processingState == ja.ProcessingState.completed) {
          state = state.copyWith(
            clearPreviewingUrl: true,
            previewLoading: false,
          );
        }
      });

      await player.setUrl(
        item.audioUrl,
        headers: const {'User-Agent': DirectUrlSource.userAgent},
      );
      if (state.previewingUrl != item.audioUrl) return;
      state = state.copyWith(previewLoading: false);
      unawaited(player.play());
    } catch (_) {
      state = state.copyWith(
        clearPreviewingUrl: true,
        previewLoading: false,
      );
    }
  }

  Future<void> stopPreview() async {
    state = state.copyWith(
      clearPreviewingUrl: true,
      previewLoading: false,
    );
    try {
      await _previewPlayer?.stop();
    } catch (_) {}
  }

  Future<String> enqueue(RemoteAudioItem item) async {
    // Avoid duplicating an already active download for the same URL
    for (final existing in state.tasks) {
      if (existing.item.audioUrl == item.audioUrl && existing.isActive) {
        return existing.id;
      }
    }

    final now = DateTime.now().millisecondsSinceEpoch;
    final id = 'dl_${now}_${item.audioUrl.hashCode.abs()}';
    final task = DownloadTask(
      id: id,
      item: item,
      status: DownloadStatus.queued,
      totalBytes: item.fileSizeBytes,
      createdAtMs: now,
    );

    state = state.copyWith(
      tasks: [task, ...state.tasks].take(_maxHistory).toList(),
    );
    unawaited(_persistHistory());
    unawaited(_executeDownload(id));
    return id;
  }

  Future<void> enqueueAll(List<RemoteAudioItem> items) async {
    for (final item in items) {
      await enqueue(item);
    }
  }

  void cancel(String taskId) {
    _cancelledIds.add(taskId);
    final client = _activeClients.remove(taskId);
    client?.close();
    _updateTask(
      taskId,
      (t) => t.copyWith(status: DownloadStatus.cancelled, clearError: true),
    );
    unawaited(_persistHistory());
  }

  void retry(String taskId) {
    final existing = state.tasks.where((t) => t.id == taskId).firstOrNull;
    if (existing == null || existing.isActive) return;
    _cancelledIds.remove(taskId);
    _updateTask(
      taskId,
      (t) => t.copyWith(
        status: DownloadStatus.queued,
        receivedBytes: 0,
        clearError: true,
      ),
    );
    unawaited(_executeDownload(taskId));
  }

  void removeTask(String taskId) {
    if (_activeClients.containsKey(taskId)) {
      cancel(taskId);
    }
    state = state.copyWith(
      tasks: state.tasks.where((t) => t.id != taskId).toList(),
    );
    unawaited(_persistHistory());
  }

  void clearFinishedHistory() {
    state = state.copyWith(
      tasks: state.tasks.where((t) => t.isActive).toList(),
    );
    unawaited(_persistHistory());
  }

  void _updateTask(
    String taskId,
    DownloadTask Function(DownloadTask current) transform,
  ) {
    final idx = state.tasks.indexWhere((t) => t.id == taskId);
    if (idx < 0) return;
    final list = List<DownloadTask>.from(state.tasks);
    list[idx] = transform(list[idx]);
    state = state.copyWith(tasks: list);
  }

  Future<void> _executeDownload(String taskId) async {
    final task = state.tasks.where((t) => t.id == taskId).firstOrNull;
    if (task == null) return;
    final item = task.item;

    final uri = DirectUrlSource.parseValidHttpUri(item.audioUrl);
    if (uri == null) {
      _updateTask(
        taskId,
        (t) => t.copyWith(
          status: DownloadStatus.failed,
          error: 'Некорректная ссылка',
        ),
      );
      unawaited(_persistHistory());
      return;
    }

    final client = http.Client();
    _activeClients[taskId] = client;
    File? tempFile;

    try {
      _updateTask(
        taskId,
        (t) => t.copyWith(
          status: DownloadStatus.downloading,
          receivedBytes: 0,
          clearError: true,
        ),
      );

      final req = http.Request('GET', uri)
        ..headers['User-Agent'] = DirectUrlSource.userAgent
        ..followRedirects = true;
      final res = await client.send(req).timeout(const Duration(seconds: 30));

      if (_cancelledIds.contains(taskId)) return;

      if (res.statusCode < 200 || res.statusCode >= 300) {
        await res.stream.drain<void>();
        throw Exception('Сервер вернул HTTP ${res.statusCode}');
      }

      final ct = (res.headers['content-type'] ?? '').toLowerCase();
      if (ct.contains('text/html')) {
        await res.stream.drain<void>();
        throw Exception('Ссылка ведёт на HTML-страницу, а не на аудиофайл');
      }

      final totalBytes = res.contentLength ?? item.fileSizeBytes;
      final finalUri = res.request?.url ?? uri;
      final mime = DirectUrlSource.mimeFromExtOrHeader(
        item.suggestedFileName ?? finalUri.toString(),
        res.headers['content-type'] ?? item.mimeType,
      );
      final ext = DirectUrlSource.extFromMimeOrUrl(
        item.suggestedFileName ?? finalUri.toString(),
        res.headers['content-type'] ?? mime,
      );
      final fileName = item.suggestedFileName != null &&
              item.suggestedFileName!.trim().isNotEmpty
          ? DirectUrlSource.sanitizeFileName(
              item.suggestedFileName!,
              fallbackExt: ext,
            )
          : DirectUrlSource.deriveFileName(
              finalUri,
              contentDisposition: res.headers['content-disposition'],
              contentType: res.headers['content-type'] ?? mime,
            );

      final tmpDir = await getTemporaryDirectory();
      tempFile = File(p.join(tmpDir.path, 'op_dl_$taskId$ext'));
      final sink = tempFile.openWrite();

      var received = 0;
      var lastEmitMs = 0;
      try {
        await for (final chunk in res.stream) {
          if (_cancelledIds.contains(taskId)) {
            await sink.close();
            try {
              if (await tempFile.exists()) await tempFile.delete();
            } catch (_) {}
            return;
          }
          sink.add(chunk);
          received += chunk.length;
          final nowMs = DateTime.now().millisecondsSinceEpoch;
          if (nowMs - lastEmitMs >= 160) {
            lastEmitMs = nowMs;
            _updateTask(
              taskId,
              (t) => t.copyWith(
                receivedBytes: received,
                totalBytes: totalBytes > 0 ? totalBytes : t.totalBytes,
              ),
            );
          }
        }
        await sink.flush();
      } finally {
        await sink.close();
      }

      if (_cancelledIds.contains(taskId)) {
        try {
          if (await tempFile.exists()) await tempFile.delete();
        } catch (_) {}
        return;
      }

      if (received < 1024) {
        throw Exception('Файл слишком маленький или повреждён ($received Б)');
      }

      _updateTask(
        taskId,
        (t) => t.copyWith(
          status: DownloadStatus.saving,
          receivedBytes: received,
          totalBytes: received,
        ),
      );

      final saved = await ref.read(mediaScannerProvider).saveDownloadedAudio(
            tempPath: tempFile.path,
            fileName: fileName,
            mimeType: mime,
            title: item.title,
            artist: item.artist,
            album: item.album,
          );

      if (saved == null) {
        throw Exception('Не удалось сохранить аудиофайл в Music/OpenPlayer');
      }

      String? trackKey;
      String? coverPath;
      if (saved.path.isNotEmpty && saved.size > 0) {
        trackKey = computeTrackKey(saved.path, saved.size);
        coverPath = await _downloadCoverIfPresent(
          item.coverUrl,
          trackKey,
        );
        await ref.read(libraryRepositoryProvider).saveTrackOverride(
              trackKey: trackKey,
              title: item.title,
              artist: item.artist,
              album: item.album.isNotEmpty ? item.album : 'OpenPlayer',
              coverPath: coverPath,
              keepExistingCoverIfNull: true,
              keepExistingLyricsIfNull: true,
              keepExistingBgIfNull: true,
            );
        ref.read(metadataReaderProvider).invalidateCoverCache(trackKey);
      }

      await ref.read(libraryControllerProvider.notifier).scanLibrary();

      // If scan found the newly saved track by path with a different key, mirror override
      if (saved.path.isNotEmpty) {
        final matched = ref
            .read(libraryControllerProvider)
            .allTracks
            .where((t) => t.path == saved.path)
            .firstOrNull;
        if (matched != null && matched.key != trackKey) {
          trackKey = matched.key;
          await ref.read(libraryRepositoryProvider).saveTrackOverride(
                trackKey: trackKey,
                title: item.title,
                artist: item.artist,
                album: item.album.isNotEmpty ? item.album : 'OpenPlayer',
                coverPath: coverPath,
                keepExistingCoverIfNull: true,
                keepExistingLyricsIfNull: true,
                keepExistingBgIfNull: true,
              );
          ref.read(metadataReaderProvider).invalidateCoverCache(trackKey);
          await ref.read(libraryControllerProvider.notifier).reloadFromDb();
        }
      }

      _updateTask(
        taskId,
        (t) => t.copyWith(
          status: DownloadStatus.completed,
          receivedBytes: received,
          totalBytes: received,
          savedPath: saved.path,
          trackKey: trackKey,
          clearError: true,
        ),
      );
      unawaited(_persistHistory());
    } catch (e) {
      if (_cancelledIds.contains(taskId)) return;
      try {
        if (tempFile != null && await tempFile.exists()) {
          await tempFile.delete();
        }
      } catch (_) {}
      _updateTask(
        taskId,
        (t) => t.copyWith(
          status: DownloadStatus.failed,
          error: e.toString().replaceFirst('Exception: ', ''),
        ),
      );
      unawaited(_persistHistory());
    } finally {
      _activeClients.remove(taskId);
      _cancelledIds.remove(taskId);
      client.close();
    }
  }

  Future<String?> _downloadCoverIfPresent(
    String? coverUrl,
    String trackKey,
  ) async {
    if (coverUrl == null || coverUrl.trim().isEmpty) return null;
    final uri = DirectUrlSource.parseValidHttpUri(coverUrl);
    if (uri == null) return null;
    try {
      final res = await http
          .get(uri, headers: const {'User-Agent': DirectUrlSource.userAgent})
          .timeout(const Duration(seconds: 10));
      if (res.statusCode != 200 || res.bodyBytes.length < 128) return null;
      final ct = (res.headers['content-type'] ?? '').toLowerCase();
      if (ct.isNotEmpty && !ct.startsWith('image/')) return null;

      final supportDir = await getApplicationSupportDirectory();
      final coverDir = Directory(p.join(supportDir.path, 'covers'));
      if (!await coverDir.exists()) {
        await coverDir.create(recursive: true);
      }
      final ext = ct.contains('png') ? '.png' : '.jpg';
      final file = File(p.join(coverDir.path, 'dl_$trackKey$ext'));
      await file.writeAsBytes(res.bodyBytes, flush: true);
      return file.path;
    } catch (_) {
      return null;
    }
  }
}
