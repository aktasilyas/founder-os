import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:founder_os/domain/ideas/violation.dart';
import 'package:founder_os/domain/team/feature_progress.dart';
import 'package:founder_os/domain/team/roadmap.dart';
import 'package:founder_os/domain/team/team_errors.dart';
import 'package:founder_os/domain/team/team_job.dart';
import 'package:founder_os/domain/team/team_project.dart';
import 'package:founder_os/l10n/app_localizations.dart';
import 'package:founder_os/presentation/common/action_bar.dart';
import 'package:founder_os/presentation/common/app_buttons.dart';
import 'package:founder_os/presentation/common/rule_sheet.dart';
import 'package:founder_os/presentation/common/screen_header.dart';
import 'package:founder_os/presentation/common/status_tag.dart';
import 'package:founder_os/presentation/team/failure_text.dart';
import 'package:founder_os/presentation/team/project_detail_notifier.dart';
import 'package:founder_os/presentation/team/project_detail_screen.dart';
import 'package:founder_os/presentation/team/widgets/confirm_sheet.dart';
import 'package:founder_os/presentation/team/widgets/detail_card.dart';
import 'package:founder_os/presentation/team/widgets/feature_parts.dart';
import 'package:founder_os/presentation/team/widgets/note_sheet.dart';
import 'package:founder_os/presentation/theme/app_colors.dart';
import 'package:founder_os/presentation/theme/app_metrics.dart';
import 'package:founder_os/presentation/theme/app_text_styles.dart';

/// Köprünün aktif proje sınırı kuralı (`rule`).
const _activeProjectsRule = 'activeProjects';

/// "Düzeltme iste" ve "İstek ekle" görünür mü: plan onaylı (`roadmap` var),
/// proje durdurulmamış ve arşivlenmemiş. Birleşmiş projede görünür (istek
/// zinciri yeniden başlatır).
bool canRequest(TeamProject p) =>
    p.roadmap != null && p.phase != TeamPhase.stopped && p.archivedAt == null;

/// D13 · Yol haritası: projenin görünen maddeleri sırayla; bekleyen ya da
/// takılan madde onayla çıkarılır, birleşmiş maddeye düzeltme istenir (D15),
/// altta "İstek ekle". Proje ekranıyla aynı durumu izler, geri dönünce o ekran
/// güncel kalır.
class RoadmapScreen extends ConsumerStatefulWidget {
  const RoadmapScreen({required this.projectId, super.key});

  final String projectId;

  @override
  ConsumerState<RoadmapScreen> createState() => _RoadmapScreenState();
}

class _RoadmapScreenState extends ConsumerState<RoadmapScreen> {
  /// Açık onay sayfası: çift dokunuş ikinciyi açmaz.
  bool _sheetOpen = false;

  ProjectDetailNotifier get _notifier =>
      ref.read(projectDetailProvider(widget.projectId).notifier);

  Future<void> _drop(TeamFeature feature) async {
    if (_sheetOpen) return;
    final l = AppLocalizations.of(context);
    _sheetOpen = true;
    final bool ok;
    try {
      ok = await showConfirmSheet(
        context,
        title: l.roadmapDropTitle,
        body: l.roadmapDropBody(feature.title),
        confirmLabel: l.roadmapDrop,
      );
    } finally {
      _sheetOpen = false;
    }
    if (!ok || !mounted) return;
    final outcome = await _notifier.dropFeature(feature.seq);
    if (!mounted) return;
    if (outcome case ActionFailed(:final failure)) _showFailure(failure);
  }

  /// D15 ([fix] doluysa, `refSeq` = onun sırası) ya da "İstek ekle" not
  /// sayfası. Gönderimi sayfa yürütür; sınır aşımında gerekçe sorulur ve
  /// yalnız o dokunuştan sonra `overrideReason` ile bir kez yeniden gönderilir.
  Future<void> _request({TeamFeature? fix}) async {
    if (_sheetOpen) return;
    final l = AppLocalizations.of(context);
    _sheetOpen = true;
    try {
      await showNoteSheet(
        context,
        title: fix == null ? l.roadmapRequestTitle : l.roadmapFixTitle,
        body: fix == null ? l.roadmapRequestBody : l.roadmapFixBody(fix.title),
        fieldLabel: fix == null ? l.roadmapRequestLabel : l.roadmapFixLabel,
        hint: fix == null ? l.roadmapRequestHint : l.roadmapFixHint,
        hintAgent: 'mimar',
        submitLabel: fix == null ? l.roadmapRequestSubmit : l.roadmapFixSubmit,
        onSubmit: (text) => _send(text, refSeq: fix?.seq),
      );
    } finally {
      _sheetOpen = false;
    }
  }

