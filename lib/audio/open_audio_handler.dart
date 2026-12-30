import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'package:audio_service/audio_service.dart';
import 'package:audio_session/audio_session.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:home_widget/home_widget.dart';
import 'package:just_audio/just_audio.dart';
import 'package:rxdart/rxdart.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../data/models/track.dart';
import '../data/sources/metadata_reader.dart';
import '../theme/theme_config.dart';

abstract class AudioPlaybackEngine {
  Stream<Duration> get positionStream;
  Stream<Duration?> get durationStream;
  Stream<bool> get playingStream;
  Stream<int?> get currentIndexStream;
  Stream<ProcessingState> get processingStateStream;
  Stream<List<int>> get sessionIdsStream;
  Stream<int?> get activeSessionIdStream;

  List<int> get currentSessionIds;
  int? get activeSessionId;
  Duration get position;
  Duration? get duration;
  bool get playing;
  int? get currentIndex;
  ProcessingState get processingState;

  Future<void> setQueue(
    List<Track> tracks, {
    int initialIndex = 0,
    Duration initialPosition = Duration.zero,
  });
  Future<void> play();
  Future<void> pause();
  Future<void> stop();
  Future<void> seek(Duration position, {int? index});
  Future<void> seekToNext();
  Future<void> seekToPrevious();
  Future<void> setLoopMode(LoopMode mode);
  Future<void> setShuffleModeEnabled(bool enabled);
  Future<void> setVolume(double volume);
  Future<void> setSpeed(double speed);
  Future<void> setPitch(double pitch);
  Future<void> dispose();
}

class SinglePlayerEngine implements AudioPlaybackEngine {
  SinglePlayerEngine() : _player = AudioPlayer(handleInterruptions: false) {
    _sub = _player.androidAudioSessionIdStream.listen((sid) {
      if (sid != null && sid > 0) {
        _lastSid = sid;
        _sessionsCtrl.add([sid]);
        _activeSidCtrl.add(sid);
      }
    });
  }

  final AudioPlayer _player;
  final BehaviorSubject<List<int>> _sessionsCtrl =
      BehaviorSubject.seeded(const []);
  final BehaviorSubject<int?> _activeSidCtrl = BehaviorSubject.seeded(null);
  StreamSubscription<int?>? _sub;
  int? _lastSid;

  @override
  Stream<Duration> get positionStream => _player.positionStream;
  @override
  Stream<Duration?> get durationStream => _player.durationStream;
  @override
  Stream<bool> get playingStream => _player.playingStream;
  @override
  Stream<int?> get currentIndexStream => _player.currentIndexStream;
  @override
  Stream<ProcessingState> get processingStateStream =>
      _player.processingStateStream;
  @override
  Stream<List<int>> get sessionIdsStream => _sessionsCtrl.stream;
  @override
  Stream<int?> get activeSessionIdStream => _activeSidCtrl.stream;

  @override
  List<int> get currentSessionIds =>
      _lastSid != null ? [_lastSid!] : const [];
  @override
  int? get activeSessionId => _lastSid;
  @override
  Duration get position => _player.position;
  @override
  Duration? get duration => _player.duration;
  @override
  bool get playing => _player.playing;
  @override
  int? get currentIndex => _player.currentIndex;
  @override
  ProcessingState get processingState => _player.processingState;

  @override
  Future<void> setQueue(
    List<Track> tracks, {
    int initialIndex = 0,
    Duration initialPosition = Duration.zero,
  }) async {
    if (tracks.isEmpty) return;
    final sources = tracks.map((t) {
      final uri = t.uri.isNotEmpty ? Uri.parse(t.uri) : Uri.file(t.path);
      return AudioSource.uri(uri, tag: t.key);
    }).toList();
    await _player.setAudioSources(
      sources,
      initialIndex: initialIndex.clamp(0, tracks.length - 1),
      initialPosition: initialPosition,
      preload: true,
    );
  }

  @override
  Future<void> play() => _player.play();
  @override
  Future<void> pause() => _player.pause();
  @override
  Future<void> stop() => _player.stop();
  @override
  Future<void> seek(Duration position, {int? index}) =>
      _player.seek(position, index: index);

  @override
  Future<void> seekToNext() async {
    final indices = _player.effectiveIndices;
    final cur = _player.currentIndex;
    if (indices.isEmpty || cur == null) return;
    if (_player.loopMode == LoopMode.one || !_player.hasNext) {
      final pos = indices.indexOf(cur);
      final nextIdx = pos >= 0
          ? indices[(pos + 1) % indices.length]
          : indices.first;
      await _player.seek(Duration.zero, index: nextIdx);
      return;
    }
    await _player.seekToNext();
  }

  @override
  Future<void> seekToPrevious() async {
    final indices = _player.effectiveIndices;
    final cur = _player.currentIndex;
    if (indices.isEmpty || cur == null) return;
    if (_player.loopMode == LoopMode.one || !_player.hasPrevious) {
      final pos = indices.indexOf(cur);
      final prevIdx = pos >= 0
          ? indices[(pos - 1 + indices.length) % indices.length]
          : indices.first;
      await _player.seek(Duration.zero, index: prevIdx);
      return;
    }
    await _player.seekToPrevious();
  }
  @override
  Future<void> setLoopMode(LoopMode mode) => _player.setLoopMode(mode);
  @override
  Future<void> setShuffleModeEnabled(bool enabled) async {
    if (enabled) {
      await _player.shuffle();
    }
    await _player.setShuffleModeEnabled(enabled);
  }

  @override
  Future<void> setVolume(double volume) => _player.setVolume(volume);

  @override
  Future<void> setSpeed(double speed) => _player.setSpeed(speed);

  @override
  Future<void> setPitch(double pitch) => _player.setPitch(pitch);

  @override
  Future<void> dispose() async {
    await _sub?.cancel();
    await _sessionsCtrl.close();
    await _activeSidCtrl.close();
    await _player.dispose();
  }
}

class CrossfadeEngine implements AudioPlaybackEngine {
  CrossfadeEngine({required this.crossfade})
      : _playerA = AudioPlayer(handleInterruptions: false),
        _playerB = AudioPlayer(handleInterruptions: false) {
    _bindPlayers();
  }

  final Duration crossfade;
  final AudioPlayer _playerA;
  final AudioPlayer _playerB;
  bool _useA = true;

  AudioPlayer get _active => _useA ? _playerA : _playerB;
  AudioPlayer get _inactive => _useA ? _playerB : _playerA;

