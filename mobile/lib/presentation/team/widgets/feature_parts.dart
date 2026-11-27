import 'package:flutter/material.dart';
import 'package:founder_os/domain/team/feature_progress.dart';
import 'package:founder_os/domain/team/roadmap.dart';
import 'package:founder_os/domain/team/team_job.dart';
import 'package:founder_os/l10n/app_localizations.dart';
import 'package:founder_os/presentation/common/format.dart';
import 'package:founder_os/presentation/common/status_tag.dart';
import 'package:founder_os/presentation/team/team_text.dart';
import 'package:founder_os/presentation/theme/app_colors.dart';
import 'package:founder_os/presentation/theme/app_metrics.dart';
import 'package:founder_os/presentation/theme/app_text_styles.dart';

// Yol haritası maddesinin D12 ve D13'te ortak parçaları: durum etiketi,
// tür etiketi, D12 durum satırı ve sıra rozeti. İki ekran aynı türetmeyi
// (`featureProgress`) kullanır, birbirinden ayrışmaz.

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

/// D12 kartındaki durum satırı (11/14): metin ve renk. `"Birleşti · <saat>"`
/// `statusGoFg`, `"<Adım> sürüyor"` `statusResearchFg`, "Sırada" `textMuted`;
/// kapıdaki ve takılan madde D13'teki etiketin metni ve rengiyle.
(String, Color) featureStatusLine(
  AppLocalizations l,
  AppColors c,
  FeatureProgress row,
  TeamStage projectStage,
) {
  final (label, tone) = featureStatusTag(l, row, projectStage);
  final mergedAt = row.mergedAt;
  return switch (row.status) {
    FeatureStatus.merged => (
      mergedAt == null ? label : l.teamDotPair(label, clockTime(mergedAt)),
      c.statusGoFg,
    ),
    FeatureStatus.working => (l.teamPhaseWorking(label), c.statusResearchFg),
    FeatureStatus.pending || FeatureStatus.unknown => (label, c.textMuted),
    FeatureStatus.waitingDecision ||
    FeatureStatus.stuck => (label, toneColors(c, tone).$2),
  };
}

/// Sıra rozeti (28): yuvarlak, durumun renginde.
class FeatureSeqBadge extends StatelessWidget {
  const FeatureSeqBadge({required this.seq, required this.status, super.key});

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
        child: Text(
          seq.toString(),
          style: AppTextStyles.label.copyWith(color: fg),
        ),
      ),
    );
  }
}
