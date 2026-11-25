import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:founder_os/domain/team/team_errors.dart';
import 'package:founder_os/domain/team/team_project.dart';
import 'package:founder_os/l10n/app_localizations.dart';
import 'package:founder_os/presentation/common/app_bottom_nav.dart';
import 'package:founder_os/presentation/common/app_buttons.dart';
import 'package:founder_os/presentation/common/clock_provider.dart';
import 'package:founder_os/presentation/common/load_failure.dart';
import 'package:founder_os/presentation/team/new_project_sheet.dart';
import 'package:founder_os/presentation/team/team_providers.dart';
import 'package:founder_os/presentation/team/widgets/project_card.dart';
import 'package:founder_os/presentation/theme/app_colors.dart';
import 'package:founder_os/presentation/theme/app_metrics.dart';
import 'package:founder_os/presentation/theme/app_text_styles.dart';
import 'package:go_router/go_router.dart';

/// P1 · Projeler: köprüdeki projeler, aşağı çekince yenilenir.
class ProjectsScreen extends ConsumerWidget {
  const ProjectsScreen({super.key});

  Future<void> _reload(WidgetRef ref) {
    ref.invalidate(projectsProvider);
    return ref
        .read(projectsProvider.future)
        .then<void>((_) {}, onError: (Object _) {});
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = AppColors.of(context);
    final l = AppLocalizations.of(context);
    final projects = ref.watch(projectsProvider);
    final now = ref.watch(clockProvider).now();
    final Widget body;
    if (projects.hasValue) {
      final list = projects.requireValue;
      body = list.isEmpty
          ? _Message(
              text: l.projectsEmpty,
              action: l.projectsNew,
              onAction: () => showNewProjectSheet(context),
            )
          : _ProjectList(projects: list, now: now);
    } else if (projects.hasError) {
      body = _failure(context, ref, projects.error!);
    } else {
      body = const Padding(
        padding: EdgeInsets.only(top: AppSpacing.emptyTop),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    return RefreshIndicator(
      onRefresh: () => _reload(ref),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(
          AppSpacing.screen,
          MediaQuery.paddingOf(context).top + AppSpacing.xs,
          AppSpacing.screen,
          AppBottomNav.contentInset(context),
        ),
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  l.projectsTitle,
                  style: AppTextStyles.titleXl.copyWith(color: c.textPrimary),
                ),
              ),
              IconButton(
                tooltip: l.projectsNew,
                style: IconButton.styleFrom(
                  minimumSize: const Size(
                    AppSpacing.minTouch,
                    AppSpacing.minTouch,
                  ),
                  backgroundColor: c.bgCard,
                ),
                onPressed: () => showNewProjectSheet(context),
                icon: Icon(LucideIcons.plus, color: c.textPrimary),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.section),
          body,
        ],
      ),
    );
  }

  Widget _failure(BuildContext context, WidgetRef ref, Object error) {
    final l = AppLocalizations.of(context);
    final c = AppColors.of(context);
    final failure = error is TeamException ? error.failure : null;
    switch (failure) {
      case NotConfigured():
        return _Message(
          text: l.bridgeNotConfigured,
          action: l.goToSettings,
          onAction: () => context.go('/ayarlar'),
        );
      case Unauthorized():
        return _Message(
          text: l.bridgeUnauthorized,
          action: l.goToSettings,
          onAction: () => context.go('/ayarlar'),
        );
      case Unreachable():
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            LoadFailure(
              error: error,
              code: 'projects',
              onRefresh: () => _reload(ref),
            ),
            const SizedBox(height: AppSpacing.s),
            Text(
              l.bridgeUnreachableHint,
              style: AppTextStyles.body.copyWith(color: c.textSecondary),
            ),
            const SizedBox(height: AppSpacing.l),
            PrimaryButton(label: l.retry, onPressed: () => _reload(ref)),
          ],
        );
      default:
        return LoadFailure(
          error: error,
          code: 'projects',
          onRefresh: () => _reload(ref),
        );
    }
  }
}

class _ProjectList extends StatelessWidget {
  const _ProjectList({required this.projects, required this.now});

  final List<TeamProjectSummary> projects;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (final (i, p) in projects.indexed) ...[
          if (i > 0) const SizedBox(height: AppSpacing.m),
          ProjectCard(
            project: p,
            now: now,
            onTap: () => context.push('/proje/${p.id}'),
          ),
        ],
      ],
    );
  }
}

/// Ortada tek cümle ve altında birincil düğme (boş, ayarsız, 401).
class _Message extends StatelessWidget {
  const _Message({
    required this.text,
    required this.action,
    required this.onAction,
  });

  final String text;
  final String action;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.emptyTop),
      child: Column(
        children: [
          Text(
            text,
            textAlign: TextAlign.center,
            style: AppTextStyles.body.copyWith(color: c.textSecondary),
          ),
          const SizedBox(height: AppSpacing.l),
          PrimaryButton(label: action, onPressed: onAction),
        ],
      ),
    );
  }
}
