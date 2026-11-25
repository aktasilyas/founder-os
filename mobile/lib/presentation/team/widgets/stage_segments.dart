import 'package:flutter/material.dart';
import 'package:founder_os/domain/team/stage_progress.dart';
import 'package:founder_os/domain/team/team_job.dart';
import 'package:founder_os/domain/team/team_project.dart';
import 'package:founder_os/l10n/app_localizations.dart';
import 'package:founder_os/presentation/team/team_text.dart';
import 'package:founder_os/presentation/theme/app_colors.dart';
import 'package:founder_os/presentation/theme/app_metrics.dart';
import 'package:founder_os/presentation/theme/app_text_styles.dart';

/// Altı parçalı aşama çubuğu ve altında "3/6 · Geliştirme" yazısı.
/// Tamamlananlar `accent`, geçerli parça evrenin rengi (%55), kalanlar `bgField`;
/// birleştirilmişte altısı da `accent`.
class StageSegments extends StatelessWidget {
  const StageSegments({
    required this.progress,
    this.showCaption = true,
    super.key,
  });

  final StageProgress progress;

  /// Yazı başka yerde (ör. kartın alt satırı) veriliyorsa kapatılır.
  final bool showCaption;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final l = AppLocalizations.of(context);
    final stage = stageName(l, _stageOf(progress.captionKey));
    final n = progress.current + 1;
    final merged = progress.phase == TeamPhase.merged;
    final bar = Row(
      children: [
        for (var i = 0; i < AppStageBar.segments; i++) ...[
          if (i > 0) const SizedBox(width: AppStageBar.gap),
          Expanded(
            child: SizedBox(
              height: AppStageBar.height,
              child: DecoratedBox(
                key: const ValueKey('stage-segment'),
                decoration: BoxDecoration(
                  color: _color(c, i, merged),
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                ),
              ),
            ),
          ),
        ],
      ],
    );
    return Semantics(
      label: l.teamStageSemantics(n, stage),
      excludeSemantics: true,
      child: showCaption
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                bar,
                const SizedBox(height: AppSpacing.s),
                Text(
                  l.teamStageCaption(n, stage),
                  style: AppTextStyles.chip.copyWith(
                    color: c.textMuted,
                    fontWeight: FontWeight.w400,
                  ),
                ),
              ],
            )
          : bar,
    );
  }

  Color _color(AppColors c, int i, bool merged) {
    if (merged || i < progress.done) return c.accent;
    if (i != progress.current) return c.bgField;
    final fg = switch (progress.phase) {
      TeamPhase.awaitingDecision => c.statusHoldFg,
      TeamPhase.failed || TeamPhase.stopped => c.statusNoGoFg,
      _ => c.statusResearchFg,
    };
    return fg.withValues(alpha: AppStageBar.currentAlpha);
  }

  static TeamStage _stageOf(String key) {
    for (final s in TeamStage.values) {
      if (s.name == key) return s;
    }
    return TeamStage.unknown;
  }
}
