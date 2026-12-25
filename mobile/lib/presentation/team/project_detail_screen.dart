import 'package:collection/collection.dart';
import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:founder_os/domain/team/feature_progress.dart';
import 'package:founder_os/domain/team/stage_progress.dart';
import 'package:founder_os/domain/team/team_board.dart';
import 'package:founder_os/domain/team/team_errors.dart';
import 'package:founder_os/domain/team/team_job.dart';
import 'package:founder_os/domain/team/team_project.dart';
import 'package:founder_os/l10n/app_localizations.dart';
import 'package:founder_os/presentation/common/action_bar.dart';
import 'package:founder_os/presentation/common/app_buttons.dart';
import 'package:founder_os/presentation/common/clock_provider.dart';
import 'package:founder_os/presentation/common/load_failure.dart';
import 'package:founder_os/presentation/common/rule_sheet.dart';
import 'package:founder_os/presentation/common/screen_header.dart';
import 'package:founder_os/presentation/team/document_screen.dart';
import 'package:founder_os/presentation/team/failure_text.dart';
import 'package:founder_os/presentation/team/project_detail_notifier.dart';
import 'package:founder_os/presentation/team/roadmap_screen.dart';
import 'package:founder_os/presentation/team/team_providers.dart';
import 'package:founder_os/presentation/team/team_text.dart';
import 'package:founder_os/presentation/team/widgets/confirm_sheet.dart';
import 'package:founder_os/presentation/team/widgets/decision_card.dart';
import 'package:founder_os/presentation/team/widgets/documents_card.dart';
import 'package:founder_os/presentation/team/widgets/failure_card.dart';
import 'package:founder_os/presentation/team/widgets/highlight_feed.dart';
import 'package:founder_os/presentation/team/widgets/note_sheet.dart';
import 'package:founder_os/presentation/team/widgets/now_card.dart';
import 'package:founder_os/presentation/team/widgets/phase_tag.dart';
import 'package:founder_os/presentation/team/widgets/result_card.dart';
import 'package:founder_os/presentation/team/widgets/roadmap_card.dart';
import 'package:founder_os/presentation/team/widgets/stage_segments.dart';
import 'package:founder_os/presentation/team/widgets/team_strip.dart';
import 'package:founder_os/presentation/theme/app_colors.dart';
import 'package:founder_os/presentation/theme/app_metrics.dart';
import 'package:founder_os/presentation/theme/app_text_styles.dart';
import 'package:go_router/go_router.dart';

enum _MenuItem { usage, cancelJob, archive }

/// D3-D6, D12 · Proje detayı: etiket, ad, fikir, ilerleme çubuğu; evreye göre
/// "Şu an", yapımda yol haritası (D12) ve takım (D3), karar kartı ve
/// belgeler (D4, D5, plan kapısı), takıldı kartı (D6); öne çıkan akış ve
/// altta eylem çubuğu. Bütün akış D10'dadır. Arşivli proje salt okunurdur:
/// bölümler aynı kalır, eylem çubuğu yoktur, menüde yalnız harcama durur.
class ProjectDetailScreen extends ConsumerStatefulWidget {
  const ProjectDetailScreen({required this.projectId, super.key});

  final String projectId;

  @override
  ConsumerState<ProjectDetailScreen> createState() =>
      _ProjectDetailScreenState();
}

class _ProjectDetailScreenState extends ConsumerState<ProjectDetailScreen> {
  /// Açık alt sayfa (ret gerekçesi, onay): çift dokunuş ikinciyi açmaz.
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

  void _openDocument(ProjectDocument doc) {
    context.push('/proje/${widget.projectId}/belge', extra: doc);
  }

  void _openSteps() => context.push('/proje/${widget.projectId}/adimlar');

  void _openRoadmap() =>
      context.push('/proje/${widget.projectId}/yol-haritasi');

