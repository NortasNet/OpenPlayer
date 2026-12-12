import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import '../../core/providers.dart';

Future<void> showAddToPlaylistSheet(
  BuildContext context,
  List<String> trackKeys,
) {
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    builder: (_) => _AddToPlaylistSheet(trackKeys: trackKeys),
  );
}

class _AddToPlaylistSheet extends ConsumerWidget {
  const _AddToPlaylistSheet({required this.trackKeys});

  final List<String> trackKeys;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final playlistsAsync = ref.watch(playlistsStreamProvider);
    final repo = ref.read(playlistRepositoryProvider);

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Text(
                  'Добавить в плейлист',
                  style: Theme.of(context)
                      .textTheme
                      .titleLarge
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                const Spacer(),
                TextButton.icon(
                  onPressed: () async {
                    final name = await _askPlaylistName(context);
                    if (name == null || name.trim().isEmpty) return;
                    final id = await repo.createPlaylist(name: name);
                    await repo.addTracksToPlaylist(id, trackKeys);
                    if (context.mounted) Navigator.pop(context);
                  },
                  icon: const Icon(Icons.add_rounded),
                  label: const Text('Новый'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            playlistsAsync.when(
              loading: () => const Padding(
                padding: EdgeInsets.all(24),
                child: Center(child: CircularProgressIndicator()),
              ),
              error: (e, _) => Text('Ошибка: $e'),
              data: (playlists) {
                if (playlists.isEmpty) {
                  return const Padding(
                    padding: EdgeInsets.symmetric(vertical: 24),
                    child: Center(
                      child: Text('Плейлистов пока нет. Создайте первый!'),
                    ),
                  );
                }
                return ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 320),
                  child: ListView.builder(
                    shrinkWrap: true,
                    itemCount: playlists.length,
                    itemBuilder: (_, idx) {
                      final p = playlists[idx];
                      final color = p.playlist.color != null
                          ? Color(p.playlist.color!)
                          : Theme.of(context).colorScheme.primary;
                      return ListTile(
                        leading: CircleAvatar(
                          backgroundColor: color.withValues(alpha: 0.2),
                          child: Icon(Icons.queue_music_rounded, color: color),
                        ),
                        title: Text(p.playlist.name),
                        subtitle: Text('${p.count} треков'),
                        onTap: () async {
                          await repo.addTracksToPlaylist(
                            p.playlist.id,
                            trackKeys,
                          );
                          if (context.mounted) {
                            Navigator.pop(context);
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  'Добавлено в «${p.playlist.name}»',
                                ),
                              ),
                            );
                          }
                        },
                      );
                    },
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<String?> _askPlaylistName(BuildContext context) {
    final ctrl = TextEditingController();
    return showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Новый плейлист'),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          decoration: const InputDecoration(
            hintText: 'Название плейлиста',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Отмена'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, ctrl.text),
            child: const Text('Создать'),
          ),
        ],
      ),
    );
  }
}