  List<Track> _tracks = const [];
  List<int> _order = const [];
  int _orderPos = 0;
  int _currentQueueIdx = 0;
  LoopMode _loopMode = LoopMode.off;
  bool _shuffle = false;
  double _masterVolume = 1.0;
  double _speed = 1.0;
  double _pitch = 1.0;

  bool _fading = false;
  Timer? _fadeTimer;

  final _posCtrl = BehaviorSubject<Duration>.seeded(Duration.zero);
  final _durCtrl = BehaviorSubject<Duration?>.seeded(null);
  final _playingCtrl = BehaviorSubject<bool>.seeded(false);
  final _indexCtrl = BehaviorSubject<int?>.seeded(null);
  final _stateCtrl = BehaviorSubject<ProcessingState>.seeded(ProcessingState.idle);
  final _sessionsCtrl = BehaviorSubject<List<int>>.seeded(const []);
  final _activeSidCtrl = BehaviorSubject<int?>.seeded(null);

  final List<StreamSubscription<dynamic>> _subs = [];
  int? _sidA;
  int? _sidB;

  void _bindPlayers() {
    void emitSessions() {
      final list = <int>[
        if (_sidA != null && _sidA! > 0) _sidA!,
        if (_sidB != null && _sidB! > 0) _sidB!,
      ];
      _sessionsCtrl.add(list);
      _activeSidCtrl.add(_useA ? _sidA : _sidB);
    }

    _subs.add(_playerA.androidAudioSessionIdStream.listen((sid) {
      _sidA = sid;
      emitSessions();
    }));
    _subs.add(_playerB.androidAudioSessionIdStream.listen((sid) {
      _sidB = sid;
      emitSessions();
    }));

    void bindPos(AudioPlayer p, bool isA) {
      _subs.add(p.positionStream.listen((pos) {
        if ((_useA == isA)) {
          _posCtrl.add(pos);
          _maybeTriggerCrossfade(pos, p.duration);
        }
      }));
      _subs.add(p.durationStream.listen((dur) {
        if (_useA == isA) _durCtrl.add(dur);
      }));
      _subs.add(p.playingStream.listen((pl) {
        if (_useA == isA) _playingCtrl.add(pl);
      }));
      _subs.add(p.processingStateStream.listen((st) {
        if (_useA == isA) {
          _stateCtrl.add(st);
          if (st == ProcessingState.completed && !_fading) {
            _onTrackCompletedNaturally();
          }
        }
      }));
    }

    bindPos(_playerA, true);
    bindPos(_playerB, false);
  }

  @override
  Stream<Duration> get positionStream => _posCtrl.stream;
  @override
  Stream<Duration?> get durationStream => _durCtrl.stream;
  @override
  Stream<bool> get playingStream => _playingCtrl.stream;
  @override
  Stream<int?> get currentIndexStream => _indexCtrl.stream;
  @override
  Stream<ProcessingState> get processingStateStream => _stateCtrl.stream;
  @override
  Stream<List<int>> get sessionIdsStream => _sessionsCtrl.stream;
  @override
  Stream<int?> get activeSessionIdStream => _activeSidCtrl.stream;

  @override
  List<int> get currentSessionIds => _sessionsCtrl.value;
  @override
  int? get activeSessionId => _useA ? _sidA : _sidB;
  @override
  Duration get position => _posCtrl.value;
  @override
  Duration? get duration => _durCtrl.value;
  @override
  bool get playing => _playingCtrl.value;
  @override
  int? get currentIndex => _tracks.isEmpty ? null : _currentQueueIdx;
  @override
  ProcessingState get processingState => _stateCtrl.value;

  void _rebuildOrder({int? anchorQueueIdx}) {
    final len = _tracks.length;
    if (len == 0) {
      _order = const [];
      _orderPos = 0;
      return;
    }
    final list = List<int>.generate(len, (i) => i);
    if (_shuffle && len > 1) {
      list.shuffle(math.Random());
      if (anchorQueueIdx != null) {
        list.remove(anchorQueueIdx);
        list.insert(0, anchorQueueIdx);
      }
    }
    _order = list;
    _orderPos = anchorQueueIdx != null
        ? _order.indexOf(anchorQueueIdx).clamp(0, len - 1)
        : 0;
  }

  int? _peekNextOrderPos({bool manual = false}) {
    if (_order.isEmpty) return null;
    if (_orderPos + 1 < _order.length) return _orderPos + 1;
    if (_loopMode == LoopMode.all || (manual && _loopMode == LoopMode.one)) {
      return 0;
    }
    return null;
  }

  Future<void> _loadInto(
    AudioPlayer player,
    Track track, {
    Duration initialPos = Duration.zero,
  }) async {
    final uri =
        track.uri.isNotEmpty ? Uri.parse(track.uri) : Uri.file(track.path);
    await player.setAudioSource(
      AudioSource.uri(uri, tag: track.key),
      initialPosition: initialPos,
    );
    await player.setSpeed(_speed);
    await player.setPitch(_pitch);
  }

  void _cancelFade() {
    _fadeTimer?.cancel();
    _fadeTimer = null;
    _fading = false;
  }

  Future<void> _maybeTriggerCrossfade(Duration pos, Duration? dur) async {
    if (_fading || dur == null || crossfade <= Duration.zero) return;
    if (!_active.playing || _loopMode == LoopMode.one) return;
    if (dur <= crossfade + const Duration(seconds: 2)) return;
    if (pos < dur - crossfade) return;

    final nextOrderPos = _peekNextOrderPos();
    if (nextOrderPos == null) return;

    _fading = true;
    final outgoing = _active;
    final incoming = _inactive;

    _orderPos = nextOrderPos;
    _currentQueueIdx = _order[_orderPos];
    _indexCtrl.add(_currentQueueIdx);

    try {
      await incoming.setVolume(0.0);
      await _loadInto(incoming, _tracks[_currentQueueIdx]);
      unawaited(incoming.play());

      // Swap active reference so UI tracks the incoming song
      _useA = !_useA;
      _activeSidCtrl.add(_useA ? _sidA : _sidB);
      _durCtrl.add(incoming.duration ?? _tracks[_currentQueueIdx].duration);

      final totalSteps = (crossfade.inMilliseconds / 50).round().clamp(1, 240);
      var step = 0;
      _fadeTimer?.cancel();
      _fadeTimer = Timer.periodic(const Duration(milliseconds: 50), (timer) async {
        step++;
        final t = (step / totalSteps).clamp(0.0, 1.0);
        try {
          await outgoing.setVolume((1.0 - t) * _masterVolume);
          await incoming.setVolume(t * _masterVolume);
        } catch (_) {}

        if (t >= 1.0) {
          timer.cancel();
          _fadeTimer = null;
          _fading = false;
          try {
            await outgoing.stop();
            await outgoing.setVolume(_masterVolume);
          } catch (_) {}
        }
      });
    } catch (_) {
      _fading = false;
    }
  }

