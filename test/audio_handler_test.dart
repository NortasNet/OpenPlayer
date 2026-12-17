import 'dart:io';
import 'package:audio_service/audio_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:just_audio/just_audio.dart';
import 'package:open_player/audio/open_audio_handler.dart';
import 'package:open_player/data/models/track.dart';
import 'package:open_player/data/sources/metadata_reader.dart';
import 'package:rxdart/rxdart.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeEngine implements AudioPlaybackEngine {
  final _pos = BehaviorSubject<Duration>.seeded(Duration.zero);
  final _dur = BehaviorSubject<Duration?>.seeded(const Duration(minutes: 3));
  final _playing = BehaviorSubject<bool>.seeded(false);
  final _index = BehaviorSubject<int?>.seeded(null);
  final _state =
      BehaviorSubject<ProcessingState>.seeded(ProcessingState.idle);
  final _sessions = BehaviorSubject<List<int>>.seeded(const []);
  final _activeSid = BehaviorSubject<int?>.seeded(null);

  List<Track> _tracks = const [];
  double speed = 1.0;
  double pitch = 1.0;
  double volume = 1.0;
  LoopMode loopMode = LoopMode.off;
  bool shuffle = false;

  @override
  Stream<Duration> get positionStream => _pos.stream;
  @override
  Stream<Duration?> get durationStream => _dur.stream;
  @override
  Stream<bool> get playingStream => _playing.stream;
  @override
  Stream<int?> get currentIndexStream => _index.stream;
  @override
  Stream<ProcessingState> get processingStateStream => _state.stream;
  @override
  Stream<List<int>> get sessionIdsStream => _sessions.stream;
  @override
  Stream<int?> get activeSessionIdStream => _activeSid.stream;

  @override
  List<int> get currentSessionIds => _sessions.value;
  @override
  int? get activeSessionId => _activeSid.value;
  @override
  Duration get position => _pos.value;
  @override
  Duration? get duration => _dur.value;
  @override
  bool get playing => _playing.value;
  @override
  int? get currentIndex => _index.value;
  @override
  ProcessingState get processingState => _state.value;

  @override
  Future<void> setQueue(
    List<Track> tracks, {
    int initialIndex = 0,
    Duration initialPosition = Duration.zero,
  }) async {
    _tracks = tracks;
    _index.add(initialIndex);
    _pos.add(initialPosition);
    _dur.add(tracks[initialIndex].duration);
    _state.add(ProcessingState.ready);
  }

  @override
  Future<void> play() async {
    _state.add(ProcessingState.ready);
    _playing.add(true);
  }

  @override
  Future<void> pause() async {
    _playing.add(false);
  }

  @override
  Future<void> stop() async {
    _playing.add(false);
    _state.add(ProcessingState.idle);
  }

  @override
  Future<void> seek(Duration position, {int? index}) async {
    if (index != null && index >= 0 && index < _tracks.length) {
      _index.add(index);
      _dur.add(_tracks[index].duration);
    }
    _pos.add(position);
  }

  @override
  Future<void> seekToNext() async {
    if (_tracks.isEmpty) return;
    final next = ((_index.value ?? 0) + 1) % _tracks.length;
    _index.add(next);
    _pos.add(Duration.zero);
    _dur.add(_tracks[next].duration);
  }

  @override
  Future<void> seekToPrevious() async {
    if (_tracks.isEmpty) return;
    final prev = ((_index.value ?? 0) - 1 + _tracks.length) % _tracks.length;
    _index.add(prev);
    _pos.add(Duration.zero);
    _dur.add(_tracks[prev].duration);
  }

  @override
  Future<void> setLoopMode(LoopMode mode) async => loopMode = mode;

  @override
  Future<void> setShuffleModeEnabled(bool enabled) async => shuffle = enabled;

  @override
  Future<void> setVolume(double v) async => volume = v;

  @override
  Future<void> setSpeed(double s) async => speed = s;

  @override
  Future<void> setPitch(double p) async => pitch = p;

  @override
  Future<void> dispose() async {
    await _pos.close();
    await _dur.close();
    await _playing.close();
    await _index.close();
    await _state.close();
    await _sessions.close();
    await _activeSid.close();
  }
}

class _FakeMetadataReader extends MetadataReaderService {
  _FakeMetadataReader({required this.defaultArtPath, this.videoThumbPath});

  final String defaultArtPath;
  final String? videoThumbPath;

  @override
  String? getCachedDefaultArtSync(int seedArgb, int accentArgb) =>
      defaultArtPath;

  @override
  Future<String?> getDefaultArtPath(int seedArgb, int accentArgb) async =>
      defaultArtPath;

  @override
  String? getCachedVideoThumbSync(String videoPath) => videoThumbPath;

  @override
  Future<String?> getVideoThumbnailPath(String videoPath) async =>
      videoThumbPath;
}

