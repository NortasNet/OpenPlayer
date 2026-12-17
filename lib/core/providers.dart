import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../audio/open_audio_handler.dart';
import '../data/db/app_database.dart';
import '../data/models/track.dart';
import '../data/repositories/library_repository.dart';
import '../data/repositories/playlist_repository.dart';
import '../data/sources/media_scanner.dart';
import '../data/sources/metadata_reader.dart';

final appDatabaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(db.close);
  return db;
});

final libraryRepositoryProvider = Provider<LibraryRepository>((ref) {
  return LibraryRepository(ref.watch(appDatabaseProvider));
});

final playlistRepositoryProvider = Provider<PlaylistRepository>((ref) {
  return PlaylistRepository(ref.watch(appDatabaseProvider));
});

final playlistsStreamProvider = StreamProvider<List<PlaylistWithCount>>((ref) {
  return ref.watch(playlistRepositoryProvider).watchPlaylists();
});

final metadataReaderProvider = Provider<MetadataReaderService>((ref) {
  return MetadataReaderService();
});

final mediaScannerProvider = Provider<MediaScanner>((ref) {
  return MediaScanner();
});

/// Overridden in `main()` after `AudioService.init`.
final audioHandlerProvider = Provider<OpenAudioHandler>((ref) {
  throw UnimplementedError('audioHandlerProvider must be overridden in main()');
});

final currentTrackProvider = StreamProvider<Track?>((ref) {
  return ref.watch(audioHandlerProvider).currentTrackStream;
});

final queueProvider = StreamProvider<List<Track>>((ref) {
  return ref.watch(audioHandlerProvider).tracksQueueStream;
});

final currentIndexProvider = StreamProvider<int>((ref) {
  return ref.watch(audioHandlerProvider).currentTrackIndexStream;
});

final positionProvider = StreamProvider<Duration>((ref) {
  return ref.watch(audioHandlerProvider).positionStream;
});

final durationProvider = StreamProvider<Duration?>((ref) {
  return ref.watch(audioHandlerProvider).durationStream;
});

final playingProvider = StreamProvider<bool>((ref) {
  return ref.watch(audioHandlerProvider).playingStream;
});

final shuffleProvider = StreamProvider<bool>((ref) {
  return ref.watch(audioHandlerProvider).shuffleStream;
});

final repeatModeProvider = StreamProvider<RepeatModeX>((ref) {
  return ref.watch(audioHandlerProvider).repeatStream;
});

final playbackSpeedProvider = StreamProvider<double>((ref) {
  return ref.watch(audioHandlerProvider).speedStream;
});

final playbackPitchProvider = StreamProvider<double>((ref) {
  return ref.watch(audioHandlerProvider).pitchStream;
});