  Future<String?> _send(String text, {int? refSeq}) async {
    // `await` sonrasında `context` kullanılmasın diye önce alınır.
    final l = AppLocalizations.of(context);
    final first = await _notifier.addRequest(text, refSeq: refSeq);
    if (first case ActionFailed(
      failure: Rejected(rule: _activeProjectsRule) && final limit,
    )) {
      if (!mounted) return null;
      final reason = await showRuleSheet(
        context,
        violations: [K2Violation(limit.activeNames.length)],
        titleOverride: limit.message,
        details: limit.activeNames,
        cancelLabel: l.cancel,
      );
      // Vazgeçildi: not sayfası açık kalır, sınır metni orada görünür.
      if (reason == null || !mounted) return limit.message;
      return _failureText(
        l,
        await _notifier.addRequest(
          text,
          refSeq: refSeq,
          overrideReason: reason,
        ),
      );
    }
    return _failureText(l, first);
  }

  /// Not sayfasına dönen ileti: başarıda null; gönderilmeyen istekte
  /// (başka eylem sürüyor) sayfa açık kalır.
  String? _failureText(AppLocalizations l, ActionOutcome outcome) =>
      switch (outcome) {
        ActionFailed(:final failure) => actionFailureText(
          l,
          failure,
          'roadmap request',
        ),
        ActionDone() => null,
        ActionIgnored() => l.actionNotSent,
      };

