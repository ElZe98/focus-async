import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/timer/presentation/timer_page.dart';
import '../../features/heatmap/presentation/heatmap_page.dart';
import '../../features/settings/presentation/settings_page.dart';
import '../../features/stats/presentation/stats_page.dart';
import '../../features/timer/presentation/tasks_page.dart';
import '../../features/widgets/main_layout.dart';

final appRouterProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: '/',
    routes: [
      ShellRoute(
        pageBuilder: (context, state, child) {
          return NoTransitionPage(child: MainLayout(child: child));
        },
        routes: [
          GoRoute(
            path: '/',
            pageBuilder: (context, state) => const NoTransitionPage(child: TimerPage()),
          ),
          GoRoute(
            path: '/heatmap',
            pageBuilder: (context, state) => const NoTransitionPage(child: HeatmapPage()),
          ),
          GoRoute(
            path: '/stats',
            pageBuilder: (context, state) => const NoTransitionPage(child: StatsPage()),
          ),
          GoRoute(
            path: '/settings',
            pageBuilder: (context, state) => const NoTransitionPage(child: SettingsPage()),
          ),
          GoRoute(
            path: '/tasks',
            pageBuilder: (context, state) => const NoTransitionPage(child: TasksPage()),
          ),
        ],
      ),
    ],
  );
});
