import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:founder_os/domain/team/feature_progress.dart';
import 'package:founder_os/domain/team/roadmap.dart';
import 'package:founder_os/domain/team/team_errors.dart';
import 'package:founder_os/domain/team/team_job.dart';
import 'package:founder_os/domain/team/team_project.dart';
import 'package:founder_os/l10n/app_localizations.dart';
import 'package:founder_os/presentation/common/screen_header.dart';
import 'package:founder_os/presentation/common/status_tag.dart';
import 'package:founder_os/presentation/team/project_detail_notifier.dart';
import 'package:founder_os/presentation/team/project_detail_screen.dart';
import 'package:founder_os/presentation/team/team_text.dart';
import 'package:founder_os/presentation/team/widgets/confirm_sheet.dart';
import 'package:founder_os/presentation/team/widgets/detail_card.dart';
import 'package:founder_os/presentation/theme/app_colors.dart';
import 'package:founder_os/presentation/theme/app_metrics.dart';
import 'package:founder_os/presentation/theme/app_text_styles.dart';

/// Satırın etiketi: metin ve ton. Süren maddede aşamanın adı; maddenin işi
/// yoksa projenin aşaması.
(String, StatusTone) featureStatusTag(
  AppLocalizations l,
  FeatureProgress row,
  TeamStage projectStage,
) => switch (row.status) {
  FeatureStatus.merged => (l.roadmapStatusMerged, StatusTone.go),
  FeatureStatus.waitingDecision => (l.roadmapStatusWaiting, StatusTone.hold),
  FeatureStatus.stuck => (l.roadmapStatusStuck, StatusTone.noGo),
  FeatureStatus.working => (
    stageName(l, row.stage ?? projectStage),
    StatusTone.research,
  ),
  FeatureStatus.pending => (l.roadmapStatusPending, StatusTone.neutral),
  FeatureStatus.unknown => (l.teamUnknown, StatusTone.neutral),
};

/// "İstek" ya da "Düzeltme" etiketi; sıradan maddede null.
String? featureKindTag(AppLocalizations l, TeamFeatureKind kind) =>
    switch (kind) {
      TeamFeatureKind.request => l.roadmapKindRequest,
      TeamFeatureKind.fix => l.roadmapKindFix,
      TeamFeatureKind.feature || TeamFeatureKind.unknown => null,
    };

/// D13 · Yol haritası: projenin görünen maddeleri sırayla; bekleyen madde
/// onayla çıkarılır. Proje ekranıyla aynı durumu izler, geri dönünce o ekran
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

  void _showFailure(TeamFailure failure) {
    final l = AppLocalizations.of(context);
    final text = switch (failure) {
      Unreachable() => l.bridgeUnreachableHint,
      Rejected(:final message) => message,
      Unexpected(:final code) => l.unexpectedError(code),
      Unauthorized() || NotConfigured() => null,
    };
    if (failure is Unexpected && kDebugMode) {
      debugPrint('roadmap action: ${failure.code}');
    }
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

    return Scaffold(
      backgroundColor: c.bgPage,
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
                bottom,
              ),
              children: terminal || project == null
                  ? [ProjectStatusView(state: s, onReload: _notifier.reload)]
                  : _content(context, project, busy: s.busyAction != null),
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
  }) {
    final c = AppColors.of(context);
    final l = AppLocalizations.of(context);
    final rows = featureProgress(project);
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
          l.roadmapCounts(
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
                    if (i > 0) const SizedBox(height: AppSpacing.inner),
                    _FeatureRow(
                      key: ValueKey('roadmap-row-${rows[i].feature.seq}'),
                      row: rows[i],
                      projectStage: project.stage,
                      onDrop: busy ? null : () => _drop(rows[i].feature),
                    ),
                  ],
                ],
              ),
      ),
    ];
  }
}

class _FeatureRow extends StatelessWidget {
  const _FeatureRow({
    required this.row,
    required this.projectStage,
    required this.onDrop,
    super.key,
  });

  final FeatureProgress row;
  final TeamStage projectStage;
  final VoidCallback? onDrop;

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
        _SeqBadge(seq: f.seq, status: row.status),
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
                            height: 18 / 13,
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
                    height: 14 / 11,
                  ),
                ),
              if (row.status == FeatureStatus.pending)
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
                      alignment: Alignment.centerLeft,
                      textStyle: AppTextStyles.label,
                    ),
                    child: Text(l.roadmapDrop),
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

/// Sıra rozeti: yuvarlak, durumun renginde.
class _SeqBadge extends StatelessWidget {
  const _SeqBadge({required this.seq, required this.status});

  final int seq;
  final FeatureStatus status;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final (bg, fg) = switch (status) {
      FeatureStatus.merged => (c.statusGoBg, c.statusGoFg),
      FeatureStatus.working ||
      FeatureStatus.waitingDecision ||
      FeatureStatus.stuck => (c.statusResearchBg, c.statusResearchFg),
      FeatureStatus.pending ||
      FeatureStatus.unknown => (c.bgField, c.textSecondary),
    };
    return ExcludeSemantics(
      child: Container(
        width: AppAvatar.feed,
        height: AppAvatar.feed,
        alignment: Alignment.center,
        decoration: BoxDecoration(color: bg, shape: BoxShape.circle),
        child: Text('$seq', style: AppTextStyles.label.copyWith(color: fg)),
      ),
    );
  }
}