  Future<void> _onTrackCompletedNaturally() async {
    if (_loopMode == LoopMode.one) {
      await _active.seek(Duration.zero);
      await _active.play();
      return;
    }
    final nextOrderPos = _peekNextOrderPos();
    if (nextOrderPos == null) {
      await _active.pause();
      return;
    }
    await _jumpToOrderPos(nextOrderPos, autoPlay: true);
  }

  Future<void> _jumpToOrderPos(int orderPos, {required bool autoPlay}) async {
    _cancelFade();
    await _inactive.stop();
    await _active.setVolume(_masterVolume);
    _orderPos = orderPos.clamp(0, _order.length - 1);
    _currentQueueIdx = _order[_orderPos];
    _indexCtrl.add(_currentQueueIdx);
    await _loadInto(_active, _tracks[_currentQueueIdx]);
    _durCtrl.add(_active.duration ?? _tracks[_currentQueueIdx].duration);
    _posCtrl.add(Duration.zero);
    if (autoPlay) unawaited(_active.play());
  }

  @override
  Future<void> setQueue(
    List<Track> tracks, {
    int initialIndex = 0,
    Duration initialPosition = Duration.zero,
  }) async {
    _cancelFade();
    await _inactive.stop();
    _tracks = List.unmodifiable(tracks);
    if (_tracks.isEmpty) return;
    _currentQueueIdx = initialIndex.clamp(0, _tracks.length - 1);
    _rebuildOrder(anchorQueueIdx: _currentQueueIdx);
    _indexCtrl.add(_currentQueueIdx);
    await _active.setVolume(_masterVolume);
    await _loadInto(
      _active,
      _tracks[_currentQueueIdx],
      initialPos: initialPosition,
    );
    _durCtrl.add(_active.duration ?? _tracks[_currentQueueIdx].duration);
    _posCtrl.add(initialPosition);
  }

  @override
  Future<void> play() => _active.play();

  @override
  Future<void> pause() async {
    _cancelFade();
    await _inactive.pause();
    await _active.pause();
  }

  @override
  Future<void> stop() async {
    _cancelFade();
    await _inactive.stop();
    await _active.stop();
  }

  @override
  Future<void> seek(Duration position, {int? index}) async {
    if (index != null && index != _currentQueueIdx && _tracks.isNotEmpty) {
      final clamped = index.clamp(0, _tracks.length - 1);
      final orderIdx = _order.indexOf(clamped);
      await _jumpToOrderPos(
        orderIdx >= 0 ? orderIdx : 0,
        autoPlay: _active.playing,
      );
      if (position > Duration.zero) {
        await _active.seek(position);
      }
      return;
    }
    _cancelFade();
    await _inactive.stop();
    await _active.setVolume(_masterVolume);
    await _active.seek(position);
  }

  @override
  Future<void> seekToNext() async {
    final nextPos = _peekNextOrderPos(manual: true);
    if (nextPos != null) {
      await _jumpToOrderPos(nextPos, autoPlay: true);
    } else if (_tracks.isNotEmpty) {
      await _jumpToOrderPos(0, autoPlay: true);
    }
  }

  @override
  Future<void> seekToPrevious() async {
    if (_order.isEmpty) return;
    final prevPos = _orderPos - 1 >= 0
        ? _orderPos - 1
        : ((_loopMode == LoopMode.all || _loopMode == LoopMode.one)
            ? _order.length - 1
            : 0);
    await _jumpToOrderPos(prevPos, autoPlay: true);
  }

  @override
  Future<void> setLoopMode(LoopMode mode) async {
    _loopMode = mode;
  }

  @override
  Future<void> setShuffleModeEnabled(bool enabled) async {
    if (_shuffle == enabled) return;
    _shuffle = enabled;
    _rebuildOrder(anchorQueueIdx: _tracks.isEmpty ? null : _currentQueueIdx);
  }

  @override
  Future<void> setVolume(double volume) async {
    _masterVolume = volume.clamp(0.0, 1.0);
    if (!_fading) {
      await _active.setVolume(_masterVolume);
    }
  }

  @override
  Future<void> setSpeed(double speed) async {
    _speed = speed.clamp(0.5, 2.0);
    await _playerA.setSpeed(_speed);
    await _playerB.setSpeed(_speed);
  }

  @override
  Future<void> setPitch(double pitch) async {
    _pitch = pitch.clamp(0.5, 1.5);
    await _playerA.setPitch(_pitch);
    await _playerB.setPitch(_pitch);
  }

  @override
  Future<void> dispose() async {
    _cancelFade();
    for (final s in _subs) {
      await s.cancel();
    }
    await _posCtrl.close();
    await _durCtrl.close();
    await _playingCtrl.close();
    await _indexCtrl.close();
    await _stateCtrl.close();
    await _sessionsCtrl.close();
    await _activeSidCtrl.close();
    await _playerA.dispose();
    await _playerB.dispose();
  }
}

enum RepeatModeX { off, all, one }

class OpenAudioHandler extends BaseAudioHandler with QueueHandler, SeekHandler {
  OpenAudioHandler(
    this._metadataReader, {
    AudioPlaybackEngine? engine,
  }) : _engine = engine ?? SinglePlayerEngine() {
    _init();
  }

  static const _prefQueueKeys = 'player_queue_keys';
  static const _prefCurrentIndex = 'player_current_index';
  static const _prefPositionMs = 'player_position_ms';
  static const _prefShuffle = 'player_shuffle';
  static const _prefRepeat = 'player_repeat';

  final MetadataReaderService _metadataReader;
  AudioPlaybackEngine _engine;
  int _crossfadeSeconds = 0;

  final BehaviorSubject<List<Track>> _tracksSubject =
      BehaviorSubject.seeded(const []);
  final BehaviorSubject<int> _indexSubject = BehaviorSubject.seeded(-1);
  final BehaviorSubject<bool> _shuffleSubject = BehaviorSubject.seeded(false);
  final BehaviorSubject<RepeatModeX> _repeatSubject =
      BehaviorSubject.seeded(RepeatModeX.off);

