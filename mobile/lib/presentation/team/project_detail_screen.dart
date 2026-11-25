import 'package:collection/collection.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:founder_os/domain/team/team_board.dart';
import 'package:founder_os/domain/team/team_errors.dart';
import 'package:founder_os/domain/team/team_event.dart';
import 'package:founder_os/domain/team/team_project.dart';
import 'package:founder_os/l10n/app_localizations.dart';
import 'package:founder_os/presentation/common/app_buttons.dart';
import 'package:founder_os/presentation/common/load_failure.dart';
import 'package:founder_os/presentation/common/rule_sheet.dart';
import 'package:founder_os/presentation/common/screen_header.dart';
import 'package:founder_os/presentation/common/status_tag.dart';
import 'package:founder_os/presentation/team/document_screen.dart';
import 'package:founder_os/presentation/team/project_detail_notifier.dart';
import 'package:founder_os/presentation/team/team_providers.dart';
import 'package:founder_os/presentation/team/team_text.dart';
import 'package:founder_os/presentation/team/widgets/confirm_sheet.dart';
import 'package:founder_os/presentation/team/widgets/event_feed.dart';
import 'package:founder_os/presentation/team/widgets/failure_card.dart';
import 'package:founder_os/presentation/team/widgets/gate_card.dart';
import 'package:founder_os/presentation/team/widgets/team_board_card.dart';
import 'package:founder_os/presentation/theme/app_colors.dart';
import 'package:founder_os/presentation/theme/app_metrics.dart';
import 'package:founder_os/presentation/theme/app_motion.dart';
import 'package:founder_os/presentation/theme/app_text_styles.dart';
import 'package:go_router/go_router.dart';

enum _MenuItem { cancelJob, archive }

/// P3 · Proje detayı: evre, takım kartı, karar ya da takıldı kartı ve canlı
/// akış. Akış tembel listedir; kullanıcı en alttayken yeni olayla alta kayar,
/// yukarıdayken "Yeni olaylar ↓" çipi çıkar.
class ProjectDetailScreen extends ConsumerStatefulWidget {
  const ProjectDetailScreen({required this.projectId, super.key});

  final String projectId;

  @override
  ConsumerState<ProjectDetailScreen> createState() =>
      _ProjectDetailScreenState();
}

class _ProjectDetailScreenState extends ConsumerState<ProjectDetailScreen> {
  final _scroll = ScrollController();

  /// Kullanıcı en az bir kez kaydırdı mı. Açılışta gelen geçmiş olaylar
  /// sayfayı kaydırmaz ve çip çıkarmaz (karar kartı görünür kalsın).
  bool _userScrolled = false;
  bool _newEvents = false;

  /// Açık alt sayfa (ret gerekçesi, menü onayı): çift dokunuş ikinciyi açmaz.
  bool _sheetOpen = false;

  Future<T?> _guardSheet<T>(Future<T> Function() open) async {
    if (_sheetOpen) return null;
    _sheetOpen = true;
    try {
      return await open();
    } finally {
      _sheetOpen = false;
    }
  }

  ProjectDetailNotifier get _notifier =>
      ref.read(projectDetailProvider(widget.projectId).notifier);

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  bool get _atBottom {
    if (!_scroll.hasClients) return true;
    final p = _scroll.position;
    return p.pixels >= p.maxScrollExtent - AppSpacing.l;
  }

