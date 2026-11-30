import 'dart:async';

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

/// Projeler ekranı görünürken listenin yeniden okunma aralığı (D2).
const projectsRefreshInterval = Duration(seconds: 15);

/// D2 · Projeler: köprüdeki projeler dört grupta, aşağı çekince yenilenir.
/// Yalnız görünürken (sekme seçili, üstünde sayfa yok, uygulama önde) liste
/// 15 saniyede bir, ekrana dönüşte ise hemen yeniden okunur.
class ProjectsScreen extends ConsumerStatefulWidget {
  const ProjectsScreen({super.key});

  @override
  ConsumerState<ProjectsScreen> createState() => _ProjectsScreenState();
}

class _ProjectsScreenState extends ConsumerState<ProjectsScreen> {
  late final AppLifecycleListener _lifecycle;
  bool _foreground = true;
  bool _ticker = true;
  bool _visible = false;
  bool _shown = false;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _foreground = _isForeground(WidgetsBinding.instance.lifecycleState);
    _lifecycle = AppLifecycleListener(
      onStateChange: (s) {
        _foreground = _isForeground(s);
        _sync();
      },
    );
  }

  static bool _isForeground(AppLifecycleState? s) =>
      s == null ||
      s == AppLifecycleState.resumed ||
      s == AppLifecycleState.inactive;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Sekme seçili değilken ya da üstünde opak bir sayfa varken saat kapalı.
    _ticker = TickerMode.valuesOf(context).enabled;
    _sync();
  }

  /// Görünürken zamanlayıcı çalışır; gizlenince durur. İlk görünüşte listeyi
  /// `build` okur, sonraki her görünüş (ekrana dönüş) hemen yeniden okur.
  void _sync() {
    final visible = _ticker && _foreground;
    if (visible == _visible) return;
    _visible = visible;
    _timer?.cancel();
    _timer = null;
    if (!visible) return;
    _timer = Timer.periodic(projectsRefreshInterval, (_) => _poll());
    if (_shown) {
      // Çizim sırasında sağlayıcı değişmesin.
      Future.microtask(() {
        if (mounted && _visible) _refreshList();
      });
    }
    _shown = true;
  }

  /// Zamanlayıcı tiki. 401 ve ayarsız köprü kendiliğinden düzelmez: yoklama
  /// istek atmaz; sekmeye dönüş, aşağı çekme ya da düğme yeniden dener.
  void _poll() {
    final error = ref.read(projectsProvider).error;
    final failure = error is TeamException ? error.failure : null;
    if (failure is Unauthorized || failure is NotConfigured) return;
    _refreshList();
  }

  /// Kendiliğinden yenileme: yalnız liste. Uçuşta bir okuma varsa yenisi
  /// başlamaz.
  void _refreshList() {
    if (ref.read(projectsProvider).isLoading) return;
    ref.invalidate(projectsProvider);
    unawaited(_listRead());
  }

  Future<void> _listRead() => ref
      .read(projectsProvider.future)
      .then<void>((_) {}, onError: (Object _) {});

  Future<void> _reload() {
    ref.invalidate(projectsProvider);
    ref.invalidate(activeProjectLimitProvider);
    return _listRead();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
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
      body = _failure(context, projects.error!);
    } else {
      body = const Padding(
        padding: EdgeInsets.only(top: AppSpacing.emptyTop),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    return RefreshIndicator(
      onRefresh: _reload,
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
          // Arşiv (ARSIV-1): "Yeni proje"nin altında; liste boşken de görünür,
          // çünkü bütün projeler kaldırılmış olabilir.
          if (projects.hasValue) ...[
            const SizedBox(height: AppSpacing.s),
            Center(
              child: TextButton(
                key: const ValueKey('projects-archive-link'),
                onPressed: () => context.push('/projeler/arsiv'),
                style: TextButton.styleFrom(
                  minimumSize: const Size(
                    AppSpacing.minTouch,
                    AppSpacing.minTouch,
                  ),
                  foregroundColor: c.accentStrong,
                  textStyle: AppTextStyles.label,
                ),
                child: Text(l.archiveLink),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _failure(BuildContext context, Object error) {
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
          onAction: _reload,
        );
      default:
        return LoadFailure(error: error, code: 'projects', onRefresh: _reload);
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