  final BehaviorSubject<Duration> _posSubject =
      BehaviorSubject.seeded(Duration.zero);
  final BehaviorSubject<Duration?> _durSubject = BehaviorSubject.seeded(null);
  final BehaviorSubject<bool> _playingSubject = BehaviorSubject.seeded(false);
  final BehaviorSubject<List<int>> _sessionIdsSubject =
      BehaviorSubject.seeded(const []);
  final BehaviorSubject<int?> _activeSidSubject = BehaviorSubject.seeded(null);
  final BehaviorSubject<double> _speedSubject = BehaviorSubject.seeded(1.0);
  final BehaviorSubject<double> _pitchSubject = BehaviorSubject.seeded(1.0);

  Stream<List<Track>> get tracksQueueStream => _tracksSubject.stream;
  Stream<int> get currentTrackIndexStream => _indexSubject.stream;
  Stream<Track?> get currentTrackStream => Rx.combineLatest2(
        _tracksSubject.stream,
        _indexSubject.stream,
        (List<Track> list, int idx) =>
            (idx >= 0 && idx < list.length) ? list[idx] : null,
      );
  Stream<Duration> get positionStream => _posSubject.stream;
  Stream<Duration?> get durationStream => _durSubject.stream;
  Stream<bool> get playingStream => _playingSubject.stream;
  Stream<bool> get shuffleStream => _shuffleSubject.stream;
  Stream<RepeatModeX> get repeatStream => _repeatSubject.stream;
  Stream<List<int>> get sessionIdsStream => _sessionIdsSubject.stream;
  Stream<int?> get activeSessionIdStream => _activeSidSubject.stream;
  Stream<double> get speedStream => _speedSubject.stream;
  Stream<double> get pitchStream => _pitchSubject.stream;

  List<int> get currentSessionIds => _engine.currentSessionIds;
  int? get activeSessionId => _engine.activeSessionId;
  List<Track> get tracksQueue => _tracksSubject.value;
  int get currentIndex => _indexSubject.value;
  Track? get currentTrack {
    final idx = _indexSubject.value;
    final list = _tracksSubject.value;
    return (idx >= 0 && idx < list.length) ? list[idx] : null;
  }

  bool get isShuffleEnabled => _shuffleSubject.value;
  RepeatModeX get repeatMode => _repeatSubject.value;
  bool get isPlaying => _engine.playing;
  Duration get currentPosition => _engine.position;
  double get playbackSpeed => _speedSubject.value;
  double get playbackPitch => _pitchSubject.value;

  static const _shakeEventChannel = EventChannel('openplayer/shake');
  static const _shakeCmdChannel = MethodChannel('openplayer/shake_cmd');

  String? _globalBgPath;
  bool _useGlobalCustomBg = false;
  int _themeSeedArgb = 0xFF00E5A3;
  int _themeAccentArgb = 0xFF38BDF8;
  String _widgetStyle = 'artworkCard';
  double _widgetOpacity = 0.84;
  bool _widgetShowFavorite = true;
  bool _shakeToSkip = false;
  double _shakeSensitivity = 2.0;

  final List<StreamSubscription<dynamic>> _engineSubs = [];
  StreamSubscription<void>? _noisySub;
  StreamSubscription<AudioInterruptionEvent>? _interruptSub;
  StreamSubscription<dynamic>? _shakeSub;
  bool _pausedByInterruption = false;
  DateTime _lastPersistedAt = DateTime.fromMillisecondsSinceEpoch(0);
  DateTime _lastPositionBroadcastAt = DateTime.fromMillisecondsSinceEpoch(0);
  String? _lastWidgetSignature;
  int _queueRequestSeq = 0;
  bool _engineHasQueue = false;
  bool _explicitStopped = false;
  bool _disposed = false;

  Future<void> _init() async {
    _bindEngine(_engine);
    // Pre-warm default notification artwork so MediaSession always gets a crisp image immediately
    unawaited(_metadataReader.getDefaultArtPath(_themeSeedArgb, _themeAccentArgb));
    try {
      final session = await AudioSession.instance;
      if (_disposed) return;
      await session.configure(const AudioSessionConfiguration.music());
      if (_disposed) return;
      _noisySub = session.becomingNoisyEventStream.listen((_) {
        if (!_disposed && _engine.playing) {
          unawaited(pause());
        }
      });
      _interruptSub = session.interruptionEventStream.listen((event) {
        if (_disposed) return;
        if (event.begin) {
          switch (event.type) {
            case AudioInterruptionType.duck:
              unawaited(_engine.setVolume(0.35));
            case AudioInterruptionType.pause:
            case AudioInterruptionType.unknown:
              if (_engine.playing) {
                _pausedByInterruption = true;
                unawaited(pause());
              }
          }
        } else {
          switch (event.type) {
            case AudioInterruptionType.duck:
              unawaited(_engine.setVolume(1.0));
            case AudioInterruptionType.pause:
              if (_pausedByInterruption) {
                _pausedByInterruption = false;
                unawaited(play());
              }
            case AudioInterruptionType.unknown:
              _pausedByInterruption = false;
          }
        }
      });
    } catch (_) {}
  }

  void _updateShakeSubscription() {
    if (!Platform.isAndroid || _disposed) return;
    if (_shakeToSkip) {
      unawaited(
        _shakeCmdChannel.invokeMethod<void>('setSensitivity', {
          'sensitivity': _shakeSensitivity,
        }).catchError((_) {}),
      );
      _shakeSub ??= _shakeEventChannel.receiveBroadcastStream().listen(
        (_) {
          if (!_disposed && _engine.playing && _tracksSubject.value.isNotEmpty) {
            unawaited(HapticFeedback.mediumImpact());
            unawaited(skipToNext());
          }
        },
        onError: (_) {},
      );
    } else {
      final sub = _shakeSub;
      _shakeSub = null;
      if (sub != null) {
        unawaited(sub.cancel());
      }
    }
  }

