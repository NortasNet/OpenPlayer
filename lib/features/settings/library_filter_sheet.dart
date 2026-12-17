import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import '../library/library_controller.dart';

Future<void> showLibraryFilterSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => const _LibraryFilterSheet(),
  );
}

class _LibraryFilterSheet extends ConsumerWidget {
  const _LibraryFilterSheet();

  static const _durationPresets = [0, 10, 15, 30, 60];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lib = ref.watch(libraryControllerProvider);
    final ctrl = ref.read(libraryControllerProvider.notifier);
    final scheme = Theme.of(context).colorScheme;

    // Group all scanned tracks by folder path
    final folderCounts = <String, int>{};
    for (final t in lib.allTracks) {
      folderCounts[t.folder] = (folderCounts[t.folder] ?? 0) + 1;
    }
    final folders = folderCounts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    final hasFilters =
        lib.minDurationSec > 0 || lib.blacklistedFolders.isNotEmpty;
    final hiddenTotal = lib.allTracks.length - lib.tracks.length;

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.72,
      minChildSize: 0.45,
      maxChildSize: 0.92,
      builder: (context, scrollController) {
        return ListView(
          controller: scrollController,
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Фильтр аудио и папок',
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        hiddenTotal > 0
                            ? 'Показано ${lib.tracks.length} из ${lib.allTracks.length} (скрыто $hiddenTotal)'
                            : 'Показаны все ${lib.allTracks.length} аудиозаписей',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                      ),
                    ],
                  ),
                ),
                if (hasFilters)
                  TextButton(
                    onPressed: ctrl.clearFilters,
                    child: const Text('Сбросить'),
                  ),
              ],
            ),
            const SizedBox(height: 18),
            Text(
              'Скрывать короткие аудио',
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    color: scheme.primary,
                    fontWeight: FontWeight.w700,
                  ),
            ),
            const SizedBox(height: 4),
            Text(
              'Убирает голосовые сообщения, рингтоны и звуки уведомлений из списка треков',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _durationPresets.map((sec) {
                final label = sec == 0 ? 'Выкл (все)' : 'Короче $sec сек';
                return ChoiceChip(
                  label: Text(label),
                  selected: lib.minDurationSec == sec,
                  onSelected: (_) => ctrl.setMinDurationSec(sec),
                );
              }).toList(),
            ),
            if (lib.hiddenByDurationCount > 0) ...[
              const SizedBox(height: 8),
              Text(
                'Скрыто по длительности: ${lib.hiddenByDurationCount}',
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: scheme.primary,
                    ),
              ),
            ],
            const SizedBox(height: 22),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Папки медиатеки',
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          color: scheme.primary,
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                ),
                if (lib.blacklistedFolders.isNotEmpty)
                  Text(
                    'Скрыто папок: ${lib.blacklistedFolders.length}',
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: scheme.error,
                          fontWeight: FontWeight.w600,
                        ),
                  ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              'Выключи тумблер у папки, чтобы скрыть её треки (файлы на телефоне не удаляются)',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
            ),
            const SizedBox(height: 10),
            if (folders.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 20),
                child: Center(child: Text('Папки с музыкой пока не найдены')),
              )
            else
              ...folders.map((entry) {
                final folderPath = entry.key;
                final count = entry.value;
                final blocked = lib.blacklistedFolders.contains(folderPath);
                final shortName = _folderTitle(folderPath);
                final shortPath = _shortenPath(folderPath);

                return Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  color: blocked
                      ? scheme.errorContainer.withValues(alpha: 0.22)
                      : scheme.surfaceContainerHigh.withValues(alpha: 0.55),
                  child: SwitchListTile(
                    value: !blocked,
                    onChanged: (_) => ctrl.toggleFolderBlacklist(folderPath),
                    secondary: Icon(
                      blocked
                          ? Icons.folder_off_rounded
                          : Icons.folder_rounded,
                      color: blocked ? scheme.error : scheme.primary,
                    ),
                    title: Text(
                      shortName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        decoration:
                            blocked ? TextDecoration.lineThrough : null,
                      ),
                    ),
                    subtitle: Text(
                      '$count тр. • $shortPath',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                    ),
                  ),
                );
              }),
          ],
        );
      },
    );
  }

  String _folderTitle(String path) {
    final norm = path.replaceAll('\\', '/');
    final idx = norm.lastIndexOf('/');
    if (idx < 0 || idx == norm.length - 1) return norm.isEmpty ? 'Корень' : norm;
    return norm.substring(idx + 1);
  }

  String _shortenPath(String path) {
    return path
        .replaceFirst('/storage/emulated/0/', '')
        .replaceFirst('/storage/emulated/0', 'Память');
  }
}
