import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import '../../audio/sleep_timer.dart';
import '../../core/providers.dart';
import '../../data/backup/backup_service.dart';
import '../../theme/theme_controller.dart';
import '../library/library_controller.dart';

Future<void> showBackupRestoreSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    builder: (_) => const _BackupRestoreSheet(),
  );
}

class _BackupRestoreSheet extends ConsumerStatefulWidget {
  const _BackupRestoreSheet();

  @override
  ConsumerState<_BackupRestoreSheet> createState() => _BackupRestoreSheetState();
}

class _BackupRestoreSheetState extends ConsumerState<_BackupRestoreSheet> {
  bool _busy = false;

  Future<void> _exportBackup() async {
    setState(() => _busy = true);
    try {
      final service = BackupService(ref.read(appDatabaseProvider));
      final lib = ref.read(libraryControllerProvider);
      final theme = ref.read(themeControllerProvider).config;
      final sleep = ref.read(sleepTimerProvider);

      await service.exportAndShare(
        activeTheme: theme,
        minDurationSec: lib.minDurationSec,
        blacklistedFolders: lib.blacklistedFolders,
        sortOrder: lib.sortOrder.index,
        sortAscending: lib.sortAscending,
        sleepFadeOutSec: sleep.fadeOutSeconds,
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Ошибка экспорта: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _importBackup() async {
    setState(() => _busy = true);
    try {
      final files = await FilePicker.pickFiles(type: FileType.any);
      if (files.isEmpty || files.first.path == null) {
        if (mounted) setState(() => _busy = false);
        return;
      }
      final raw = await File(files.first.path!).readAsString();
      final summary = BackupService.inspectBackupJson(raw);
      if (summary == null) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Выбранный файл не является резервной копией OpenPlayer'),
            ),
          );
        }
        if (mounted) setState(() => _busy = false);
        return;
      }

      if (!mounted) return;
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Восстановить данные?'),
          content: Text(
            'В файле найдено:\n'
            '• Плейлистов: ${summary.playlistsCount}\n'
            '• Избранных треков: ${summary.favoritesCount}\n'
            '• Правок тегов/текстов/обоев: ${summary.overridesCount}\n'
            '• Сохранённых тем: ${summary.themePresetsCount}\n'
            '• Пресетов эквалайзера: ${summary.eqPresetsCount}\n'
            '${summary.hasThemeConfig ? '• Настройки оформления и фильтров' : ''}',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Отмена'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Восстановить'),
            ),
          ],
        ),
      );

      if (confirmed != true) {
        if (mounted) setState(() => _busy = false);
        return;
      }

      final service = BackupService(ref.read(appDatabaseProvider));
      final restoredTheme = await service.restoreFromJson(raw);
      if (restoredTheme != null) {
        await ref.read(themeControllerProvider.notifier).updateConfig(restoredTheme);
      }
      await ref.read(libraryControllerProvider.notifier).reloadPrefsAndDb();
      ref.invalidate(playlistsStreamProvider);

      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Резервная копия успешно восстановлена!')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Ошибка восстановления: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(Icons.backup_rounded, color: scheme.primary),
                const SizedBox(width: 10),
                Text(
                  'Резервная копия',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              'Сохраняет одним файлом (.opbackup) все плейлисты, лайки, статистику, переименованные треки, тексты песен, привязанные обои, тему и фильтры папок.',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
            ),
            const SizedBox(height: 18),
            FilledButton.icon(
              onPressed: _busy ? null : _exportBackup,
              icon: _busy
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.upload_file_rounded),
              label: const Text('Создать резервную копию (.opbackup)'),
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: _busy ? null : _importBackup,
              icon: const Icon(Icons.download_rounded),
              label: const Text('Восстановить из файла'),
            ),
          ],
        ),
      ),
    );
  }
}
