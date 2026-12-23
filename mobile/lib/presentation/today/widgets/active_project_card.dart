import 'package:flutter/material.dart';
import 'package:founder_os/domain/team/daily_plan.dart';
import 'package:founder_os/domain/team/stage_progress.dart';
import 'package:founder_os/l10n/app_localizations.dart';
import 'package:founder_os/presentation/common/status_tag.dart';
import 'package:founder_os/presentation/team/activity_l10n.dart';
import 'package:founder_os/presentation/team/team_text.dart';
import 'package:founder_os/presentation/team/widgets/stage_segments.dart';
import 'package:founder_os/presentation/theme/app_colors.dart';
import 'package:founder_os/presentation/theme/app_metrics.dart';
import 'package:founder_os/presentation/theme/app_text_styles.dart';

/// Plan kaleminin etiketi: sıradakinde "Sırada", ötekilerde evre etiketi.
(String, StatusTone) planItemTag(AppLocalizations l, DailyPlanItem item) =>
    item.kind == DailyPlanKind.queued
    ? (l.roadmapStatusPending, StatusTone.neutral)
    : phaseTagFor(l, item.project, detailed: false);

/// Plan kaleminin cümlesi: koşanda rol ve süren madde ("Geliştirici çalışıyor:
/// Ödendi işaretleme."), sıradakinde başlayacak rol ("Önceki iş bitince
/// inceleyici başlar."), ara anda aşama ("Doğrulama sürüyor.").
String planItemSentence(AppLocalizations l, DailyPlanItem item) {
  final role = agentName(l, stageAgent(item.stage));
  switch (item.kind) {
    case DailyPlanKind.running:
      final title = _withoutFinalDot(item.currentTitle);
      return title.isEmpty
          ? l.planRunning(role)
          : l.planRunningItem(role, title);
    case DailyPlanKind.queued:
      return l.planQueued(lowerFirstTr(role));
    case DailyPlanKind.idle:
      return l.planIdle(stageName(l, item.stage));
  }
}

/// Yol haritası satırı: "2/5 iş birleşti · Sırada: Vade hatırlatması". Yol
/// haritası yoksa null.
String? planItemProgress(AppLocalizations l, DailyPlanItem item) {
  final (merged, total) = (item.merged, item.total);
  if (merged == null || total == null) return null;
  final next = item.nextTitle;
  return next == null
      ? l.planMerged(merged, total)
      : l.planMergedNext(merged, total, next);
}

/// Nokta l10n metnindedir; noktayla biten başlıkta ikincisi eklenmez.
String _withoutFinalDot(String? text) {
  final trimmed = (text ?? '').trim();
  return trimmed.endsWith('.')
      ? trimmed.substring(0, trimmed.length - 1)
      : trimmed;
}

/// D1 "Bugünün planı" kartı: ad, etiket, aşama çubuğu, cümle ve varsa yol
/// haritası satırı. Dokununca proje detayı; kartta düğme yoktur. Ekran okuyucu
/// kartı tek etiket olarak okur.
class ActiveProjectCard extends StatelessWidget {
  const ActiveProjectCard({required this.item, required this.onTap, super.key});

  final DailyPlanItem item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final l = AppLocalizations.of(context);
    final project = item.project;
    final (tag, tone) = planItemTag(l, item);
    final sentence = planItemSentence(l, item);
    final progress = planItemProgress(l, item);
    final radius = BorderRadius.circular(AppRadius.infoBox);
    return Semantics(
      container: true,
      excludeSemantics: true,
      label: progress == null
          ? l.planCardSemantics(project.name, tag, sentence)
          : l.planCardSemanticsProgress(project.name, tag, sentence, progress),
      onTap: onTap,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: radius,
          boxShadow: AppShadows.card,
        ),
        child: Material(
          color: c.bgCard,
          borderRadius: radius,
          child: InkWell(
            onTap: onTap,
            borderRadius: radius,
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.listCardPadding),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          project.name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.cardTitle.copyWith(
                            color: c.textPrimary,
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.s),
                      StatusTag(label: tag, tone: tone, small: true),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.inner),
                  StageSegments(progress: stageProgress(project)),
                  const SizedBox(height: AppSpacing.titleGap),
                  Text(
                    sentence,
                    style: AppTextStyles.bodySmall.copyWith(
                      color: c.textSecondary,
                    ),
                  ),
                  if (progress != null) ...[
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      progress,
                      style: AppTextStyles.chip.copyWith(
                        color: c.textMuted,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