  void _showFailure(TeamFailure failure) {
    final text = actionFailureText(
      AppLocalizations.of(context),
      failure,
      'project action',
    );
    if (text != null) _snack(text);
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

  /// "Düzelt": not sayfası kapıya göre; gönderimi sayfa yürütür, hata
  /// sayfada kalır. Başarıda proje yeniden okunur, kapı kartı kalkar.
  Future<void> _revise(DecisionKind kind) async {
    final l = AppLocalizations.of(context);
    final (title, body, hint, agent) = switch (kind) {
      DecisionKind.scope => (
        l.reviseTitleScope,
        l.reviseBodyScope,
        l.reviseHintScope,
        'sef',
      ),
      DecisionKind.plan => (
        l.reviseTitlePlan,
        l.reviseBodyPlan,
        l.reviseHintPlan,
        'mimar',
      ),
      DecisionKind.merge => (
        l.reviseTitleMerge,
        l.reviseBodyMerge,
        l.reviseHintMerge,
        'gelistirici',
      ),
    };
    await _guardSheet(
      () => showNoteSheet(
        context,
        title: title,
        body: body,
        fieldLabel: l.noteLabel,
        hint: hint,
        hintAgent: agent,
        submitLabel: l.reviseSubmit,
        onSubmit: (note) async => switch (await _notifier.revise(note)) {
          ActionFailed(:final failure) => actionFailureText(
            l,
            failure,
            'revise',
          ),
          ActionDone() => null,
          // İstek gitmedi (kapı kalktı ya da başka eylem sürüyor): not
          // korunur, sayfa açık kalır.
          ActionIgnored() => l.actionNotSent,
        },
      ),
    );
  }

  Future<void> _retry() async => _handle(await _notifier.retry());

  /// MA-2 "Geliştiriciye geri gönder": isteğe bağlı not sayfası; gönderimi
  /// sayfa yürütür, ret metni sayfada (ve takıldı kartında) kalır. Metin
  /// düşen aşamaya göredir ([develop]: geliştirme düştü, F1-UU2). Başarı
  /// iletisi köprünün döndüğü işin nedenine göre seçilir: eski köprü notu
  /// yok sayar ve işi yeniden sıraya koyar.
  Future<void> _retryFix({required bool develop}) async {
    final l = AppLocalizations.of(context);
    TeamJob? created;
    final sent = await _guardSheet(
      () => showNoteSheet(
        context,
        title: l.retryFixTitle,
        body: develop ? l.retryDevelopBody : l.retryFixBody,
        fieldLabel: l.noteLabel,
        hint: develop ? l.retryDevelopHint : l.retryFixHint,
        hintAgent: 'gelistirici',
        submitLabel: l.retryFixSubmit,
        allowEmpty: true,
        onSubmit: (note) async {
          final outcome = await _notifier.retry(
            note: note.isEmpty ? null : note,
          );
          if (outcome case ActionDone(value: final TeamJob job)) created = job;
          return switch (outcome) {
            ActionFailed(:final failure) => actionFailureText(
              l,
              failure,
              'retry',
            ),
            ActionDone() => null,
            ActionIgnored() => l.actionNotSent,
          };
        },
      ),
    );
    if (sent != true || !mounted) return;
    _snack(
      created?.reason == TeamJobReason.userFix ? l.retryFixSent : l.retryQueued,
    );
  }

  /// "Projeyi kaldır" (menü ve D6 eylem çubuğu): onaydan sonra proje
  /// listeden kalkar, bilgisayardaki klasör silinmez.
  Future<void> _archive() async {
    final l = AppLocalizations.of(context);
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

  Future<void> _onMenu(_MenuItem item) async {
    final l = AppLocalizations.of(context);
    switch (item) {
      case _MenuItem.usage:
        await context.push('/proje/${widget.projectId}/harcama');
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
        await _archive();
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(projectDetailProvider(widget.projectId));
    final c = AppColors.of(context);
    final l = AppLocalizations.of(context);
    final project = s.project;
    final terminal = isTerminal(s);
    final top = MediaQuery.paddingOf(context).top + AppSpacing.xs;
    final bottom = MediaQuery.paddingOf(context).bottom + AppSpacing.l;
    final archived = project?.archivedAt != null;
    final bar = terminal || project == null || archived
        ? null
        : _actionBar(s, project);

    return Scaffold(
      backgroundColor: c.bgPage,
      bottomNavigationBar: bar,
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
              title: l.projectDetailTitle,
              // Arşivlide menüde yalnız harcama kalır; o da yoksa düğme yok.
              trailing:
                  project == null ||
                      terminal ||
                      (archived && project.usage == null)
                  ? null
                  : _menu(context, project, s.busyAction != null),
            ),
          ),
          if (s.connection == FeedConnection.reconnecting && !terminal)
            ReconnectingBanner(text: l.feedReconnecting),
          Expanded(
            child: ListView(
              padding: EdgeInsets.fromLTRB(
                AppSpacing.screen,
                AppSpacing.s,
                AppSpacing.screen,
                bar == null ? bottom : AppSpacing.l,
              ),
              children: terminal || project == null
                  ? [ProjectStatusView(state: s, onReload: _notifier.reload)]
                  : _content(context, s, project),
            ),
          ),
        ],
      ),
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
        // D17: K4 köprüsü `usage` göndermez; o zaman satır yok.
        if (project.usage != null)
          PopupMenuItem(
            value: _MenuItem.usage,
            child: Text(
              l.projectUsage,
              style: AppTextStyles.body.copyWith(color: c.textPrimary),
            ),
          ),
        if (project.archivedAt == null && running)
          PopupMenuItem(
            value: _MenuItem.cancelJob,
            child: Text(
              l.projectCancelJob,
              style: AppTextStyles.body.copyWith(color: c.textPrimary),
            ),
          )
        else if (project.archivedAt == null)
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

  /// Kapıda "Düzelt" / "Onayla" ya da "Birleştir" ve altında ret metin
  /// düğmesi ("Reddet ve durdur", "Projeyi durdur"); maddesiz eski (K4)
  /// birleştirme kapısında "Düzelt" yoktur, eski "Reddet" / "Birleştir"
  /// çubuğu kalır. Takıldıda "Projeyi kaldır" / "Yeniden dene"; diğer
  /// evrelerde çubuk yok.
  Widget? _actionBar(ProjectDetailState s, TeamProject project) {
    final l = AppLocalizations.of(context);
    final busy = s.busyAction != null;
    final Widget secondary;
    final Widget primary;
    Widget? link;
    if (project.phase == TeamPhase.awaitingDecision) {
      final gate = gateJob(project);
      if (gate == null) return null;
      final kind = decisionKind(project, gate);
      final merge = kind == DecisionKind.merge;
      // Köprü maddesiz birleştirme kapısında düzeltmeyi reddeder (`409`).
      final revisable = !merge || gate.featureSeq != null;
      primary = PrimaryButton(
        key: const ValueKey('gate-approve'),
        label: merge ? l.mergeApprove : l.gateApprove,
        onPressed: busy ? null : _approve,
      );
      if (revisable) {
        secondary = SecondaryButton(
          key: const ValueKey('gate-revise'),
          label: l.gateRevise,
          onPressed: busy ? null : () => _revise(kind),
        );
        link = _StopLink(
          label: kind == DecisionKind.scope ? l.gateRejectStop : l.projectStop,
          onPressed: busy ? null : _reject,
        );
      } else {
        secondary = SecondaryButton(
          label: l.gateReject,
          onPressed: busy ? null : _reject,
        );
      }
    } else if (project.phase == TeamPhase.failed) {
      secondary = SecondaryButton(
        key: const ValueKey('failed-archive'),
        label: l.projectArchive,
        onPressed: busy ? null : _archive,
      );
      final last = project.jobs.lastOrNull;
      primary = last != null && takesRetryNote(last)
          ? PrimaryButton(
              key: const ValueKey('retry-fix'),
              label: l.retryFix,
              onPressed: busy
                  ? null
                  : () => _retryFix(develop: developNotable(last)),
            )
          : PrimaryButton(label: l.retry, onPressed: busy ? null : _retry);
    } else {
      return null;
    }
    final buttons = Row(
      children: [
        Expanded(child: secondary),
        const SizedBox(width: AppSpacing.tileGap),
        Expanded(child: primary),
      ],
    );
    return IssueActionBar(
      issue: null,
      onRefresh: _notifier.reload,
      child: link == null
          ? buttons
          : Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [buttons, link],
            ),
    );
  }

