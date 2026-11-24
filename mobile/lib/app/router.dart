import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:founder_os/presentation/ideas/idea_detail_screen.dart';
import 'package:founder_os/presentation/ideas/ideas_screen.dart';
import 'package:founder_os/presentation/shell/home_shell.dart';
import 'package:founder_os/presentation/shell/not_ready_screen.dart';
import 'package:go_router/go_router.dart';

/// Alt gezinmesi olan ekranlar kabuğun içinde, olmayanlar (A3 detay) dışında.
final routerProvider = Provider<GoRouter>((ref) {
  final rootKey = GlobalKey<NavigatorState>(debugLabel: 'root');
  final router = GoRouter(
    navigatorKey: rootKey,
    initialLocation: '/fikirler',
    routes: [
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => HomeShell(navigationShell: shell),
        branches: [
          _branch('/bugun', (_) => const NotReadyScreen()),
          _branch('/fikirler', (_) => const IdeasScreen()),
          _branch('/projeler', (_) => const NotReadyScreen()),
          _branch('/ayarlar', (_) => const NotReadyScreen()),
        ],
      ),
      GoRoute(
        path: '/fikir/:id',
        parentNavigatorKey: rootKey,
        builder: (context, state) =>
            IdeaDetailScreen(ideaId: state.pathParameters['id']!),
      ),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});

StatefulShellBranch _branch(String path, WidgetBuilder screen) =>
    StatefulShellBranch(
      routes: [
        GoRoute(path: path, builder: (context, state) => screen(context)),
      ],
    );
