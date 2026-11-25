import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:founder_os/domain/team/team_errors.dart';
import 'package:founder_os/domain/team/team_project.dart';
import 'package:founder_os/l10n/app_localizations.dart';
import 'package:founder_os/presentation/common/app_bottom_nav.dart';
import 'package:founder_os/presentation/common/app_buttons.dart';
import 'package:founder_os/presentation/common/clock_provider.dart';
import 'package:founder_os/presentation/common/load_failure.dart';
import 'package:founder_os/presentation/common/status_tag.dart';
import 'package:founder_os/presentation/team/new_project_sheet.dart';
import 'package:founder_os/presentation/team/team_providers.dart';
import 'package:founder_os/presentation/team/widgets/project_card.dart';
import 'package:founder_os/presentation/theme/app_colors.dart';
import 'package:founder_os/presentation/theme/app_metrics.dart';
import 'package:founder_os/presentation/theme/app_text_styles.dart';
import 'package:go_router/go_router.dart';

/// D2 · Projeler: köprüdeki projeler dört grupta, aşağı çekince yenilenir.
class ProjectsScreen extends ConsumerWidget {
  const ProjectsScreen({super.key});

  Future<void> _reload(WidgetRef ref) {
    ref.invalidate(projectsProvider);
    ref.invalidate(activeProjectLimitProvider);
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
    final limit =
        ref.watch(activeProjectLimitProvider).value ??
        defaultActiveProjectLimit;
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
          MediaQuery.paddingOf(context).top + AppSpacing.s,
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
              if (projects.hasValue)
                StatusTag(
                  label: l.projectsActive(
                    activeProjectCount(projects.requireValue),
                    limit,
                  ),
                  tone: StatusTone.research,
                  small: true,
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.group),
          body,
        ],
      ),
    );
  }

  Widget _failure(BuildContext context, WidgetRef ref, Object error) {
    final l = AppLocalizations.of(context);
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
        return _Message(
          text: l.bridgeUnreachableHint,
          action: l.retry,
          onAction: () => _reload(ref),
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

/// Dört grup bu sırayla; boş grup çizilmez. Sonda ikincil "Yeni proje".
class _ProjectList extends StatelessWidget {
  const _ProjectList({required this.projects, required this.now});

  final List<TeamProjectSummary> projects;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final groups = [
      (
        'awaiting',
        l.projectsGroupAwaiting,
        StatusTone.hold,
        [TeamPhase.awaitingDecision],
      ),
      ('failed', l.projectsGroupFailed, StatusTone.noGo, [TeamPhase.failed]),
      (
        'working',
        l.projectsGroupWorking,
        StatusTone.research,
        [TeamPhase.working, TeamPhase.unknown],
      ),
      (
        'done',
        l.projectsGroupDone,
        StatusTone.go,
        [TeamPhase.merged, TeamPhase.stopped],
      ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (key, title, tone, phases) in groups)
          if (projects.any((p) => phases.contains(p.phase))) ...[
            _Group(
              key: ValueKey('group-$key'),
              title: title,
              tone: tone,
              projects: [
                for (final p in projects)
                  if (phases.contains(p.phase)) p,
              ],
              now: now,
            ),
            const SizedBox(height: AppSpacing.group),
          ],
        SecondaryButton(
          label: l.projectsNew,
          onPressed: () => showNewProjectSheet(context),
        ),
      ],
    );
  }
}

class _Group extends StatelessWidget {
  const _Group({
    required this.title,
    required this.tone,
    required this.projects,
    required this.now,
    super.key,
  });

  final String title;
  final StatusTone tone;
  final List<TeamProjectSummary> projects;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Flexible(
              child: Text(
                title,
                style: AppTextStyles.cardTitle.copyWith(color: c.textPrimary),
              ),
            ),
            const SizedBox(width: AppSpacing.s),
            StatusTag(label: '${projects.length}', tone: tone, small: true),
          ],
        ),
        const SizedBox(height: AppSpacing.titleGap),
        for (final (i, p) in projects.indexed) ...[
          if (i > 0) const SizedBox(height: AppSpacing.inner),
          ProjectCard(
            key: ValueKey('project-card-${p.id}'),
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