  /// Syncs global wallpaper, theme colors, widget appearance & shake gesture
  /// settings from ThemeController so the notification card & home widgets stay in sync.
  Future<void> syncThemeBackdrop({
    String? globalBgPath,
    required bool useGlobalCustomBg,
    required int seedArgb,
    required int accentArgb,
    String widgetStyle = 'artworkCard',
    double widgetOpacity = 0.84,
    bool widgetShowFavorite = true,
    bool shakeToSkip = false,
    double shakeSensitivity = 2.0,
  }) async {
    final artChanged = _globalBgPath != globalBgPath ||
        _useGlobalCustomBg != useGlobalCustomBg ||
        _themeSeedArgb != seedArgb ||
        _themeAccentArgb != accentArgb;
    final widgetChanged = artChanged ||
        _widgetStyle != widgetStyle ||
        (_widgetOpacity - widgetOpacity).abs() > 0.005 ||
        _widgetShowFavorite != widgetShowFavorite;
    final shakeChanged = _shakeToSkip != shakeToSkip ||
        (_shakeSensitivity - shakeSensitivity).abs() > 0.05;

    _globalBgPath = globalBgPath;
    _useGlobalCustomBg = useGlobalCustomBg;
    _themeSeedArgb = seedArgb;
    _themeAccentArgb = accentArgb;
    _widgetStyle = widgetStyle;
    _widgetOpacity = widgetOpacity;
    _widgetShowFavorite = widgetShowFavorite;
    _shakeToSkip = shakeToSkip;
    _shakeSensitivity = shakeSensitivity;

    if (shakeChanged) {
      _updateShakeSubscription();
    }
    unawaited(_metadataReader.getDefaultArtPath(seedArgb, accentArgb));
    if (artChanged && _indexSubject.value >= 0) {
      await _updateMediaItemForIndex(_indexSubject.value);
    } else if (widgetChanged) {
      await _syncHomeWidget();
    }
  }

  void _bindEngine(AudioPlaybackEngine engine) {
    for (final s in _engineSubs) {
      s.cancel();
    }
    _engineSubs.clear();

    _engineSubs.add(engine.playingStream.listen((p) {
      _playingSubject.add(p);
      _broadcastState();
      _syncHomeWidget();
    }));
    _engineSubs.add(engine.durationStream.listen(_durSubject.add));
    _engineSubs.add(engine.processingStateStream.listen((_) => _broadcastState()));
    _engineSubs.add(engine.sessionIdsStream.listen(_sessionIdsSubject.add));
    _engineSubs.add(engine.activeSessionIdStream.listen(_activeSidSubject.add));

    _engineSubs.add(engine.positionStream.listen((pos) {
      _posSubject.add(pos);
      final now = DateTime.now();
      if (now.difference(_lastPositionBroadcastAt).inMilliseconds >= 900) {
        _lastPositionBroadcastAt = now;
        _broadcastState();
      }
      if (engine.playing && now.difference(_lastPersistedAt).inSeconds >= 5) {
        _lastPersistedAt = now;
        _savePlaybackState();
      }
    }));

    _engineSubs.add(engine.currentIndexStream.listen((idx) {
      final list = _tracksSubject.value;
      if (idx != null && idx >= 0 && idx < list.length) {
        _indexSubject.add(idx);
        // Push immediate track metadata so notification & lockscreen never hold previous cover
        mediaItem.add(_toMediaItemSync(list[idx]));
        _broadcastState();
        unawaited(_updateMediaItemForIndex(idx));
        unawaited(_savePlaybackState());
      }
    }));
  }

  Future<void> setCrossfadeSeconds(int seconds) async {
    final clamped = seconds.clamp(0, 12);
    if (clamped == _crossfadeSeconds) return;
    _crossfadeSeconds = clamped;

    final wasPlaying = _engine.playing;
    final pos = _engine.position;
    final idx = _indexSubject.value;
    final queueList = _tracksSubject.value;

    final nextEngine = clamped == 0
        ? SinglePlayerEngine()
        : CrossfadeEngine(crossfade: Duration(seconds: clamped));

    await replaceEngine(nextEngine);

    if (queueList.isNotEmpty) {
      await _engine.setQueue(
        queueList,
        initialIndex: idx.clamp(0, queueList.length - 1),
        initialPosition: pos,
      );
      _engineHasQueue = true;
      await _applyModesToEngine();
      await _engine.setSpeed(_speedSubject.value);
      await _engine.setPitch(_pitchSubject.value);
      if (wasPlaying) unawaited(_engine.play());
    }
  }

  Future<void> replaceEngine(AudioPlaybackEngine nextEngine) async {
    final old = _engine;
    _engine = nextEngine;
    _engineHasQueue = false;
    _bindEngine(nextEngine);
    await old.dispose();
  }

  Future<void> setVolume(double volume) => _engine.setVolume(volume);

  @override
  Future<void> setSpeed(double speed) async {
    final clamped = speed.clamp(0.5, 2.0);
    _speedSubject.add(clamped);
    await _engine.setSpeed(clamped);
    _broadcastState();
  }

  Future<void> setPitch(double pitch) async {
    final clamped = pitch.clamp(0.5, 1.5);
    _pitchSubject.add(clamped);
    await _engine.setPitch(clamped);
  }

  Future<void> setSpeedAndPitch(double speed, double pitch) async {
    final clampedSpeed = speed.clamp(0.5, 2.0);
    final clampedPitch = pitch.clamp(0.5, 1.5);
    _speedSubject.add(clampedSpeed);
    _pitchSubject.add(clampedPitch);
    await _engine.setSpeed(clampedSpeed);
    await _engine.setPitch(clampedPitch);
    _broadcastState();
  }

  bool _isSameTrackQueue(List<Track> next) {
    final cur = _tracksSubject.value;
    if (cur.length != next.length) return false;
    for (var i = 0; i < cur.length; i++) {
      if (cur[i].key != next[i].key) return false;
    }
    return true;
  }

  /// Publishes a lightweight window around [activeIdx] to the Android MediaSession
  /// so Binder IPC never stalls or hits TransactionTooLargeException on 600+ track queues.
  void _publishCompactQueue(List<Track> tracks, int activeIdx) {
    const maxItems = 40;
    if (tracks.isEmpty) {
      queue.add(const []);
      return;
    }
    final half = maxItems ~/ 2;
    var start = (activeIdx - half).clamp(0, tracks.length);
    var end = (start + maxItems).clamp(0, tracks.length);
    if (end - start < maxItems && tracks.length > maxItems) {
      start = (end - maxItems).clamp(0, tracks.length);
    }
    final slice = <MediaItem>[];
    for (var i = start; i < end; i++) {
      slice.add(_toMediaItemSync(tracks[i]));
    }
    queue.add(slice);
  }

