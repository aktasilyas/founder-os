import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:founder_os/domain/team/stopped_reason.dart';
import 'package:founder_os/domain/team/team_board.dart';
import 'package:founder_os/domain/team/team_project.dart';
import 'package:founder_os/l10n/app_localizations.dart';
import 'package:founder_os/presentation/common/app_buttons.dart';
import 'package:founder_os/presentation/team/widgets/detail_card.dart';
import 'package:founder_os/presentation/theme/app_colors.dart';
import 'package:founder_os/presentation/theme/app_metrics.dart';
import 'package:founder_os/presentation/theme/app_text_styles.dart';

/// BİTİŞ-1 sonuç kartı: biten projede ne olduğunu söyler. Birleşmiş projede
/// "Geliştirme tamamlandı" (yalnız birleştirme durumu ve proje klasörünün
/// kimliği; yayın ya da çalışan ürün iddiası yok), testleri koşulmadan
/// birleşen iş varsa sayısı, [onAddRequest] verilirse "İstek ekle".
/// Durdurulmuş projede "Durduruldu": reddedilen kapı, düz metin ret notu ve
/// devam yönlendirmesi; düğme yok. Öteki evrelerde çizilmez.
class ResultCard extends StatelessWidget {
  const ResultCard({required this.project, this.onAddRequest, super.key});

  final TeamProject project;

  /// Yol haritasını açar; null ise düğme yok (birleşmiş projede).
  final VoidCallback? onAddRequest;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final l = AppLocalizations.of(context);
    final merged = project.phase == TeamPhase.merged;
    if (!merged && project.phase != TeamPhase.stopped) {
      return const SizedBox.shrink();
    }
    final fg = merged ? c.statusGoFg : c.textPrimary;
    final String title;
    final List<String> lines;
    if (merged) {
      title = l.resultMergedTitle;
      final untested = mergedWithoutTests(project);
      lines = [
        l.resultMergedBody(project.id),
        if (untested > 0) l.resultMergedUntested(untested),
      ];
    } else {
      final reason = stoppedReason(project);
      title = l.teamPhaseStopped;
      lines = [
        switch (reason.gate) {
          StoppedGate.scope => l.resultStoppedAtScope,
          StoppedGate.plan => l.resultStoppedAtPlan,
          StoppedGate.merge => l.resultStoppedAtMerge,
          StoppedGate.generic => l.resultStoppedGeneric,
        },
        if (reason.note case final note?) l.resultStoppedNote(note),
        l.resultStoppedNext,
      ];
    }
    final action = merged ? onAddRequest : null;
    return DetailCard(
      key: const ValueKey('result-card'),
      color: merged ? c.statusGoBg : null,
      shadow: !merged,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(
                merged ? LucideIcons.circle_check : LucideIcons.circle_stop,
                size: AppIconSize.m,
                color: fg,
              ),
              const SizedBox(width: AppSpacing.s),
              Expanded(
                child: Text(
                  title,
                  style: AppTextStyles.cardTitle.copyWith(color: fg),
                ),
              ),
            ],
          ),
          for (final line in lines) ...[
            const SizedBox(height: AppSpacing.s),
            Text(
              line,
              style: AppTextStyles.bodySmall.copyWith(
                color: merged ? fg : c.textSecondary,
              ),
            ),
          ],
          if (action != null) ...[
            const SizedBox(height: AppSpacing.inner),
            SecondaryButton(
              key: const ValueKey('result-add-request'),
              label: l.resultAddRequest,
              icon: LucideIcons.plus,
              onPressed: action,
            ),
          ],
        ],
      ),
    );
  }
}
