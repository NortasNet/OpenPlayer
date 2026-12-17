import 'dart:async';
import 'dart:io';
import 'package:drift/drift.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/providers.dart';
import '../data/db/app_database.dart';
import '../data/models/track.dart';
import 'theme_config.dart';

class ThemeState {
  const ThemeState({
    this.config = const ThemeConfig(),
    this.coverSeedColor,
    this.userPresets = const [],
    this.activePresetId = 'neon_night',
  });

  final ThemeConfig config;
  final Color? coverSeedColor;
  final List<DbThemePreset> userPresets;
  final String? activePresetId;

  ThemeState copyWith({
    ThemeConfig? config,
    Color? coverSeedColor,
    bool clearCoverSeed = false,
    List<DbThemePreset>? userPresets,
    String? activePresetId,
    bool clearActivePreset = false,
  }) {
    return ThemeState(
      config: config ?? this.config,
      coverSeedColor:
          clearCoverSeed ? null : (coverSeedColor ?? this.coverSeedColor),
      userPresets: userPresets ?? this.userPresets,
      activePresetId:
          clearActivePreset ? null : (activePresetId ?? this.activePresetId),
    );
  }
}

final themeControllerProvider =
    NotifierProvider<ThemeController, ThemeState>(ThemeController.new);

class ThemeController extends Notifier<ThemeState> {
  static const _prefKey = 'active_theme_config_json';
  static const _prefPresetId = 'active_theme_preset_id';
  static const _prefMigratedStableColor = 'migrated_stable_color_v1';

  final Map<String, Color> _coverColorCache = {};
  StreamSubscription<Track?>? _trackSub;

  @override
  ThemeState build() {
    ref.onDispose(() => _trackSub?.cancel());
    Future.microtask(_init);
    return const ThemeState();
  }

