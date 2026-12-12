import 'dart:async';
import 'dart:convert';
import 'package:drift/drift.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/providers.dart';
import '../data/db/app_database.dart';

class EqInfo {
  const EqInfo({
    this.eqAvailable = false,
    this.bassAvailable = false,
    this.loudnessAvailable = false,
    this.virtualizerAvailable = false,
    this.bands = 5,
    this.minLevel = -1500,
    this.maxLevel = 1500,
    this.centerFreqsHz = const [60, 230, 910, 3600, 14000],
    this.systemPresets = const [],
  });

  final bool eqAvailable;
  final bool bassAvailable;
  final bool loudnessAvailable;
  final bool virtualizerAvailable;
  final int bands;
  final int minLevel;
  final int maxLevel;
  final List<int> centerFreqsHz;
  final List<String> systemPresets;

  factory EqInfo.fromMap(Map<dynamic, dynamic> map) {
    return EqInfo(
      eqAvailable: map['eqAvailable'] == true,
      bassAvailable: map['bassAvailable'] == true,
      loudnessAvailable: map['loudnessAvailable'] == true,
      virtualizerAvailable: map['virtualizerAvailable'] == true,
      bands: (map['bands'] as num?)?.toInt() ?? 5,
      minLevel: (map['minLevel'] as num?)?.toInt() ?? -1500,
      maxLevel: (map['maxLevel'] as num?)?.toInt() ?? 1500,
      centerFreqsHz: ((map['centerFreqsHz'] as List?) ?? const [])
          .map((e) => (e as num).toInt())
          .toList(),
      systemPresets: ((map['presets'] as List?) ?? const [])
          .map((e) => e.toString())
          .toList(),
    );
  }
}

class EqState {
  const EqState({
    this.enabled = false,
    this.bandLevels = const [0, 0, 0, 0, 0],
    this.bassBoost = 0,
    this.loudness = 0,
    this.virtualizer = 0,
    this.crossfadeSeconds = 0,
    this.info = const EqInfo(),
    this.customPresets = const [],
    this.activePresetName,
  });

  final bool enabled;
  final List<int> bandLevels;
  final int bassBoost; // 0..1000
  final int loudness; // 0..1500 mB
  final int virtualizer; // 0..1000
  final int crossfadeSeconds; // 0..12
  final EqInfo info;
  final List<DbEqPreset> customPresets;
  final String? activePresetName;

  EqState copyWith({
    bool? enabled,
    List<int>? bandLevels,
    int? bassBoost,
    int? loudness,
    int? virtualizer,
    int? crossfadeSeconds,
    EqInfo? info,
    List<DbEqPreset>? customPresets,
    String? activePresetName,
    bool clearActivePreset = false,
  }) {
    return EqState(
      enabled: enabled ?? this.enabled,
      bandLevels: bandLevels ?? this.bandLevels,
      bassBoost: bassBoost ?? this.bassBoost,
      loudness: loudness ?? this.loudness,
      virtualizer: virtualizer ?? this.virtualizer,
      crossfadeSeconds: crossfadeSeconds ?? this.crossfadeSeconds,
      info: info ?? this.info,
      customPresets: customPresets ?? this.customPresets,
      activePresetName: clearActivePreset
          ? null
          : (activePresetName ?? this.activePresetName),
    );
  }
}

final eqControllerProvider =
    NotifierProvider<EqController, EqState>(EqController.new);

class EqController extends Notifier<EqState> {
  static const _channel = MethodChannel('openplayer/fx');
  static const _prefEnabled = 'fx_enabled';
  static const _prefBands = 'fx_bands';
  static const _prefBass = 'fx_bass';
  static const _prefLoudness = 'fx_loudness';
  static const _prefVirtualizer = 'fx_virtualizer';
  static const _prefCrossfade = 'fx_crossfade_sec';

  final Set<int> _attachedSessions = {};
  StreamSubscription<List<int>>? _sessionSub;

  @override
  EqState build() {
    ref.onDispose(() {
      _sessionSub?.cancel();
    });
    Future.microtask(_init);
    return const EqState();
  }

  Future<void> _init() async {
    final prefs = await SharedPreferences.getInstance();
    final enabled = prefs.getBool(_prefEnabled) ?? false;
    final bass = prefs.getInt(_prefBass) ?? 0;
    final loudness = prefs.getInt(_prefLoudness) ?? 0;
    final virtualizer = prefs.getInt(_prefVirtualizer) ?? 0;
    final crossfade = (prefs.getInt(_prefCrossfade) ?? 0).clamp(0, 12);

    List<int> bands = const [0, 0, 0, 0, 0];
    final rawBands = prefs.getString(_prefBands);
    if (rawBands != null) {
      try {
        bands = (jsonDecode(rawBands) as List<dynamic>)
            .map((e) => (e as num).toInt())
            .toList();
      } catch (_) {}
    }

    state = state.copyWith(
      enabled: enabled,
      bandLevels: bands,
      bassBoost: bass,
      loudness: loudness,
      virtualizer: virtualizer,
      crossfadeSeconds: crossfade,
    );

    await _loadCustomPresets();

    final handler = ref.read(audioHandlerProvider);
    if (crossfade > 0) {
      await handler.setCrossfadeSeconds(crossfade);
    }

    _sessionSub = handler.sessionIdsStream.listen(_attachSessions);
    await _attachSessions(handler.currentSessionIds);
  }

