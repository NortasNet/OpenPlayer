import 'package:go_router/go_router.dart';
import '../features/downloads/downloads_screen.dart';
import '../features/equalizer/equalizer_screen.dart';
import '../features/library/library_screen.dart';
import '../features/player/now_playing_screen.dart';
import '../features/settings/appearance_editor.dart';
import '../features/stats/stats_screen.dart';

final appRouter = GoRouter(
  initialLocation: '/',
  routes: [
    GoRoute(
      path: '/',
      pageBuilder: (context, state) => NoTransitionPage(
        key: state.pageKey,
        child: const LibraryScreen(),
      ),
    ),
    GoRoute(
      path: '/player',
      pageBuilder: (context, state) => NoTransitionPage(
        key: state.pageKey,
        child: const NowPlayingScreen(),
      ),
    ),
    GoRoute(
      path: '/appearance',
      pageBuilder: (context, state) => NoTransitionPage(
        key: state.pageKey,
        child: const AppearanceEditorScreen(),
      ),
    ),
    GoRoute(
      path: '/equalizer',
      pageBuilder: (context, state) => NoTransitionPage(
        key: state.pageKey,
        child: const EqualizerScreen(),
      ),
    ),
    GoRoute(
      path: '/stats',
      pageBuilder: (context, state) => NoTransitionPage(
        key: state.pageKey,
        child: const StatsScreen(),
      ),
    ),
    GoRoute(
      path: '/downloads',
      pageBuilder: (context, state) => NoTransitionPage(
        key: state.pageKey,
        child: const DownloadsScreen(),
      ),
    ),
  ],
);