  Future<void> playQueue(
    List<Track> tracks, {
    int initialIndex = 0,
    Duration initialPosition = Duration.zero,
    bool autoPlay = true,
  }) async {
    if (tracks.isEmpty) return;
    final reqId = ++_queueRequestSeq;
    _explicitStopped = false;
    final clampedIdx = initialIndex.clamp(0, tracks.length - 1);

    // Fast path: if the same queue is already loaded in the engine, jump instantly
    if (_engineHasQueue && _isSameTrackQueue(tracks)) {
      _tracksSubject.add(List.unmodifiable(tracks));
      _indexSubject.add(clampedIdx);
      mediaItem.add(_toMediaItemSync(tracks[clampedIdx]));
      await _engine.seek(initialPosition, index: clampedIdx);
      if (reqId != _queueRequestSeq) return;
      if (autoPlay && !_engine.playing) {
        unawaited(_engine.play());
      }
      _broadcastState();
      unawaited(_updateMediaItemForIndex(clampedIdx));
      unawaited(_savePlaybackState());
      return;
    }

    _tracksSubject.add(List.unmodifiable(tracks));
    _indexSubject.add(clampedIdx);

    // Push immediate metadata synchronously (0ms) so notification & UI respond at once
    mediaItem.add(_toMediaItemSync(tracks[clampedIdx]));
    _publishCompactQueue(tracks, clampedIdx);

    await _engine.setQueue(
      tracks,
      initialIndex: clampedIdx,
      initialPosition: initialPosition,
    );
    if (reqId != _queueRequestSeq) return;
    _engineHasQueue = true;

    await _applyModesToEngine();
    await _engine.setSpeed(_speedSubject.value);
    await _engine.setPitch(_pitchSubject.value);
    if (reqId != _queueRequestSeq) return;

    if (autoPlay) {
      unawaited(_engine.play());
    }
    _broadcastState();

    // Resolve cover art & persist queue asynchronously in the background
    unawaited(_updateMediaItemForIndex(clampedIdx));
    unawaited(_savePlaybackState());
  }

  Future<void> updateTracksMetadata(Map<String, Track> updatedByKey) async {
    final list = _tracksSubject.value;
    if (list.isEmpty) return;
    var changed = false;
    final next = list.map((t) {
      final u = updatedByKey[t.key];
      if (u != null) {
        changed = true;
        return u;
      }
      return t;
    }).toList();
    if (!changed) return;
    _tracksSubject.add(List.unmodifiable(next));
    final idx = _indexSubject.value;
    if (idx >= 0 && idx < next.length) {
      _publishCompactQueue(next, idx);
      unawaited(_updateMediaItemForIndex(idx));
    }
  }

  Future<void> _updateMediaItemForIndex(int idx) async {
    final list = _tracksSubject.value;
    if (idx < 0 || idx >= list.length) return;
    final track = list[idx];
    final item = await _toMediaItemWithCover(track);
    // Ensure we didn't switch tracks while cover extraction was running
    if (_indexSubject.value == idx &&
        idx < _tracksSubject.value.length &&
        _tracksSubject.value[idx].key == track.key) {
      mediaItem.add(item);
      await _syncHomeWidget();
    }
  }

  Future<String?> _resolveWidgetArtAsync(Track t) async {
    final trackBg = await _resolveCustomMediaAsync(t.overrideBgPath);
    if (trackBg != null) return trackBg;

    if (t.overrideCoverPath != null &&
        t.overrideCoverPath!.isNotEmpty &&
        File(t.overrideCoverPath!).existsSync()) {
      return t.overrideCoverPath;
    }

    final embeddedCover = await _metadataReader.getCoverPath(
      t.key,
      t.path,
      uri: t.uri,
      albumId: t.albumId,
      album: t.album,
      folder: t.folder,
    );
    if (embeddedCover != null && File(embeddedCover).existsSync()) {
      return embeddedCover;
    }

    if (_useGlobalCustomBg) {
      final globalBg = await _resolveCustomMediaAsync(_globalBgPath);
      if (globalBg != null) return globalBg;
    }

    return _metadataReader.getDefaultArtPath(_themeSeedArgb, _themeAccentArgb);
  }

  Future<void> _syncHomeWidget() async {
    try {
      final track = currentTrack;
      final playing = _engine.playing;
      String? bgPath;
      if (track != null) {
        bgPath = await _resolveWidgetArtAsync(track);
      } else {
        bgPath = await _metadataReader.getDefaultArtPath(
          _themeSeedArgb,
          _themeAccentArgb,
        );
      }
      final fav = track?.favorite ?? false;
      final posMs = _engine.position.inMilliseconds.clamp(0, 86400000);
      final durMs = (_engine.duration ?? track?.duration ?? Duration.zero)
          .inMilliseconds
          .clamp(0, 86400000);
      final progress = durMs > 0
          ? ((posMs / durMs) * 1000).round().clamp(0, 1000)
          : 0;
      final timeBucket = _widgetStyle == 'iosCard' ? (posMs ~/ 3000) : (progress ~/ 25);
      final sig =
          '${track?.key}|${track?.title}|${track?.artist}|$playing|$fav|$bgPath|$_widgetStyle|${_widgetOpacity.toStringAsFixed(2)}|$_widgetShowFavorite|$_themeSeedArgb|$_themeAccentArgb|$durMs|$timeBucket';
      if (sig == _lastWidgetSignature) return;
      _lastWidgetSignature = sig;

      await HomeWidget.saveWidgetData<String>(
        'widget_title',
        track?.title ?? 'OpenPlayer',
      );
      await HomeWidget.saveWidgetData<String>(
        'widget_artist',
        track?.artist ?? 'Выберите трек',
      );
      await HomeWidget.saveWidgetData<bool>('widget_playing', playing);
      await HomeWidget.saveWidgetData<bool>('widget_favorite', fav);
      await HomeWidget.saveWidgetData<String?>('widget_cover', bgPath);
      await HomeWidget.saveWidgetData<String>('widget_style', _widgetStyle);
      await HomeWidget.saveWidgetData<int>(
        'widget_opacity',
        (_widgetOpacity * 255).round().clamp(64, 255),
      );
      await HomeWidget.saveWidgetData<bool>(
        'widget_show_fav',
        _widgetShowFavorite,
      );
      await HomeWidget.saveWidgetData<int>('widget_seed', _themeSeedArgb);
      await HomeWidget.saveWidgetData<int>('widget_accent', _themeAccentArgb);
      await HomeWidget.saveWidgetData<int>('widget_progress', progress);
      await HomeWidget.saveWidgetData<int>('widget_pos_ms', posMs);
      await HomeWidget.saveWidgetData<int>('widget_dur_ms', durMs);

      await HomeWidget.updateWidget(androidName: 'NowPlayingWidget');
      await HomeWidget.updateWidget(androidName: 'NowPlayingLargeWidget');
    } catch (_) {}
  }