  List<Widget> _content(
    BuildContext context,
    ProjectDetailState s,
    TeamProject project,
  ) {
    final c = AppColors.of(context);
    final gate = project.phase == TeamPhase.awaitingDecision
        ? gateJob(project)
        : null;
    final failed = project.phase == TeamPhase.failed;
    final finished =
        project.phase == TeamPhase.stopped || project.phase == TeamPhase.merged;
    // D12: plan onaylıysa yol haritası kartı; "çalışıyor" dalında "Şu an"
    // kartının altında, takılı projede hata kartının altında, birleşmiş
    // projede belgelerin üstünde (yeni istek zinciri yeniden başlatır).
    // Kapıda ve durdurulmuş projede çizilmez.
    final roadmap =
        gate == null &&
        project.phase != TeamPhase.stopped &&
        showsRoadmapCard(project);
    // Fikir metni D5, D6 ve D12'de gösterilmez.
    final showIdea =
        !failed &&
        !roadmap &&
        !(gate != null && decisionKind(project, gate) == DecisionKind.merge);
    final sections = <Widget>[];

    if (gate != null) {
      sections.add(
        DecisionCard(
          project: project,
          job: gate,
          onReadDocument: () {
            final doc = documentForJob(
              AppLocalizations.of(context),
              project,
              gate,
            );
            if (doc != null) _openDocument(doc);
          },
        ),
      );
      sections.add(DocumentsCard(project: project, onOpen: _openDocument));
    } else {
      if (failed) {
        final job = project.jobs.lastOrNull;
        final l = AppLocalizations.of(context);
        final text = failureText(l, job);
        sections.add(
          FailureCard(
            text: text,
            rejection: s.retryRejection?.message,
            stage: job?.stage ?? project.stage,
            onDetails: () => _openDocument(
              ProjectDocument(
                title: l.documentError,
                body: text,
                agent: stageAgent(job?.stage ?? project.stage),
                projectName: project.name,
                writtenAt: job?.updatedAt,
              ),
            ),
          ),
        );
        if (roadmap) {
          sections.add(RoadmapCard(project: project, onOpen: _openRoadmap));
        }
      } else if (finished) {
        // BİTİŞ-1: sonuç kartı yol haritası kartının üstünde.
        sections.add(
          ResultCard(
            project: project,
            onAddRequest: canRequest(project) ? _openRoadmap : null,
          ),
        );
        if (roadmap) {
          sections.add(RoadmapCard(project: project, onOpen: _openRoadmap));
        }
        if (documentJobs(project).isNotEmpty) {
          sections.add(DocumentsCard(project: project, onOpen: _openDocument));
        }
      } else {
        final running = runningJob(project);
        if (running != null) {
          sections.add(
            NowCard(
              job: running,
              activity: currentActivity(project, s.events),
              clock: ref.read(clockProvider),
              featureTitles: featureTitles(project),
            ),
          );
        }
        // D12: "Şu an" kartının altında yol haritası.
        if (roadmap) {
          sections.add(RoadmapCard(project: project, onOpen: _openRoadmap));
        }
        sections.add(TeamStrip(members: teamBoard(project)));
      }
      sections.add(
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            FeedHeading(count: s.events.length, onAll: _openSteps),
            const SizedBox(height: AppSpacing.xs),
            HighlightFeed(
              project: project,
              events: s.events,
              onOpen: _openDocument,
              connecting: !s.feedReady && runningJob(project) != null,
            ),
          ],
        ),
      );
    }

    return [
      Align(
        alignment: Alignment.centerLeft,
        child: PhaseTag(project: project, detailed: true),
      ),
      const SizedBox(height: AppSpacing.s),
      Text(
        project.name,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: AppTextStyles.titleL.copyWith(color: c.textPrimary),
      ),
      if (showIdea && project.idea.trim().isNotEmpty) ...[
        const SizedBox(height: AppSpacing.xs),
        Text(
          project.idea,
          maxLines: 3,
          overflow: TextOverflow.ellipsis,
          style: AppTextStyles.bodySmall.copyWith(color: c.textSecondary),
        ),
      ],
      const SizedBox(height: AppSpacing.inner),
      StageSegments(progress: stageProgress(project), showSteps: true),
      for (final section in sections) ...[
        const SizedBox(height: AppSpacing.group),
        section,
      ],
    ];
  }
}

