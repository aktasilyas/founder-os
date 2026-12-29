import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:founder_os/presentation/brief/brief_screen.dart';
import 'package:founder_os/presentation/experiments/experiment_decision_screen.dart';
import 'package:founder_os/presentation/experiments/experiment_screen.dart';
import 'package:founder_os/presentation/ideas/decided_ideas_screen.dart';
import 'package:founder_os/presentation/ideas/decision_screen.dart';
import 'package:founder_os/presentation/ideas/idea_detail_screen.dart';
import 'package:founder_os/presentation/ideas/ideas_screen.dart';
import 'package:founder_os/presentation/settings/settings_screen.dart';
import 'package:founder_os/presentation/shell/home_shell.dart';
import 'package:founder_os/presentation/team/all_steps_screen.dart';
import 'package:founder_os/presentation/team/archived_projects_screen.dart';
import 'package:founder_os/presentation/team/document_screen.dart';
import 'package:founder_os/presentation/team/project_detail_screen.dart';
import 'package:founder_os/presentation/team/projects_screen.dart';
import 'package:founder_os/presentation/team/roadmap_screen.dart';
import 'package:founder_os/presentation/team/usage_screen.dart';
import 'package:founder_os/presentation/today/today_screen.dart';
import 'package:go_router/go_router.dart';

/// Alt gezinmesi olan ekranlar kabuğun içinde, olmayanlar (A3 detay, A8 dosya,
/// A9 karar, A10 karara bağlanan) kök navigator'da, kabuğun üstünde.
final routerProvider = Provider<GoRouter>((ref) {
  final rootKey = GlobalKey<NavigatorState>(debugLabel: 'root');
  final router = GoRouter(
    navigatorKey: rootKey,
    initialLocation: '/fikirler',
    routes: [
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => HomeShell(navigationShell: shell),
        branches: [
          _branch('/bugun', (_) => const TodayScreen()),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/fikirler',
                builder: (context, state) => const IdeasScreen(),
                routes: [
                  GoRoute(
                    path: 'karara-baglanan',
                    parentNavigatorKey: rootKey,
                    builder: (context, state) => const DecidedIdeasScreen(),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/projeler',
                builder: (context, state) => const ProjectsScreen(),
                routes: [
                  GoRoute(
                    path: 'arsiv',
                    parentNavigatorKey: rootKey,
                    builder: (context, state) => const ArchivedProjectsScreen(),
                  ),
                ],
              ),
            ],
          ),
          _branch('/ayarlar', (_) => const SettingsScreen()),
        ],
      ),
      GoRoute(
        path: '/proje/:id',
        parentNavigatorKey: rootKey,
        builder: (context, state) =>
            ProjectDetailScreen(projectId: state.pathParameters['id']!),
        routes: [
          GoRoute(
            path: 'belge',
            parentNavigatorKey: rootKey,
            builder: (context, state) => DocumentScreen(
              document: state.extra is ProjectDocument
                  ? state.extra! as ProjectDocument
                  : null,
            ),
          ),
          GoRoute(
            path: 'adimlar',
            parentNavigatorKey: rootKey,
            builder: (context, state) =>
                AllStepsScreen(projectId: state.pathParameters['id']!),
          ),
          GoRoute(
            path: 'yol-haritasi',
            parentNavigatorKey: rootKey,
            builder: (context, state) =>
                RoadmapScreen(projectId: state.pathParameters['id']!),
          ),
          GoRoute(
            path: 'harcama',
            parentNavigatorKey: rootKey,
            builder: (context, state) =>
                UsageScreen(projectId: state.pathParameters['id']!),
          ),
        ],
      ),
      GoRoute(
        path: '/fikir/:id',
        parentNavigatorKey: rootKey,
        builder: (context, state) =>
            IdeaDetailScreen(ideaId: state.pathParameters['id']!),
        routes: [
          GoRoute(
            path: 'karar',
            parentNavigatorKey: rootKey,
            builder: (context, state) =>
                DecisionScreen(ideaId: state.pathParameters['id']!),
          ),
          GoRoute(
            path: 'dosya',
            parentNavigatorKey: rootKey,
            builder: (context, state) =>
                BriefScreen(ideaId: state.pathParameters['id']!),
          ),
          GoRoute(
            path: 'deney/:hipotezId/:deneyId',
            parentNavigatorKey: rootKey,
            builder: (context, state) => ExperimentScreen(
              ideaId: state.pathParameters['id']!,
              hypothesisId: state.pathParameters['hipotezId']!,
              experimentId: state.pathParameters['deneyId']!,
            ),
            routes: [
              GoRoute(
                path: 'karar',
                parentNavigatorKey: rootKey,
                builder: (context, state) => ExperimentDecisionScreen(
                  ideaId: state.pathParameters['id']!,
                  hypothesisId: state.pathParameters['hipotezId']!,
                  experimentId: state.pathParameters['deneyId']!,
                ),
              ),
            ],
          ),
        ],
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