  Future<void> _attachSessions(List<int> sessionIds) async {
    for (final sid in sessionIds) {
      if (sid <= 0 || _attachedSessions.contains(sid)) continue;
      try {
        final rawInfo = await _channel.invokeMethod<Map<dynamic, dynamic>>(
          'attach',
          {'sessionId': sid},
        );
        _attachedSessions.add(sid);
        if (rawInfo != null) {
          final info = EqInfo.fromMap(rawInfo);
          final adjustedBands = List<int>.generate(
            info.bands > 0 ? info.bands : state.bandLevels.length,
            (i) => i < state.bandLevels.length ? state.bandLevels[i] : 0,
          );
          state = state.copyWith(info: info, bandLevels: adjustedBands);
        }
        await _pushAllFxToNative();
      } catch (_) {}
    }
  }

  Future<void> _pushAllFxToNative() async {
    try {
      await _channel.invokeMethod('setEnabled', {'enabled': state.enabled});
      for (var i = 0; i < state.bandLevels.length; i++) {
        await _channel.invokeMethod('setBandLevel', {
          'band': i,
          'levelMb': state.bandLevels[i],
        });
      }
      await _channel.invokeMethod('setBassBoost', {'strength': state.bassBoost});
      await _channel.invokeMethod('setLoudness', {'gainMb': state.loudness});
      await _channel
          .invokeMethod('setVirtualizer', {'strength': state.virtualizer});
    } catch (_) {}
  }

  Future<void> setEnabled(bool val) async {
    state = state.copyWith(enabled: val);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_prefEnabled, val);
    await _pushAllFxToNative();
  }

  Future<void> setBandLevel(int band, int levelMb) async {
    final next = List<int>.from(state.bandLevels);
    if (band >= 0 && band < next.length) {
      next[band] = levelMb;
    }
    state = state.copyWith(bandLevels: next, clearActivePreset: true);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefBands, jsonEncode(next));
    try {
      await _channel.invokeMethod('setBandLevel', {
        'band': band,
        'levelMb': levelMb,
      });
    } catch (_) {}
  }

  Future<void> applySystemPreset(int index, String name) async {
    try {
      final levels = await _channel.invokeMethod<List<dynamic>>(
        'useSystemPreset',
        {'presetIndex': index},
      );
      if (levels != null && levels.isNotEmpty) {
        final next = levels.map((e) => (e as num).toInt()).toList();
        state = state.copyWith(bandLevels: next, activePresetName: name);
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(_prefBands, jsonEncode(next));
      }
    } catch (_) {}
  }

  Future<void> setBassBoost(int strength) async {
    state = state.copyWith(bassBoost: strength);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_prefBass, strength);
    try {
      await _channel.invokeMethod('setBassBoost', {'strength': strength});
      await _channel.invokeMethod('setEnabled', {'enabled': state.enabled});
    } catch (_) {}
  }

  Future<void> setLoudness(int gainMb) async {
    state = state.copyWith(loudness: gainMb);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_prefLoudness, gainMb);
    try {
      await _channel.invokeMethod('setLoudness', {'gainMb': gainMb});
      await _channel.invokeMethod('setEnabled', {'enabled': state.enabled});
    } catch (_) {}
  }

  Future<void> setVirtualizer(int strength) async {
    state = state.copyWith(virtualizer: strength);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_prefVirtualizer, strength);
    try {
      await _channel.invokeMethod('setVirtualizer', {'strength': strength});
      await _channel.invokeMethod('setEnabled', {'enabled': state.enabled});
    } catch (_) {}
  }

  Future<void> setCrossfadeSeconds(int seconds) async {
    final clamped = seconds.clamp(0, 12);
    state = state.copyWith(crossfadeSeconds: clamped);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_prefCrossfade, clamped);
    await ref.read(audioHandlerProvider).setCrossfadeSeconds(clamped);
  }

  Future<void> _loadCustomPresets() async {
    final db = ref.read(appDatabaseProvider);
    final rows = await db.select(db.dbEqPresets).get();
    state = state.copyWith(customPresets: rows);
  }

  Future<void> saveCustomPreset(String name) async {
    final clean = name.trim();
    if (clean.isEmpty) return;
    final db = ref.read(appDatabaseProvider);
    await db.into(db.dbEqPresets).insert(
          DbEqPresetsCompanion.insert(
            id: 'eq_${DateTime.now().millisecondsSinceEpoch}',
            name: clean,
            gainsJson: jsonEncode(state.bandLevels),
            bassBoost: Value(state.bassBoost),
            loudness: Value(state.loudness),
            virtualizer: Value(state.virtualizer),
            isBuiltIn: const Value(false),
          ),
        );
    state = state.copyWith(activePresetName: clean);
    await _loadCustomPresets();
  }

  Future<void> applyCustomPreset(DbEqPreset preset) async {
    try {
      final bands = (jsonDecode(preset.gainsJson) as List<dynamic>)
          .map((e) => (e as num).toInt())
          .toList();
      state = state.copyWith(
        bandLevels: bands,
        bassBoost: preset.bassBoost,
        loudness: preset.loudness,
        virtualizer: preset.virtualizer,
        activePresetName: preset.name,
      );
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_prefBands, jsonEncode(bands));
      await prefs.setInt(_prefBass, preset.bassBoost);
      await prefs.setInt(_prefLoudness, preset.loudness);
      await prefs.setInt(_prefVirtualizer, preset.virtualizer);
      await _pushAllFxToNative();
    } catch (_) {}
  }

  Future<void> deleteCustomPreset(String id) async {
    final db = ref.read(appDatabaseProvider);
    await (db.delete(db.dbEqPresets)..where((t) => t.id.equals(id))).go();
    await _loadCustomPresets();
  }
}
