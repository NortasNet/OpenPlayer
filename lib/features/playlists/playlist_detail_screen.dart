import 'dart:io';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import '../../core/providers.dart';
import '../../data/db/app_database.dart';
import '../../data/models/track.dart';
import '../../widgets/blurred_background.dart';
import '../../widgets/cover_art.dart';
import '../edit/edit_track_sheet.dart';
import '../library/library_controller.dart';
import '../player/mini_player.dart';

class SmartPlaylistDetailScreen extends ConsumerWidget {
  const SmartPlaylistDetailScreen({
    super.key,
    required this.title,
    required this.icon,
    required this.accentColor,
    required this.filter,
  });

  final String title;
  final IconData icon;
  final Color accentColor;
  final List<Track> Function(List<Track> all) filter;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final allTracks = ref.watch(libraryControllerProvider).tracks;
    final tracks = filter(allTracks);
    final currentTrack = ref.watch(currentTrackProvider).value;
    final handler = ref.read(audioHandlerProvider);

    return AmbientBackdrop(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          title: Text(title),
        actions: [
          if (tracks.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.play_arrow_rounded),
              tooltip: 'Играть все',
              onPressed: () => handler.playQueue(tracks, initialIndex: 0),
            ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: tracks.isEmpty
                ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(icon, size: 54, color: accentColor),
                        const SizedBox(height: 12),
                        const Text('Пока пусто'),
                      ],
                    ),
                  )
                : ListView.builder(
                    itemCount: tracks.length,
                    itemBuilder: (_, idx) {
                      final t = tracks[idx];
                      final isCurrent = currentTrack?.key == t.key;
                      return ListTile(
                        leading: CoverArt(track: t, size: 48),
                        title: Text(
                          t.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: isCurrent
                              ? TextStyle(
                                  color: Theme.of(context).colorScheme.primary,
                                  fontWeight: FontWeight.w700,
                                )
                              : null,
                        ),
                        subtitle: Text(
                          '${t.artist} • ${t.playCount > 0 ? "${t.playCount} просл." : t.album}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        trailing: IconButton(
                          icon: const Icon(Icons.edit_rounded, size: 20),
                          onPressed: () => showEditTrackSheet(context, t),
                        ),
                        onTap: () => handler.playQueue(tracks, initialIndex: idx),
                      );
                    },
                  ),
          ),
          const MiniPlayer(),
        ],
      ),
    ),
    );
  }
}

class CustomPlaylistDetailScreen extends ConsumerWidget {
  const CustomPlaylistDetailScreen({
    super.key,
    required this.playlist,
  });

  final DbPlaylist playlist;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final allTracks = ref.watch(libraryControllerProvider).tracks;
    final byKey = {for (final t in allTracks) t.key: t};
    final repo = ref.read(playlistRepositoryProvider);
    final handler = ref.read(audioHandlerProvider);
    final currentTrack = ref.watch(currentTrackProvider).value;

