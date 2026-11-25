import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:founder_os/domain/team/team_board.dart';
import 'package:founder_os/domain/team/team_job.dart';
import 'package:founder_os/domain/team/team_project.dart';
import 'package:founder_os/l10n/app_localizations.dart';
import 'package:founder_os/presentation/common/app_buttons.dart';
import 'package:founder_os/presentation/team/team_text.dart';
import 'package:founder_os/presentation/team/widgets/detail_card.dart';
import 'package:founder_os/presentation/theme/app_colors.dart';
import 'package:founder_os/presentation/theme/app_metrics.dart';
import 'package:founder_os/presentation/theme/app_text_styles.dart';

/// Kapının görünen adı: `kapsam` → Kapsam, `birlestirme` → Birleştirme;
/// bilinmeyen kapı işin aşamasıyla.
String gateName(AppLocalizations l, String? gate, TeamStage stage) =>
    switch (gate) {
      'kapsam' => l.teamStageScope,
      'birlestirme' => l.teamStageMerge,
      _ => stageName(l, stage),
    };

/// Belgedeki "Öneri:"/"Hüküm:" satırı kapıya göre: "Şefin önerisi: go",
/// "İnceleyicinin hükmü: …"; bilinmeyen kapıda satır olduğu gibi.
String? recommendationText(AppLocalizations l, String? gate, String? doc) {
  final line = recommendationLine(doc);
  if (line == null) return null;
  final colon = line.indexOf(':');
  final value = line.substring(colon + 1).trim();
  if (value.isEmpty) return null;
  return switch (gate) {
    'kapsam' => l.gateChiefRecommendation(value),
    'birlestirme' => l.gateReviewerVerdict(value),
    _ => line,
  };
}

/// P3 karar kartı: başlık, öneri satırı, (birleştirmede) doğrulama sonucu,
/// belge düğmesi, "Reddet" / "Onayla". [busy] iken eylemler pasif.
class GateCard extends StatelessWidget {
  const GateCard({
    required this.project,
    required this.job,
    required this.busy,
    required this.onOpenDocument,
    required this.onReject,
    required this.onApprove,
    super.key,
  });

  final TeamProject project;
  final TeamJob job;
  final bool busy;
  final VoidCallback onOpenDocument;
  final VoidCallback onReject;
  final VoidCallback onApprove;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final l = AppLocalizations.of(context);
    final gate = project.gate;
    final merge = gate == 'birlestirme';
    final recommendation = recommendationText(l, gate, job.result);
    final verified = merge ? verifyPassed(project) == true : null;
    final hasDocument = (job.result ?? '').trim().isNotEmpty;
    return DetailCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l.gateTitle(gateName(l, gate, job.stage)),
            style: AppTextStyles.focusTitle.copyWith(color: c.textPrimary),
          ),
          if (recommendation != null) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(
              recommendation,
              style: AppTextStyles.body.copyWith(color: c.textSecondary),
            ),
          ],
          if (verified != null) ...[
            const SizedBox(height: AppSpacing.s),
            Row(
              children: [
                Icon(
                  verified
                      ? LucideIcons.circle_check
                      : LucideIcons.circle_minus,
                  size: AppIconSize.s,
                  color: verified ? c.statusGoFg : c.textMuted,
                ),
                const SizedBox(width: AppSpacing.s),
                Expanded(
                  child: Text(
                    verified ? l.verifyPassed : l.verifyNotRun,
                    style: AppTextStyles.bodySmall.copyWith(
                      color: c.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
          ],
          if (hasDocument) ...[
            const SizedBox(height: AppSpacing.m),
            // Birleştirmede belge inceleme belgesidir: tek düğme
            // "Değişikliği gör" (iki düğme aynı belgeyi açardı).
            SecondaryButton(
              label: merge ? l.gateViewChange : l.gateReadDocument,
              icon: LucideIcons.file_text,
              onPressed: onOpenDocument,
            ),
          ],
          const SizedBox(height: AppSpacing.inner),
          Row(
            children: [
              Expanded(
                child: SecondaryButton(
                  label: l.gateReject,
                  onPressed: busy ? null : onReject,
                ),
              ),
              const SizedBox(width: AppSpacing.inner),
              Expanded(
                child: PrimaryButton(
                  key: const ValueKey('gate-approve'),
                  label: l.gateApprove,
                  onPressed: busy ? null : onApprove,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