/// Belirteç geçersiz ya da ayarsız: ekran yeniden eşleştirme kartında kalır.
bool isTerminal(ProjectDetailState s) =>
    s.failure is Unauthorized || s.failure is NotConfigured;

/// Proje yokken ya da belirteç geçersizken gövde (D3-D6, D10).
class ProjectStatusView extends StatelessWidget {
  const ProjectStatusView({
    required this.state,
    required this.onReload,
    super.key,
  });

  final ProjectDetailState state;
  final VoidCallback onReload;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    switch (state.failure) {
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
          onAction: onReload,
        );
      case Rejected(:final message):
        return _Message(text: message, action: l.retry, onAction: onReload);
      case final Unexpected failure:
        return Padding(
          padding: const EdgeInsets.only(top: AppSpacing.emptyTop),
          child: LoadFailure(
            error: failure.code,
            code: failure.code,
            onRefresh: onReload,
          ),
        );
    }
  }
}

/// Kapı çubuğunun altındaki ret metin düğmesi (13/18 SemiBold,
/// `statusNoGoFg`); gerekçe sayfasını açar.
class _StopLink extends StatelessWidget {
  const _StopLink({required this.label, required this.onPressed});

  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return TextButton(
      key: const ValueKey('gate-stop'),
      onPressed: onPressed,
      style: TextButton.styleFrom(
        foregroundColor: c.statusNoGoFg,
        minimumSize: const Size(AppSpacing.minTouch, AppSpacing.minTouch),
        textStyle: AppTextStyles.bodySmall.copyWith(
          fontWeight: FontWeight.w600,
        ),
      ),
      child: Text(label, textAlign: TextAlign.center),
    );
  }
}

/// Akış koptuğunda üstteki şerit.
class ReconnectingBanner extends StatelessWidget {
  const ReconnectingBanner({required this.text, super.key});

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
