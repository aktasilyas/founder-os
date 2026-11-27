import 'package:flutter/material.dart';
import 'package:founder_os/domain/team/stage_progress.dart';
import 'package:founder_os/domain/team/team_project.dart';
import 'package:founder_os/l10n/app_localizations.dart';
import 'package:founder_os/presentation/team/team_text.dart';
import 'package:founder_os/presentation/theme/app_colors.dart';
import 'package:founder_os/presentation/theme/app_metrics.dart';
import 'package:founder_os/presentation/theme/app_text_styles.dart';

/// İlerleme çubuğu (D-EKRANLAR "İlerleme çubuğu"): plan öncesi üç parça,
/// plan onaylıyken yol haritasındaki iş sayısı kadar parça, eski K4 projesinde
/// altı parça. Tamamlananlar `accent`, geçerli parça evrenin rengi (%55),
/// kalanlar `bgField`.
class StageSegments extends StatelessWidget {
  const StageSegments({
    required this.progress,
    this.showCaption = true,
    this.showSteps = false,
    super.key,
  });

  final StageProgress progress;

  /// Yazı başka yerde (ör. kartın alt satırı) veriliyorsa kapatılır.
  final bool showCaption;

  /// Yol haritası çubuğunda alt satırın sağına işin adımını (beş nokta ve
  /// adımın adı) koyar; yalnız proje ekranında açılır.
  final bool showSteps;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final l = AppLocalizations.of(context);
    final bar = Row(
      children: [
        for (var i = 0; i < progress.total; i++) ...[
          if (i > 0) const SizedBox(width: AppStageBar.gap),
          Expanded(
            child: SizedBox(
              height: AppStageBar.height,
              child: DecoratedBox(
                key: const ValueKey('stage-segment'),
                decoration: BoxDecoration(
                  color: _segmentColor(c, progress, i),
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                ),
              ),
            ),
          ),
        ],
      ],
    );
    return Semantics(
      label: stageProgressSemantics(l, progress),
      excludeSemantics: true,
      child: showCaption
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                bar,
                const SizedBox(height: AppSpacing.s),
                _caption(c, l),
              ],
            )
          : bar,
    );
  }

  Widget _caption(AppColors c, AppLocalizations l) {
    final text = stageProgressCaption(l, progress);
    if (progress.kind != StageProgressKind.roadmap) {
      return Text(
        text,
        style: AppTextStyles.chip.copyWith(
          color: c.textMuted,
          fontWeight: FontWeight.w400,
        ),
      );
    }
    final left = Text(
      text,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: AppTextStyles.label.copyWith(color: c.textSecondary),
    );
    final step = progress.step;
    if (!showSteps || step == null) return left;
    return Row(
      children: [
        Expanded(child: left),
        const SizedBox(width: AppSpacing.s),
        _StepDots(progress: progress, step: step),
      ],
    );
  }
}

/// Parçanın rengi: dolu `accent`, geçerli parça evrenin rengi (%55), kalan
/// `bgField`.
Color _segmentColor(AppColors c, StageProgress p, int i) {
  if (p.allMerged || i < p.done) return c.accent;
  if (i != p.current) return c.bgField;
  return _phaseColor(c, p.phase);
}

Color _phaseColor(AppColors c, TeamPhase phase) {
  final fg = switch (phase) {
    TeamPhase.awaitingDecision => c.statusHoldFg,
    TeamPhase.failed || TeamPhase.stopped => c.statusNoGoFg,
    _ => c.statusResearchFg,
  };
  return fg.withValues(alpha: AppStageBar.currentAlpha);
}

/// Çubuğun altındaki yazı: "2/3 · Kapsam", "İş 2/5 · Not listeleme",
/// "İş 5/5 · Birleşti", eski çubukta "3/6 · Geliştirme". Yol haritası
/// çubuğunda işin adı bilinmiyorsa yalnız "İş 2/5".
String stageProgressCaption(AppLocalizations l, StageProgress p) {
  final stage = stageName(l, stageFromKey(p.captionKey));
  return switch (p.kind) {
    StageProgressKind.roadmap =>
      p.allMerged
          ? l.teamRoadmapCaptionMerged(p.total)
          : p.itemTitle == null
          ? l.teamRoadmapCaptionNoTitle(p.item, p.total)
          : l.teamRoadmapCaption(p.item, p.total, p.itemTitle!),
    StageProgressKind.prePlan => l.teamStageCaptionPre(p.current + 1, stage),
    StageProgressKind.legacy => l.teamStageCaption(p.current + 1, stage),
  };
}

/// Bütün çubuk için tek ekran okuyucu etiketi.
String stageProgressSemantics(AppLocalizations l, StageProgress p) {
  final stage = stageName(l, stageFromKey(p.captionKey));
  switch (p.kind) {
    case StageProgressKind.roadmap:
      final title = p.itemTitle;
      if (p.allMerged || title == null) return stageProgressCaption(l, p);
      if (p.step == null) {
        return l.teamRoadmapSemanticsNoStep(p.item, p.total, title);
      }
      return l.teamRoadmapSemantics(p.item, p.total, title, stage);
    case StageProgressKind.prePlan:
      return l.teamStageSemanticsPre(p.current + 1, stage);
    case StageProgressKind.legacy:
      return l.teamStageSemantics(p.current + 1, stage);
  }
}

/// İşin içindeki beş adım: önceki adımlar `accent`, geçerli adım evrenin rengi
/// (%55), kalanlar `bgField`; yanında geçerli adımın adı. Nokta çapı çubuk
/// parçasının yüksekliğidir ([AppStageBar.height]).
class _StepDots extends StatelessWidget {
  const _StepDots({required this.progress, required this.step});

  final StageProgress progress;
  final int step;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final l = AppLocalizations.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < _stepCount; i++) ...[
          if (i > 0) const SizedBox(width: AppStageBar.gap),
          SizedBox.square(
            dimension: AppStageBar.height,
            child: DecoratedBox(
              key: const ValueKey('step-dot'),
              decoration: BoxDecoration(
                color: i < step
                    ? c.accent
                    : i == step
                    ? _phaseColor(c, progress.phase)
                    : c.bgField,
                shape: BoxShape.circle,
              ),
            ),
          ),
        ],
        const SizedBox(width: AppSpacing.s),
        Text(
          stageName(l, stageFromKey(progress.captionKey)),
          style: AppTextStyles.chip.copyWith(
            color: c.textMuted,
            fontWeight: FontWeight.w400,
          ),
        ),
      ],
    );
  }
}

/// Görev tanımı, Geliştirme, Doğrulama, İnceleme, Birleştirme.
const _stepCount = 5;