  void _onEventCount(int? previous, int next) {
    if (previous == null || next <= previous || !_userScrolled) return;
    if (_atBottom) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _scroll.hasClients) {
          _scroll.jumpTo(_scroll.position.maxScrollExtent);
        }
      });
    } else if (!_newEvents) {
      setState(() => _newEvents = true);
    }
  }

  bool _onScroll(ScrollNotification n) {
    if (n is UserScrollNotification) _userScrolled = true;
    if (_newEvents && _atBottom) setState(() => _newEvents = false);
    return false;
  }

  Future<void> _toBottom() async {
    setState(() => _newEvents = false);
    if (!_scroll.hasClients) return;
    final target = _scroll.position.maxScrollExtent;
    final duration = AppMotion.of(context);
    if (duration == Duration.zero) {
      _scroll.jumpTo(target);
    } else {
      await _scroll.animateTo(
        target,
        duration: duration,
        curve: AppMotion.curve,
      );
    }
  }

  void _openDocument(String title, String body) {
    context.push(
      '/proje/${widget.projectId}/belge',
      extra: ProjectDocument(title: title, body: body),
    );
  }

  void _showFailure(TeamFailure failure) {
    final l = AppLocalizations.of(context);
    final text = switch (failure) {
      Unreachable() => l.bridgeUnreachableHint,
      Rejected(:final message) => message,
      Unexpected(:final code) => l.unexpectedError(code),
      Unauthorized() || NotConfigured() => null,
    };
    if (failure is Unexpected && kDebugMode) {
      debugPrint('project action: ${failure.code}');
    }
    if (text == null) return;
    _snack(text);
  }

  void _snack(String text) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  void _handle(ActionOutcome outcome, {String? done}) {
    if (!mounted) return;
    switch (outcome) {
      case ActionDone():
        if (done != null) _snack(done);
      case ActionFailed(:final failure):
        _showFailure(failure);
      case ActionIgnored():
        break;
    }
  }

  Future<void> _approve() async {
    final done = AppLocalizations.of(context).gateApproved;
    _handle(await _notifier.approve(), done: done);
  }

  Future<void> _reject() async {
    final l = AppLocalizations.of(context);
    final note = await _guardSheet(
      () => showReasonSheet(
        context,
        title: l.gateRejectTitle,
        body: l.gateRejectBody,
        reasonLabel: l.gateRejectReason,
        confirmLabel: l.gateReject,
      ),
    );
    if (note == null || !mounted) return;
    _handle(await _notifier.reject(note));
  }

  Future<void> _retry() async => _handle(await _notifier.retry());

  Future<void> _onMenu(_MenuItem item) async {
    final l = AppLocalizations.of(context);
    switch (item) {
      case _MenuItem.cancelJob:
        final ok = await _guardSheet(
          () => showConfirmSheet(
            context,
            title: l.projectCancelJob,
            body: l.projectCancelJobBody,
            confirmLabel: l.projectCancelJob,
          ),
        );
        if (ok != true || !mounted) return;
        // Notifier gönderim anındaki durumdan koşan işi yeniden seçer; iş
        // sayfa açıkken bittiyse istek gitmez.
        _handle(await _notifier.cancel());
      case _MenuItem.archive:
        final ok = await _guardSheet(
          () => showConfirmSheet(
            context,
            title: l.projectArchive,
            body: l.projectArchiveBody,
            confirmLabel: l.projectArchive,
          ),
        );
        if (ok != true || !mounted) return;
        final outcome = await _notifier.archive();
        if (!mounted) return;
        if (outcome is ActionDone) {
          ref.invalidate(projectsProvider);
          context.go('/projeler');
        } else {
          _handle(outcome);
        }
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = projectDetailProvider(widget.projectId);
    ref.listen(provider.select((s) => s.events.length), _onEventCount);
    final s = ref.watch(provider);
    final c = AppColors.of(context);
    final l = AppLocalizations.of(context);
    final project = s.project;
    final terminal = s.failure is Unauthorized || s.failure is NotConfigured;
    final top = MediaQuery.paddingOf(context).top + AppSpacing.xs;
    final bottom = MediaQuery.paddingOf(context).bottom + AppSpacing.l;

    return Scaffold(
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(
              AppSpacing.screen,
              top,
              AppSpacing.screen,
              AppSpacing.s,
            ),
            child: ScreenHeader(
              title: terminal ? '' : project?.name ?? '',
              trailing: project == null || terminal
                  ? null
                  : _menu(context, project, s.busyAction != null),
            ),
          ),
          if (s.connection == FeedConnection.reconnecting && !terminal)
            _ReconnectingBanner(text: l.feedReconnecting),
          Expanded(
            child: Stack(
              children: [
                NotificationListener<ScrollNotification>(
                  onNotification: _onScroll,
                  child: CustomScrollView(
                    controller: _scroll,
                    slivers: [
                      SliverPadding(
                        padding: EdgeInsets.fromLTRB(
                          AppSpacing.screen,
                          AppSpacing.s,
                          AppSpacing.screen,
                          bottom,
                        ),
                        sliver: terminal || project == null
                            ? SliverToBoxAdapter(child: _status(context, s))
                            : _content(context, s, project),
                      ),
                    ],
                  ),
                ),
                if (_newEvents)
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: bottom,
                    child: Center(
                      child: PrimaryButton(
                        key: const ValueKey('feed-new-events'),
                        label: l.feedNewEvents,
                        onPressed: _toBottom,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
      backgroundColor: c.bgPage,
    );
  }

  Widget _menu(BuildContext context, TeamProject project, bool busy) {
    final c = AppColors.of(context);
    final l = AppLocalizations.of(context);
    final running = activeJob(project) != null;
    return PopupMenuButton<_MenuItem>(
      tooltip: l.projectMenu,
      enabled: !busy,
      style: IconButton.styleFrom(
        minimumSize: const Size(AppSpacing.minTouch, AppSpacing.minTouch),
        backgroundColor: c.bgCard,
      ),
      icon: Icon(LucideIcons.ellipsis, color: c.textPrimary),
      color: c.bgCard,
      onSelected: _onMenu,
      itemBuilder: (_) => [
        if (running)
          PopupMenuItem(
            value: _MenuItem.cancelJob,
            child: Text(
              l.projectCancelJob,
              style: AppTextStyles.body.copyWith(color: c.textPrimary),
            ),
          )
        else
          PopupMenuItem(
            value: _MenuItem.archive,
            child: Text(
              l.projectArchive,
              style: AppTextStyles.body.copyWith(color: c.textPrimary),
            ),
          ),
      ],
    );
  }

  /// Proje yokken ya da belirteç geçersizken gövde.
  Widget _status(BuildContext context, ProjectDetailState s) {
    final l = AppLocalizations.of(context);
    switch (s.failure) {
      case null:
        return const Padding(
          padding: EdgeInsets.only(top: AppSpacing.emptyTop),
          child: Center(child: CircularProgressIndicator()),
        );
      case Unauthorized():
        return _Message(
          text: l.bridgeUnauthorized,
          action: l.goToSettings,
          onAction: () => context.go('/ayarlar'),
        );
      case NotConfigured():
        return _Message(
          text: l.bridgeNotConfigured,
          action: l.goToSettings,
          onAction: () => context.go('/ayarlar'),
        );
      case Unreachable():
        return _Message(
          text: l.bridgeUnreachableHint,
          action: l.retry,
          onAction: _notifier.reload,
        );
      case Rejected(:final message):
        return _Message(
          text: message,
          action: l.retry,
          onAction: _notifier.reload,
        );
      case final Unexpected failure:
        return Padding(
          padding: const EdgeInsets.only(top: AppSpacing.emptyTop),
          child: LoadFailure(
            error: failure.code,
            code: failure.code,
            onRefresh: _notifier.reload,
          ),
        );
    }
  }

  Widget _content(
    BuildContext context,
    ProjectDetailState s,
    TeamProject project,
  ) {
    final c = AppColors.of(context);
    final l = AppLocalizations.of(context);
    final (label, tone) = phaseTag(l, project.phase, project.stage);
    final busy = s.busyAction != null;
    final gate = project.phase == TeamPhase.awaitingDecision
        ? gateJob(project)
        : null;
    final failedJob = project.phase == TeamPhase.failed
        ? project.jobs.lastOrNull
        : null;
    final items = feedItems(s.events);
    final head = <Widget>[
      Align(
        alignment: Alignment.centerLeft,
        child: StatusTag(label: label, tone: tone),
      ),
      const SizedBox(height: AppSpacing.m),
      TeamBoardCard(members: teamBoard(project, s.events)),
      if (gate != null) ...[
        const SizedBox(height: AppSpacing.m),
        GateCard(
          project: project,
          job: gate,
          busy: busy,
          onOpenDocument: () =>
              _openDocument(stageName(l, gate.stage), gate.result ?? ''),
          onReject: _reject,
          onApprove: _approve,
        ),
      ],
      if (project.phase == TeamPhase.failed) ...[
        const SizedBox(height: AppSpacing.m),
        FailureCard(
          text: failureText(l, failedJob),
          busy: busy,
          onSeeAll: () =>
              _openDocument(l.documentError, failureText(l, failedJob)),
          onRetry: _retry,
        ),
      ],
      const SizedBox(height: AppSpacing.section),
      Text(
        l.feedTitle,
        style: AppTextStyles.titleM.copyWith(color: c.textPrimary),
      ),
      if (items.isEmpty)
        Padding(
          padding: const EdgeInsets.only(top: AppSpacing.s),
          child: Text(
            l.feedEmpty,
            style: AppTextStyles.body.copyWith(color: c.textSecondary),
          ),
        ),
    ];
    return SliverList.builder(
      itemCount: head.length + items.length,
      itemBuilder: (context, i) {
        if (i < head.length) return head[i];
        return switch (items[i - head.length]) {
          FeedHeader(:final stage) => FeedStageHeader(stage: stage),
          FeedEntry(:final event) => FeedRow(
            key: ValueKey('feed-${event.globalId}'),
            event: event,
            onTap: opensDocument(event)
                ? () => _openEvent(project, event)
                : null,
          ),
        };
      },
    );
  }

  void _openEvent(TeamProject project, TeamEvent event) {
    final l = AppLocalizations.of(context);
    if (event.type == TeamEventType.message) {
      _openDocument(l.documentMessage, event.text);
      return;
    }
    // Sonuç olayı: işin belgesi varsa o, yoksa olay metni.
    final job = project.jobs.firstWhereOrNull((j) => j.id == event.jobId);
    final result = job?.result?.trim();
    _openDocument(
      stageName(l, job?.stage ?? event.stage),
      result == null || result.isEmpty ? event.text : result,
    );
  }
}

class _ReconnectingBanner extends StatelessWidget {
  const _ReconnectingBanner({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Semantics(
      liveRegion: true,
      child: ColoredBox(
        color: c.statusHoldBg,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.screen,
            vertical: AppSpacing.s,
          ),
          child: Row(
            children: [
              Icon(
                LucideIcons.wifi_off,
                size: AppIconSize.s,
                color: c.statusHoldFg,
              ),
              const SizedBox(width: AppSpacing.s),
              Expanded(
                child: Text(
                  text,
                  style: AppTextStyles.label.copyWith(color: c.statusHoldFg),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Ortada tek cümle ve altında birincil düğme (401, ayarsız, ulaşılamadı).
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