  Future<void> _init() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_prefKey);
    final presetId = prefs.getString(_prefPresetId);
    var loaded = raw != null ? ThemeConfig.tryParseJson(raw) : const ThemeConfig();

    // One-time migration from legacy default ColorSource.cover so tapping tracks
    // does not unexpectedly recolor the whole UI unless the user opts into it.
    if (!(prefs.getBool(_prefMigratedStableColor) ?? false)) {
      await prefs.setBool(_prefMigratedStableColor, true);
      if (loaded.colorSource == ColorSource.cover && presetId != 'amoled') {
        loaded = loaded.copyWith(colorSource: ColorSource.custom);
        await prefs.setString(_prefKey, loaded.toJsonString());
      }
    }

    state = state.copyWith(config: loaded, activePresetId: presetId);

    await _loadUserPresets();

    final handler = ref.read(audioHandlerProvider);
    unawaited(_syncLockscreenBackdrop(loaded));
    _trackSub = handler.currentTrackStream.listen((track) {
      if (track != null && state.config.colorSource == ColorSource.cover) {
        _extractCoverColor(track);
      }
    });
    if (handler.currentTrack != null &&
        loaded.colorSource == ColorSource.cover) {
      await _extractCoverColor(handler.currentTrack!);
    }
  }

  Future<void> _loadUserPresets() async {
    final db = ref.read(appDatabaseProvider);
    final rows = await (db.select(db.dbThemePresets)
          ..orderBy([(t) => OrderingTerm.desc(t.createdAt)]))
        .get();
    state = state.copyWith(userPresets: rows);
  }

  Future<void> _extractCoverColor(Track track) async {
    if (state.config.colorSource != ColorSource.cover) return;
    if (_coverColorCache.containsKey(track.key)) {
      state = state.copyWith(coverSeedColor: _coverColorCache[track.key]);
      return;
    }

    String? path = track.overrideCoverPath;
    path ??= await ref.read(metadataReaderProvider).getCoverPath(
          track.key,
          track.path,
          uri: track.uri,
          albumId: track.albumId,
          album: track.rawAlbum,
          folder: track.folder,
        );

    if (state.config.colorSource != ColorSource.cover) return;

    if (path == null || !File(path).existsSync()) {
      state = state.copyWith(clearCoverSeed: true);
      return;
    }

    try {
      final extracted = await ColorScheme.fromImageProvider(
        provider: FileImage(File(path)),
        brightness: Brightness.dark,
      );
      _coverColorCache[track.key] = extracted.primary;
      if (state.config.colorSource == ColorSource.cover &&
          ref.read(audioHandlerProvider).currentTrack?.key == track.key) {
        state = state.copyWith(coverSeedColor: extracted.primary);
      }
    } catch (_) {}
  }

  Future<void> updateConfig(
    ThemeConfig next, {
    String? presetId,
    bool clearPresetId = true,
  }) async {
    state = state.copyWith(
      config: next,
      clearCoverSeed: next.colorSource != ColorSource.cover,
      activePresetId: presetId,
      clearActivePreset: clearPresetId && presetId == null,
    );
    if (next.colorSource == ColorSource.cover) {
      final current = ref.read(audioHandlerProvider).currentTrack;
      if (current != null) {
        unawaited(_extractCoverColor(current));
      }
    }
    unawaited(_syncLockscreenBackdrop(next));
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefKey, next.toJsonString());
    if (presetId != null) {
      await prefs.setString(_prefPresetId, presetId);
    } else if (clearPresetId) {
      await prefs.remove(_prefPresetId);
    }
  }

  Future<void> _syncLockscreenBackdrop(ThemeConfig cfg) async {
    try {
      await ref.read(audioHandlerProvider).syncThemeBackdrop(
            globalBgPath: cfg.customBgImagePath,
            useGlobalCustomBg: cfg.bg == BackgroundStyle.customImage,
            seedArgb: cfg.seed.toARGB32(),
            accentArgb: cfg.accent.toARGB32(),
            widgetStyle: cfg.widgetStyle.name,
            widgetOpacity: cfg.widgetOpacity,
            widgetShowFavorite: cfg.widgetShowFavorite,
            shakeToSkip: cfg.shakeToSkip,
            shakeSensitivity: cfg.shakeSensitivity,
          );
    } catch (_) {}
  }

  Future<void> applyPreset(String id, ThemeConfig config) async {
    await updateConfig(config, presetId: id, clearPresetId: false);
  }

  Future<void> saveUserPreset(String name) async {
    final clean = name.trim();
    if (clean.isEmpty) return;
    final db = ref.read(appDatabaseProvider);
    final id = 'user_${DateTime.now().millisecondsSinceEpoch}';
    await db.into(db.dbThemePresets).insert(
          DbThemePresetsCompanion.insert(
            id: id,
            name: clean,
            json: state.config.toJsonString(),
            isBuiltIn: const Value(false),
            createdAt: DateTime.now().millisecondsSinceEpoch,
          ),
        );
    await _loadUserPresets();
    await applyPreset(id, state.config);
  }

  Future<void> deleteUserPreset(String id) async {
    final db = ref.read(appDatabaseProvider);
    await (db.delete(db.dbThemePresets)..where((t) => t.id.equals(id))).go();
    await _loadUserPresets();
  }

  Future<void> exportCurrentTheme(String name) async {
    final dir = await getTemporaryDirectory();
    final safeName = name
        .trim()
        .replaceAll(RegExp(r'[^\w\-\u0400-\u04FF]+'), '_')
        .replaceAll(RegExp(r'^_+|_+$'), '');
    final fileName = '${safeName.isEmpty ? "openplayer_theme" : safeName}.optheme';
    final file = File(p.join(dir.path, fileName));
    await file.writeAsString(state.config.toJsonString());

    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(file.path)],
        subject: 'OpenPlayer Theme: $name',
      ),
    );
  }

  Future<bool> importThemeFile() async {
    final files = await FilePicker.pickFiles(type: FileType.any);
    if (files.isEmpty) return false;
    final picked = files.first;
    final path = picked.path;
    if (path == null) return false;
    final raw = await File(path).readAsString();

    final parsed = ThemeConfig.tryParseJson(raw);
    await updateConfig(parsed);
    final baseName = p.basenameWithoutExtension(picked.name);
    await saveUserPreset(baseName.isEmpty ? 'Импортированная тема' : baseName);
    return true;
  }
}
