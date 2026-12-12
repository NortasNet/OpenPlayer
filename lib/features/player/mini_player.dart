import 'dart:ui';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import '../../core/providers.dart';
import '../../theme/theme_config.dart';
import '../../theme/theme_controller.dart';
import '../../widgets/cover_art.dart';
import '../library/library_controller.dart';

class MiniPlayer extends ConsumerWidget {
  const MiniPlayer({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final track = ref.watch(currentTrackProvider).value;
    if (track == null) return const SizedBox.shrink();

    final playing = ref.watch(playingProvider).value ?? false;
    final position = ref.watch(positionProvider).value ?? Duration.zero;
    final duration = ref.watch(durationProvider).value ?? track.duration;
    final cfg = ref.watch(themeControllerProvider).config;

    final totalMs = duration.inMilliseconds;
    final progress =
        totalMs > 0 ? (position.inMilliseconds / totalMs).clamp(0.0, 1.0) : 0.0;

    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final handler = ref.read(audioHandlerProvider);
    final radius = cfg.cornerRadius.clamp(12.0, 24.0);

    final inner = Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: cfg.glassPanels
              ? [
                  scheme.surfaceContainerHigh.withValues(alpha: 0.78),
                  scheme.surfaceContainer.withValues(alpha: 0.72),
                ]
              : [
                  scheme.surfaceContainerHigh,
                  scheme.surfaceContainer,
                ],
        ),
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(
          color: Colors.white.withValues(alpha: isDark ? 0.12 : 0.2),
        ),
        boxShadow: [
          BoxShadow(
            color: scheme.primary.withValues(alpha: isDark ? 0.16 : 0.10),
            blurRadius: 22,
            offset: const Offset(0, 6),
          ),
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.32),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Yandex Music style thin glowing progress bar along top edge
          LinearProgressIndicator(
            value: progress,
            minHeight: 2.5,
            backgroundColor: Colors.white.withValues(alpha: 0.08),
            valueColor: AlwaysStoppedAnimation(scheme.primary),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 8, 6, 8),
            child: Row(
              children: [
                CoverArt(
                  track: track,
                  size: 44,
                  borderRadius: 10,
                  shape: cfg.coverShape == CoverShape.circle
                      ? CoverShape.circle
                      : CoverShape.rounded,
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        track.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                      const SizedBox(height: 1),
                      Text(
                        track.artist,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  icon: Icon(
                    track.favorite
                        ? Icons.favorite_rounded
                        : Icons.favorite_border_rounded,
                    size: 22,
                    color: track.favorite
                        ? const Color(0xFFF43F5E)
                        : scheme.onSurfaceVariant,
                  ),
                  onPressed: () => ref
                      .read(libraryControllerProvider.notifier)
                      .toggleFavorite(track.key),
                ),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  icon: Icon(
                    playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
                    size: 28,
                    color: scheme.onSurface,
                  ),
                  onPressed: () => playing ? handler.pause() : handler.play(),
                ),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(Icons.skip_next_rounded, size: 24),
                  onPressed: handler.skipToNext,
                ),
              ],
            ),
          ),
        ],
      ),
    );

    return GestureDetector(
      onTap: () => context.push('/player'),
      onHorizontalDragEnd: (details) {
        final v = details.primaryVelocity ?? 0;
        if (v < -300) {
          handler.skipToNext();
        } else if (v > 300) {
          handler.skipToPrevious();
        }
      },
      child: Padding(
        padding: const EdgeInsets.fromLTRB(10, 4, 10, 8),
        child: cfg.glassPanels
            ? ClipRRect(
                borderRadius: BorderRadius.circular(radius),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                  child: inner,
                ),
              )
            : inner,
      ),
    );
  }
}