    return AmbientBackdrop(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          title: Text(playlist.name),
        actions: [
          IconButton(
            icon: const Icon(Icons.playlist_add_rounded),
            tooltip: 'Добавить треки',
            onPressed: () => _pickTracksToAdd(context, ref, allTracks),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: StreamBuilder<List<DbPlaylistEntry>>(
              stream: repo.watchEntries(playlist.id),
              builder: (context, snapshot) {
                final entries = snapshot.data ?? const <DbPlaylistEntry>[];
                final resolved = <(DbPlaylistEntry, Track)>[];
                for (final e in entries) {
                  final t = byKey[e.trackKey];
                  if (t != null) resolved.add((e, t));
                }

                if (resolved.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (playlist.coverPath != null &&
                            File(playlist.coverPath!).existsSync())
                          ClipRRect(
                            borderRadius: BorderRadius.circular(18),
                            child: Image.file(
                              File(playlist.coverPath!),
                              width: 96,
                              height: 96,
                              fit: BoxFit.cover,
                            ),
                          )
                        else
                          Icon(
                            Icons.queue_music_rounded,
                            size: 64,
                            color: playlist.color != null
                                ? Color(playlist.color!)
                                : Theme.of(context).colorScheme.primary,
                          ),
                        const SizedBox(height: 12),
                        const Text('В плейлисте пока нет треков'),
                        const SizedBox(height: 12),
                        FilledButton.icon(
                          onPressed: () =>
                              _pickTracksToAdd(context, ref, allTracks),
                          icon: const Icon(Icons.add_rounded),
                          label: const Text('Добавить треки'),
                        ),
                      ],
                    ),
                  );
                }

                final tracks = resolved.map((r) => r.$2).toList();
                return Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                      child: Row(
                        children: [
                          Text(
                            '${resolved.length} треков • перетащите для сортировки',
                            style: Theme.of(context).textTheme.labelMedium,
                          ),
                          const Spacer(),
                          FilledButton.tonalIcon(
                            onPressed: () =>
                                handler.playQueue(tracks, initialIndex: 0),
                            icon: const Icon(Icons.play_arrow_rounded),
                            label: const Text('Играть'),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: ReorderableListView.builder(
                        itemCount: resolved.length,
                        onReorderItem: (oldIdx, newIdx) {
                          repo.reorderPlaylist(playlist.id, oldIdx, newIdx);
                        },
                        itemBuilder: (_, idx) {
                          final entry = resolved[idx].$1;
                          final track = resolved[idx].$2;
                          final isCurrent = currentTrack?.key == track.key;

                          return ListTile(
                            key: ValueKey(entry.id),
                            leading: CoverArt(track: track, size: 46),
                            title: Text(
                              track.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: isCurrent
                                  ? TextStyle(
                                      color:
                                          Theme.of(context).colorScheme.primary,
                                      fontWeight: FontWeight.w700,
                                    )
                                  : null,
                            ),
                            subtitle: Text(
                              track.artist,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  icon: const Icon(
                                    Icons.remove_circle_outline_rounded,
                                    size: 20,
                                  ),
                                  onPressed: () =>
                                      repo.removeEntry(playlist.id, entry.id),
                                ),
                                const Icon(Icons.drag_handle_rounded),
                              ],
                            ),
                            onTap: () =>
                                handler.playQueue(tracks, initialIndex: idx),
                          );
                        },
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
          const MiniPlayer(),
        ],
      ),
    ),
    );
  }

  Future<void> _pickTracksToAdd(
    BuildContext context,
    WidgetRef ref,
    List<Track> allTracks,
  ) async {
    final selected = <String>{};
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            return DraggableScrollableSheet(
              initialChildSize: 0.75,
              maxChildSize: 0.92,
              minChildSize: 0.4,
              expand: false,
              builder: (_, scrollCtrl) {
                return Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 0, 12, 8),
                      child: Row(
                        children: [
                          Text(
                            'Выбрать треки (${selected.length})',
                            style: Theme.of(ctx)
                                .textTheme
                                .titleMedium
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                          const Spacer(),
                          FilledButton(
                            onPressed: selected.isEmpty
                                ? null
                                : () async {
                                    await ref
                                        .read(playlistRepositoryProvider)
                                        .addTracksToPlaylist(
                                          playlist.id,
                                          selected.toList(),
                                        );
                                    if (ctx.mounted) Navigator.pop(ctx);
                                  },
                            child: const Text('Добавить'),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: ListView.builder(
                        controller: scrollCtrl,
                        itemCount: allTracks.length,
                        itemBuilder: (_, idx) {
                          final t = allTracks[idx];
                          final checked = selected.contains(t.key);
                          return CheckboxListTile(
                            value: checked,
                            secondary: CoverArt(track: t, size: 42),
                            title: Text(
                              t.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            subtitle: Text(
                              t.artist,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            onChanged: (v) {
                              setModalState(() {
                                if (v == true) {
                                  selected.add(t.key);
                                } else {
                                  selected.remove(t.key);
                                }
                              });
                            },
                          );
                        },
                      ),
                    ),
                  ],
                );
              },
            );
          },
        );
      },
    );
  }
}