  String? _resolveCustomMediaSync(String? mediaPath) {
    if (mediaPath == null || mediaPath.isEmpty) return null;
    if (!File(mediaPath).existsSync()) return null;
    if (ThemeConfig.isVideoPath(mediaPath)) {
      return _metadataReader.getCachedVideoThumbSync(mediaPath);
    }
    return mediaPath;
  }

  Future<String?> _resolveCustomMediaAsync(String? mediaPath) async {
    if (mediaPath == null || mediaPath.isEmpty) return null;
    if (!File(mediaPath).existsSync()) return null;
    if (ThemeConfig.isVideoPath(mediaPath)) {
      return _metadataReader.getVideoThumbnailPath(mediaPath);
    }
    return mediaPath;
  }

  /// Resolves notification & widget backdrop strictly from:
  /// 1) Per-track uploaded photo/video wallpaper
  /// 2) Global uploaded photo/video wallpaper
  /// 3) Clean rendered OpenPlayer default theme background (never null, never track cover art).
  String? _resolveNotificationArtSync(Track t) {
    final trackBg = _resolveCustomMediaSync(t.overrideBgPath);
    if (trackBg != null) return trackBg;

    if (_useGlobalCustomBg) {
      final globalBg = _resolveCustomMediaSync(_globalBgPath);
      if (globalBg != null) return globalBg;
    }

    return _metadataReader.getCachedDefaultArtSync(
      _themeSeedArgb,
      _themeAccentArgb,
    );
  }

  Future<String?> _resolveNotificationArtAsync(Track t) async {
    final trackBg = await _resolveCustomMediaAsync(t.overrideBgPath);
    if (trackBg != null) return trackBg;

    if (_useGlobalCustomBg) {
      final globalBg = await _resolveCustomMediaAsync(_globalBgPath);
      if (globalBg != null) return globalBg;
    }

    return _metadataReader.getDefaultArtPath(_themeSeedArgb, _themeAccentArgb);
  }

  MediaItem _toMediaItemSync(Track t) {
    final artPath = _resolveNotificationArtSync(t);
    return MediaItem(
      id: t.key,
      title: t.title,
      artist: t.artist,
      album: t.album,
      duration: t.duration,
      artUri: artPath != null ? Uri.file(artPath) : null,
    );
  }

  Future<MediaItem> _toMediaItemWithCover(Track t) async {
    final artPath = await _resolveNotificationArtAsync(t);
    return MediaItem(
      id: t.key,
      title: t.title,
      artist: t.artist,
      album: t.album,
      duration: t.duration,
      artUri: artPath != null ? Uri.file(artPath) : null,
    );
  }

  @override
  Future<void> play() async {
    final list = _tracksSubject.value;
    if (list.isEmpty) return;
    _explicitStopped = false;
    _pausedByInterruption = false;
    if (!_engineHasQueue) {
      final idx = _indexSubject.value.clamp(0, list.length - 1);
      await playQueue(
        list,
        initialIndex: idx,
        initialPosition: _posSubject.value,
        autoPlay: true,
      );
      return;
    }
    if (_engine.processingState == ProcessingState.completed) {
      await _engine.seek(Duration.zero);
    }
    unawaited(_engine.play());
    _broadcastState(forcePlaying: true);
  }

  @override
  Future<void> pause() async {
    await _engine.pause();
    _broadcastState(forcePlaying: false);
    unawaited(_savePlaybackState());
  }

  @override
  Future<void> click([MediaButton button = MediaButton.media]) async {
    switch (button) {
      case MediaButton.media:
        if (_engine.playing) {
          await pause();
        } else {
          await play();
        }
      case MediaButton.next:
        await skipToNext();
      case MediaButton.previous:
        await skipToPrevious();
    }
  }

  @override
  Future<void> stop() async {
    _explicitStopped = true;
    _engineHasQueue = false;
    await _engine.stop();
    await _savePlaybackState();
    _broadcastState(forcePlaying: false);
    await super.stop();
  }

  @override
  Future<void> onNotificationDeleted() async {
    await stop();
  }

  @override
  Future<void> onTaskRemoved() async {
    if (!isPlaying) {
      await stop();
    }
  }

  @override
  Future<void> seek(Duration position) async {
    _explicitStopped = false;
    _pausedByInterruption = false;
    await _engine.seek(position);
    if (!_engine.playing) {
      unawaited(_engine.play());
    }
    _broadcastState(forcePlaying: true);
  }

  @override
  Future<void> fastForward() async {
    final dur = _engine.duration ?? currentTrack?.duration;
    var target = _engine.position + const Duration(seconds: 10);
    if (dur != null && target > dur) target = dur;
    await seek(target);
  }

  @override
  Future<void> rewind() async {
    var target = _engine.position - const Duration(seconds: 10);
    if (target < Duration.zero) target = Duration.zero;
    await seek(target);
  }

  @override
  Future<void> skipToQueueItem(int index) async {
    if (index < 0 || index >= _tracksSubject.value.length) return;
    _explicitStopped = false;
    _pausedByInterruption = false;
    await _engine.seek(Duration.zero, index: index);
    if (!_engine.playing) {
      unawaited(_engine.play());
    }
    _broadcastState(forcePlaying: true);
  }

  @override
  Future<void> skipToNext() async {
    final list = _tracksSubject.value;
    if (list.isEmpty) return;
    _explicitStopped = false;
    _pausedByInterruption = false;
    await _engine.seekToNext();
    if (!_engine.playing) {
      unawaited(_engine.play());
    }
    _broadcastState(forcePlaying: true);
  }

  @override
  Future<void> skipToPrevious() async {
    final list = _tracksSubject.value;
    if (list.isEmpty) return;
    _explicitStopped = false;
    _pausedByInterruption = false;
    if (_engine.position.inSeconds > 3) {
      await _engine.seek(Duration.zero);
    } else {
      await _engine.seekToPrevious();
    }
    if (!_engine.playing) {
      unawaited(_engine.play());
    }
    _broadcastState(forcePlaying: true);
  }