Track _track(String key, String title, {String? overrideBgPath}) {
  return Track(
    key: key,
    mediaStoreId: key.hashCode,
    uri: '',
    path: '/storage/emulated/0/Music/$key.mp3',
    folder: '/storage/emulated/0/Music',
    rawTitle: title,
    rawArtist: 'Artist $key',
    rawAlbum: 'Album $key',
    albumId: 0,
    durationMs: 180000,
    size: 1024,
    mime: 'audio/mpeg',
    dateAdded: 0,
    overrideBgPath: overrideBgPath,
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tempDir;
  late File defaultArtFile;
  late File trackBgImageFile;
  late File trackBgVideoFile;
  late File videoThumbFile;
  late File globalBgImageFile;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    tempDir = await Directory.systemTemp.createTemp('openplayer_handler_test_');
    defaultArtFile = await File('${tempDir.path}/default_bg.png')
        .writeAsBytes(List<int>.filled(64, 1));
    trackBgImageFile = await File('${tempDir.path}/track_bg.jpg')
        .writeAsBytes(List<int>.filled(64, 2));
    trackBgVideoFile = await File('${tempDir.path}/track_bg.mp4')
        .writeAsBytes(List<int>.filled(64, 3));
    videoThumbFile = await File('${tempDir.path}/vid_thumb.jpg')
        .writeAsBytes(List<int>.filled(64, 4));
    globalBgImageFile = await File('${tempDir.path}/global_bg.jpg')
        .writeAsBytes(List<int>.filled(64, 5));
  });

  tearDown(() async {
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  test('pause and resume toggles playing state and controls cleanly', () async {
    final engine = _FakeEngine();
    final reader = _FakeMetadataReader(defaultArtPath: defaultArtFile.path);
    final handler = OpenAudioHandler(reader, engine: engine);

    await handler.playQueue([_track('a', 'Song A'), _track('b', 'Song B')]);
    expect(handler.isPlaying, isTrue);
    expect(handler.playbackState.value.playing, isTrue);
    expect(handler.playbackState.value.controls, contains(MediaControl.pause));

    await handler.pause();
    expect(handler.isPlaying, isFalse);
    expect(handler.playbackState.value.playing, isFalse);
    expect(handler.playbackState.value.controls, contains(MediaControl.play));

    await handler.play();
    expect(handler.isPlaying, isTrue);
    expect(handler.playbackState.value.playing, isTrue);
    expect(handler.playbackState.value.controls, contains(MediaControl.pause));

    await handler.disposeHandler();
  });

  test('seek, skipToNext, skipToPrevious, fastForward and rewind resume from pause', () async {
    final engine = _FakeEngine();
    final reader = _FakeMetadataReader(defaultArtPath: defaultArtFile.path);
    final handler = OpenAudioHandler(reader, engine: engine);

    await handler.playQueue([_track('a', 'Song A'), _track('b', 'Song B')]);

    // Seek while paused -> resumes
    await handler.pause();
    expect(handler.isPlaying, isFalse);
    await handler.seek(const Duration(seconds: 42));
    expect(handler.currentPosition, const Duration(seconds: 42));
    expect(handler.isPlaying, isTrue);

    // skipToNext while paused -> advances & resumes
    await handler.pause();
    await handler.skipToNext();
    expect(handler.currentIndex, 1);
    expect(handler.isPlaying, isTrue);

    // skipToPrevious while paused -> restarts/goes back & resumes
    await handler.pause();
    await handler.skipToPrevious();
    expect(handler.currentIndex, 0);
    expect(handler.isPlaying, isTrue);

    // fastForward while paused -> seeks +10s & resumes
    await handler.pause();
    await handler.fastForward();
    expect(handler.currentPosition, const Duration(seconds: 10));
    expect(handler.isPlaying, isTrue);

    // rewind while paused -> seeks -10s & resumes
    await handler.pause();
    await handler.rewind();
    expect(handler.currentPosition, Duration.zero);
    expect(handler.isPlaying, isTrue);

    await handler.disposeHandler();
  });

  test('lockscreen artwork uses track wallpaper/video frame, global wallpaper, or default background', () async {
    final engine = _FakeEngine();
    final reader = _FakeMetadataReader(
      defaultArtPath: defaultArtFile.path,
      videoThumbPath: videoThumbFile.path,
    );
    final handler = OpenAudioHandler(reader, engine: engine);

    final tracks = [
      _track('plain', 'Plain Track'),
      _track('photo', 'Photo Track', overrideBgPath: trackBgImageFile.path),
      _track('video', 'Video Track', overrideBgPath: trackBgVideoFile.path),
    ];

    await handler.playQueue(tracks, initialIndex: 0);
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(handler.mediaItem.value?.artUri, Uri.file(defaultArtFile.path));

    // Switching to track with photo wallpaper uses its photo
    await handler.skipToNext();
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(handler.mediaItem.value?.artUri, Uri.file(trackBgImageFile.path));

    // Switching to track with video wallpaper uses extracted video frame thumbnail
    await handler.skipToNext();
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(handler.mediaItem.value?.artUri, Uri.file(videoThumbFile.path));

    // Switching back to plain track NEVER keeps previous art; uses global wallpaper if configured
    await handler.syncThemeBackdrop(
      globalBgPath: globalBgImageFile.path,
      useGlobalCustomBg: true,
      seedArgb: 0xFF00E5A3,
      accentArgb: 0xFF38BDF8,
    );
    await handler.skipToNext();
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(handler.mediaItem.value?.artUri, Uri.file(globalBgImageFile.path));

    await handler.disposeHandler();
  });

  test('speed and pitch presets update engine and playback state speed', () async {
    final engine = _FakeEngine();
    final reader = _FakeMetadataReader(defaultArtPath: defaultArtFile.path);
    final handler = OpenAudioHandler(reader, engine: engine);

    await handler.playQueue([_track('a', 'Song A')]);
    await handler.setSpeedAndPitch(0.85, 0.85);

    expect(engine.speed, closeTo(0.85, 0.001));
    expect(engine.pitch, closeTo(0.85, 0.001));
    expect(handler.playbackSpeed, closeTo(0.85, 0.001));
    expect(handler.playbackPitch, closeTo(0.85, 0.001));
    expect(handler.playbackState.value.speed, closeTo(0.85, 0.001));

    await handler.disposeHandler();
  });
}