  void _showFailure(TeamFailure failure) {
    final text = actionFailureText(
      AppLocalizations.of(context),
      failure,
      'roadmap action',
    );
    if (text == null) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  @override
  Widget build(BuildContext context) {
    final provider = projectDetailProvider(widget.projectId);
    final s = ref.watch(provider);
    final c = AppColors.of(context);
    final l = AppLocalizations.of(context);
    final project = s.project;
    final terminal = isTerminal(s);
    final top = MediaQuery.paddingOf(context).top + AppSpacing.xs;
    final bottom = MediaQuery.paddingOf(context).bottom + AppSpacing.l;
    final busy = s.busyAction != null;
    final requests = !terminal && project != null && canRequest(project);

    return Scaffold(
      backgroundColor: c.bgPage,
      // Liste uzunken de altta sabit.
      bottomNavigationBar: requests
          ? IssueActionBar(
              issue: null,
              onRefresh: _notifier.reload,
              child: PrimaryButton(
                key: const ValueKey('roadmap-add-request'),
                label: l.roadmapAddRequest,
                onPressed: busy ? null : _request,
              ),
            )
          : null,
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
            child: ScreenHeader(title: l.roadmapTitle),
          ),
          Expanded(
            child: ListView(
              padding: EdgeInsets.fromLTRB(
                AppSpacing.screen,
                AppSpacing.s,
                AppSpacing.screen,
                requests ? AppSpacing.l : bottom,
              ),
              children: terminal || project == null
                  ? [ProjectStatusView(state: s, onReload: _notifier.reload)]
                  : _content(context, project, busy: busy, requests: requests),
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _content(
    BuildContext context,
    TeamProject project, {
    required bool busy,
    required bool requests,
  }) {
    final c = AppColors.of(context);
    final l = AppLocalizations.of(context);
    final rows = roadmapOrder(featureProgress(project));
    final counts = featureCounts(rows);
    return [
      Text(
        project.name,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: AppTextStyles.titleL.copyWith(color: c.textPrimary),
      ),
      if (rows.isNotEmpty) ...[
        const SizedBox(height: AppSpacing.xs),
        Text(
          counts.stuck > 0
              ? l.roadmapCountsStuck(
                  counts.total,
                  counts.merged,
                  counts.active,
                  counts.pending,
                  counts.stuck,
                )
              : l.roadmapCounts(
                  counts.total,
                  counts.merged,
                  counts.active,
                  counts.pending,
                ),
          style: AppTextStyles.bodySmall.copyWith(color: c.textSecondary),
        ),
      ],
      const SizedBox(height: AppSpacing.inner),
      DetailCard(
        child: rows.isEmpty
            ? Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.l),
                child: Center(
                  child: Text(
                    l.roadmapEmpty,
                    textAlign: TextAlign.center,
                    style: AppTextStyles.bodySmall.copyWith(color: c.textMuted),
                  ),
                ),
              )
            : Column(
                children: [
                  for (var i = 0; i < rows.length; i++) ...[
                    // "Çıkar" ve "Düzeltme iste" 48 dp'lik dokunma alanı taşır;
                    // altındaki boşluk satır aralığını zaten karşılar.
                    if (i > 0 &&
                        !_hasAction(
                          rows[i - 1],
                          project: project,
                          requests: requests,
                        ))
                      const SizedBox(height: AppSpacing.inner),
                    _FeatureRow(
                      key: ValueKey('roadmap-row-${rows[i].feature.seq}'),
                      row: rows[i],
                      projectStage: project.stage,
                      showDrop: _canDrop(rows[i], project),
                      onDrop: busy ? null : () => _drop(rows[i].feature),
                      showFix: requests,
                      onFix: busy ? null : () => _request(fix: rows[i].feature),
                    ),
                  ],
                ],
              ),
      ),
    ];
  }
}

/// "Çıkar" görünür mü: bekleyen madde ya da takılmış projede takılan madde;
/// arşivli projede hiçbiri.
bool _canDrop(FeatureProgress row, TeamProject project) =>
    project.archivedAt == null &&
    (row.status == FeatureStatus.pending ||
        (project.phase == TeamPhase.failed &&
            row.status == FeatureStatus.stuck));

/// Satırın altında eylem metni var mı ("Çıkar" ya da "Düzeltme iste").
bool _hasAction(
  FeatureProgress row, {
  required TeamProject project,
  required bool requests,
}) =>
    _canDrop(row, project) || (requests && row.status == FeatureStatus.merged);

class _FeatureRow extends StatelessWidget {
  const _FeatureRow({
    required this.row,
    required this.projectStage,
    required this.showDrop,
    required this.onDrop,
    required this.showFix,
    required this.onFix,
    super.key,
  });

  final FeatureProgress row;
  final TeamStage projectStage;

  /// Satırda "Çıkar" gösterilir mi ([_canDrop]).
  final bool showDrop;
  final VoidCallback? onDrop;

  /// Birleşmiş satırda "Düzeltme iste" gösterilir mi ([canRequest]).
  final bool showFix;
  final VoidCallback? onFix;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final l = AppLocalizations.of(context);
    final f = row.feature;
    final (status, tone) = featureStatusTag(l, row, projectStage);
    final kind = featureKindTag(l, f.kind);
    final summary = f.summary?.trim() ?? '';
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FeatureSeqBadge(seq: f.seq, status: row.status),
        const SizedBox(width: AppSpacing.inner),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              LayoutBuilder(
                builder: (context, box) => Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(top: AppSpacing.xs),
                        child: Text(
                          f.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.bodySmall.copyWith(
                            color: c.textPrimary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.s),
                    ConstrainedBox(
                      constraints: BoxConstraints(
                        maxWidth: box.maxWidth * _tagShare,
                      ),
                      child: Wrap(
                        alignment: WrapAlignment.end,
                        spacing: AppSpacing.xs,
                        runSpacing: AppSpacing.xs,
                        children: [
                          if (kind != null)
                            StatusTag(
                              label: kind,
                              tone: StatusTone.pool,
                              small: true,
                            ),
                          StatusTag(label: status, tone: tone, small: true),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              if (summary.isNotEmpty)
                Text(
                  summary,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.chip.copyWith(
                    color: c.textMuted,
                    fontWeight: FontWeight.w400,
                  ),
                ),
              if (showDrop)
                Semantics(
                  button: true,
                  label: l.roadmapDropSemantics(f.title),
                  excludeSemantics: true,
                  child: TextButton(
                    key: ValueKey('roadmap-drop-${f.seq}'),
                    onPressed: onDrop,
                    style: TextButton.styleFrom(
                      foregroundColor: c.textSecondary,
                      minimumSize: const Size(0, AppSpacing.minTouch),
                      padding: EdgeInsets.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      alignment: Alignment.topLeft,
                      textStyle: AppTextStyles.label,
                    ),
                    child: Text(l.roadmapDrop),
                  ),
                ),
              if (row.status == FeatureStatus.merged && showFix)
                Semantics(
                  button: true,
                  label: l.roadmapRequestFixSemantics(f.title),
                  excludeSemantics: true,
                  child: TextButton(
                    key: ValueKey('roadmap-fix-${f.seq}'),
                    onPressed: onFix,
                    style: TextButton.styleFrom(
                      foregroundColor: c.accent,
                      minimumSize: const Size(0, AppSpacing.minTouch),
                      padding: EdgeInsets.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      alignment: Alignment.topLeft,
                      textStyle: AppTextStyles.label,
                    ),
                    child: Text(l.roadmapRequestFix),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Etiketlerin satırda alabileceği en çok pay.
const _tagShare = 0.55;