  Future<void> toggleShuffle() async {
    final next = !_shuffleSubject.value;
    _shuffleSubject.add(next);
    await _engine.setShuffleModeEnabled(next);
    _broadcastState();
    await _savePlaybackState();
  }

  Future<void> cycleRepeatMode() async {
    final next = switch (_repeatSubject.value) {
      RepeatModeX.off => RepeatModeX.all,
      RepeatModeX.all => RepeatModeX.one,
      RepeatModeX.one => RepeatModeX.off,
    };
    _repeatSubject.add(next);
    await _applyModesToEngine();
    _broadcastState();
    await _savePlaybackState();
  }

  Future<void> _applyModesToEngine() async {
    await _engine.setShuffleModeEnabled(_shuffleSubject.value);
    final loop = switch (_repeatSubject.value) {
      RepeatModeX.off => LoopMode.off,
      RepeatModeX.all => LoopMode.all,
      RepeatModeX.one => LoopMode.one,
    };
    await _engine.setLoopMode(loop);
  }

  @override
  Future<void> setShuffleMode(AudioServiceShuffleMode shuffleMode) async {
    final enabled = shuffleMode != AudioServiceShuffleMode.none;
    _shuffleSubject.add(enabled);
    await _engine.setShuffleModeEnabled(enabled);
    _broadcastState();
  }

  @override
  Future<void> setRepeatMode(AudioServiceRepeatMode repeatMode) async {
    final mapped = switch (repeatMode) {
      AudioServiceRepeatMode.none => RepeatModeX.off,
      AudioServiceRepeatMode.one => RepeatModeX.one,
      AudioServiceRepeatMode.all || AudioServiceRepeatMode.group => RepeatModeX.all,
    };
    _repeatSubject.add(mapped);
    await _applyModesToEngine();
    _broadcastState();
  }

  Future<void> restoreSavedQueue(List<Track> libraryTracks) async {
    if (_tracksSubject.value.isNotEmpty || libraryTracks.isEmpty) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      final shuffle = prefs.getBool(_prefShuffle) ?? false;
      final repeatIdx = prefs.getInt(_prefRepeat) ?? 0;
      _shuffleSubject.add(shuffle);
      _repeatSubject.add(
        RepeatModeX.values[repeatIdx.clamp(0, RepeatModeX.values.length - 1)],
      );

      final rawKeys = prefs.getString(_prefQueueKeys);
      if (rawKeys == null) return;
      final keys = (jsonDecode(rawKeys) as List<dynamic>).cast<String>();
      final byKey = {for (final t in libraryTracks) t.key: t};
      final restored = <Track>[];
      for (final k in keys) {
        final found = byKey[k];
        if (found != null) restored.add(found);
      }
      if (restored.isEmpty) return;
      final savedIdx = (prefs.getInt(_prefCurrentIndex) ?? 0)
          .clamp(0, restored.length - 1);
      final savedPos =
          Duration(milliseconds: prefs.getInt(_prefPositionMs) ?? 0);
      await playQueue(
        restored,
        initialIndex: savedIdx,
        initialPosition: savedPos,
        autoPlay: false,
      );
    } catch (e) {
      debugPrint('restoreSavedQueue error: $e');
    }
  }

  Future<void> _savePlaybackState() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final keys = _tracksSubject.value.map((t) => t.key).toList();
      await prefs.setString(_prefQueueKeys, jsonEncode(keys));
      await prefs.setInt(_prefCurrentIndex, _indexSubject.value);
      await prefs.setInt(_prefPositionMs, _engine.position.inMilliseconds);
      await prefs.setBool(_prefShuffle, _shuffleSubject.value);
      await prefs.setInt(_prefRepeat, _repeatSubject.value.index);
    } catch (_) {}
  }

  void _broadcastState({bool? forcePlaying}) {
    final playing = forcePlaying ?? _engine.playing;
    final hasTracks = _tracksSubject.value.isNotEmpty;
    var state = switch (_engine.processingState) {
      ProcessingState.idle => AudioProcessingState.idle,
      ProcessingState.loading => AudioProcessingState.loading,
      ProcessingState.buffering => AudioProcessingState.buffering,
      ProcessingState.ready => AudioProcessingState.ready,
      ProcessingState.completed => AudioProcessingState.completed,
    };
    // Prevent transient ProcessingState.idle during track switches from causing
    // AudioService to call stopSelf() and tear down the foreground notification.
    if (!_explicitStopped && hasTracks && state == AudioProcessingState.idle) {
      state = playing ? AudioProcessingState.buffering : AudioProcessingState.ready;
    }

    playbackState.add(
      PlaybackState(
        controls: [
          MediaControl.skipToPrevious,
          if (playing) MediaControl.pause else MediaControl.play,
          MediaControl.skipToNext,
        ],
        systemActions: const {
          MediaAction.seek,
          MediaAction.seekForward,
          MediaAction.seekBackward,
          MediaAction.fastForward,
          MediaAction.rewind,
          MediaAction.play,
          MediaAction.pause,
          MediaAction.playPause,
          MediaAction.skipToNext,
          MediaAction.skipToPrevious,
          MediaAction.stop,
        },
        androidCompactActionIndices: const [0, 1, 2],
        processingState: state,
        playing: playing,
        updatePosition: _engine.position,
        bufferedPosition: _engine.duration ?? Duration.zero,
        speed: playing ? _speedSubject.value : 0.0,
        queueIndex: _indexSubject.value >= 0 ? _indexSubject.value : null,
        shuffleMode: _shuffleSubject.value
            ? AudioServiceShuffleMode.all
            : AudioServiceShuffleMode.none,
        repeatMode: switch (_repeatSubject.value) {
          RepeatModeX.off => AudioServiceRepeatMode.none,
          RepeatModeX.all => AudioServiceRepeatMode.all,
          RepeatModeX.one => AudioServiceRepeatMode.one,
        },
      ),
    );
  }

  Future<void> disposeHandler() async {
    _disposed = true;
    await _noisySub?.cancel();
    await _interruptSub?.cancel();
    await _shakeSub?.cancel();
    for (final s in _engineSubs) {
      await s.cancel();
    }
    await _tracksSubject.close();
    await _indexSubject.close();
    await _shuffleSubject.close();
    await _repeatSubject.close();
    await _posSubject.close();
    await _durSubject.close();
    await _playingSubject.close();
    await _sessionIdsSubject.close();
    await _activeSidSubject.close();
    await _speedSubject.close();
    await _pitchSubject.close();
    await _engine.dispose();
  }
}
