import 'dart:io';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import '../../core/providers.dart';
import '../../data/db/app_database.dart';
import '../../data/models/track.dart';
import '../library/library_controller.dart';
import '../library/library_screen.dart';
import 'playlist_detail_screen.dart';

class PlaylistsTab extends ConsumerWidget {
  const PlaylistsTab({super.key});

  static const _palette = <int>[
    0xFF00E5A3,
    0xFF38BDF8,
    0xFFA855F7,
    0xFFF43F5E,
    0xFFF59E0B,
    0xFFEC4899,
    0xFF6366F1,
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final playlistsAsync = ref.watch(playlistsStreamProvider);
    final allTracks = ref.watch(libraryControllerProvider).tracks;
    final scheme = Theme.of(context).colorScheme;

    final favCount = allTracks.where((t) => t.favorite).length;
    final frequentCount = allTracks.where((t) => t.playCount > 0).length;
    final recentCount = allTracks.length > 50 ? 50 : allTracks.length;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      children: [
        Text(
          'Умные плейлисты',
          style: Theme.of(context)
              .textTheme
              .labelLarge
              ?.copyWith(color: scheme.onSurfaceVariant),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: _SmartCard(
                title: 'Избранное',
                count: favCount,
                icon: Icons.favorite_rounded,
                color: const Color(0xFFF43F5E),
                onTap: () => Navigator.push(
                  context,
                  instantRoute<void>(
                    SmartPlaylistDetailScreen(
                      title: 'Избранное',
                      icon: Icons.favorite_rounded,
                      accentColor: const Color(0xFFF43F5E),
                      filter: (all) => all.where((t) => t.favorite).toList(),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _SmartCard(
                title: 'Часто слушаю',
                count: frequentCount,
                icon: Icons.local_fire_department_rounded,
                color: const Color(0xFFF59E0B),
                onTap: () => Navigator.push(
                  context,
                  instantRoute<void>(
                    SmartPlaylistDetailScreen(
                      title: 'Часто слушаю',
                      icon: Icons.local_fire_department_rounded,
                      accentColor: const Color(0xFFF59E0B),
                      filter: (all) {
                        final list = all.where((t) => t.playCount > 0).toList()
                          ..sort((a, b) => b.playCount.compareTo(a.playCount));
                        return list;
                      },
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        _SmartCard(
          title: 'Недавно добавлено',
          count: recentCount,
          icon: Icons.new_releases_rounded,
          color: const Color(0xFF38BDF8),
          onTap: () => Navigator.push(
            context,
            instantRoute<void>(
              SmartPlaylistDetailScreen(
                title: 'Недавно добавлено',
                icon: Icons.new_releases_rounded,
                accentColor: const Color(0xFF38BDF8),
                filter: (all) {
                  final list = List<Track>.from(all)
                    ..sort((a, b) => b.dateAdded.compareTo(a.dateAdded));
                  return list.take(50).toList();
                },
              ),
            ),
          ),
        ),
        const SizedBox(height: 20),
        Row(
          children: [
            Text(
              'Мои плейлисты',
              style: Theme.of(context)
                  .textTheme
                  .labelLarge
                  ?.copyWith(color: scheme.onSurfaceVariant),
            ),
            const Spacer(),
            FilledButton.tonalIcon(
              onPressed: () => _showPlaylistEditor(context, ref),
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('Создать'),
            ),
          ],
        ),
        const SizedBox(height: 8),
        playlistsAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => Text('Ошибка: $e'),
          data: (playlists) {
            if (playlists.isEmpty) {
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 28),
                child: Center(
                  child: Text(
                    'Нет пользовательских плейлистов',
                    style: TextStyle(color: scheme.onSurfaceVariant),
                  ),
                ),
              );
            }
            return Column(
              children: playlists.map((item) {
                final pl = item.playlist;
                final color = pl.color != null
                    ? Color(pl.color!)
                    : scheme.primary;
                return Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    leading: pl.coverPath != null &&
                            File(pl.coverPath!).existsSync()
                        ? ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: Image.file(
                              File(pl.coverPath!),
                              width: 48,
                              height: 48,
                              fit: BoxFit.cover,
                            ),
                          )
                        : Container(
                            width: 48,
                            height: 48,
                            decoration: BoxDecoration(
                              color: color.withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Icon(Icons.queue_music_rounded, color: color),
                          ),
                    title: Text(
                      pl.name,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text('${item.count} треков'),
                    trailing: PopupMenuButton<String>(
                      onSelected: (action) {
                        if (action == 'edit') {
                          _showPlaylistEditor(context, ref, existing: pl);
                        } else if (action == 'delete') {
                          ref
                              .read(playlistRepositoryProvider)
                              .deletePlaylist(pl.id);
                        }
                      },
                      itemBuilder: (_) => const [
                        PopupMenuItem(value: 'edit', child: Text('Изменить')),
                        PopupMenuItem(value: 'delete', child: Text('Удалить')),
                      ],
                    ),
                    onTap: () => Navigator.push(
                      context,
                      instantRoute<void>(
                        CustomPlaylistDetailScreen(playlist: pl),
                      ),
                    ),
                  ),
                );
              }).toList(),
            );
          },
        ),
      ],
    );
  }

  Future<void> _showPlaylistEditor(
    BuildContext context,
    WidgetRef ref, {
    DbPlaylist? existing,
  }) async {
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    int selectedColor = existing?.color ?? _palette.first;
    String? coverPath = existing?.coverPath;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) {
          return AlertDialog(
            title: Text(existing == null ? 'Новый плейлист' : 'Изменить плейлист'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    controller: nameCtrl,
                    autofocus: true,
                    decoration: const InputDecoration(
                      labelText: 'Название',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 14),
                  const Text('Цвет'),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _palette.map((c) {
                      final active = c == selectedColor;
                      return GestureDetector(
                        onTap: () => setState(() => selectedColor = c),
                        child: Container(
                          width: 30,
                          height: 30,
                          decoration: BoxDecoration(
                            color: Color(c),
                            shape: BoxShape.circle,
                            border: active
                                ? Border.all(color: Colors.white, width: 2.5)
                                : null,
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      OutlinedButton.icon(
                        onPressed: () async {
                          final picked = await ImagePicker().pickImage(
                            source: ImageSource.gallery,
                            maxWidth: 1000,
                            maxHeight: 1000,
                            imageQuality: 90,
                          );
                          if (picked == null) return;
                          final dir = await getApplicationSupportDirectory();
                          final plDir =
                              Directory(p.join(dir.path, 'playlist_covers'));
                          if (!await plDir.exists()) {
                            await plDir.create(recursive: true);
                          }
                          final dest = File(
                            p.join(
                              plDir.path,
                              'pl_${DateTime.now().millisecondsSinceEpoch}${p.extension(picked.path)}',
                            ),
                          );
                          await File(picked.path).copy(dest.path);
                          setState(() => coverPath = dest.path);
                        },
                        icon: const Icon(Icons.image_rounded, size: 18),
                        label: Text(coverPath == null ? 'Обложка' : 'Сменить'),
                      ),
                      if (coverPath != null)
                        IconButton(
                          icon: const Icon(Icons.clear_rounded),
                          onPressed: () => setState(() => coverPath = null),
                        ),
                    ],
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Отмена'),
              ),
              FilledButton(
                onPressed: () async {
                  final name = nameCtrl.text.trim();
                  if (name.isEmpty) return;
                  final repo = ref.read(playlistRepositoryProvider);
                  if (existing == null) {
                    await repo.createPlaylist(
                      name: name,
                      color: selectedColor,
                      coverPath: coverPath,
                    );
                  } else {
                    await repo.updatePlaylist(
                      id: existing.id,
                      name: name,
                      color: selectedColor,
                      coverPath: coverPath,
                      clearCover: coverPath == null,
                    );
                  }
                  if (ctx.mounted) Navigator.pop(ctx);
                },
                child: Text(existing == null ? 'Создать' : 'Сохранить'),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _SmartCard extends StatelessWidget {
  const _SmartCard({
    required this.title,
    required this.count,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  final String title;
  final int count;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              color.withValues(alpha: 0.22),
              color.withValues(alpha: 0.08),
            ],
          ),
          border: Border.all(color: color.withValues(alpha: 0.3)),
        ),
        child: Row(
          children: [
            Icon(icon, color: color, size: 28),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  Text(
                    '$count треков',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
