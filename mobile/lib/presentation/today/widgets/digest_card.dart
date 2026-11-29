import 'package:flutter/material.dart';
import 'package:founder_os/domain/team/digest.dart';
import 'package:founder_os/l10n/app_localizations.dart';
import 'package:founder_os/presentation/team/widgets/detail_card.dart';
import 'package:founder_os/presentation/theme/app_colors.dart';
import 'package:founder_os/presentation/theme/app_metrics.dart';
import 'package:founder_os/presentation/theme/app_text_styles.dart';

/// D1 "Son 24 saat" kartı (F1-4): dört sayı tek satırda, altında köprünün
/// satırları geldiği gibi (en çok [digestLinesMax]). Dokunulabilir değildir;
/// köprü özeti desteklemiyorsa ya da özet yoksa ekran bu kartı hiç çizmez.
class DigestCard extends StatelessWidget {
  const DigestCard({required this.digest, super.key});

  final Digest digest;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final l = AppLocalizations.of(context);
    final stats = [
      (l.digestDone, digest.done, 'done'),
      (l.digestWaiting, digest.waitingGate, 'waiting'),
      (l.digestFailed, digest.failed, 'failed'),
      (l.digestActiveProjects, digest.activeProjects, 'active'),
    ];
    return DetailCard(
      key: const ValueKey('digest-card'),
      radius: AppRadius.card,
      padding: const EdgeInsets.all(AppSpacing.cardPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: Text(
              l.digestTitle,
              style: AppTextStyles.cardTitle.copyWith(color: c.textPrimary),
            ),
          ),
          const SizedBox(height: AppSpacing.inner),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final (i, (label, count, id)) in stats.indexed) ...[
                if (i > 0) const SizedBox(width: AppSpacing.s),
                Expanded(
                  child: _Stat(
                    key: ValueKey('digest-stat-$id'),
                    label: label,
                    count: count,
                  ),
                ),
              ],
            ],
          ),
          if (digest.lines.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.group),
            for (final (i, line)
                in digest.lines.take(digestLinesMax).indexed) ...[
              if (i > 0) const SizedBox(height: AppSpacing.xs),
              Text(
                line,
                key: ValueKey('digest-line-$i'),
                style: AppTextStyles.bodySmall.copyWith(color: c.textPrimary),
              ),
            ],
          ],
        ],
      ),
    );
  }
}

/// Tek sayı ve etiketi; sıfırsa soluk.
class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.count, super.key});

  final String label;
  final int count;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final l = AppLocalizations.of(context);
    final zero = count == 0;
    return Semantics(
      label: l.digestStatSemantics(label, count),
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$count',
            style: AppTextStyles.titleM.copyWith(
              color: zero ? c.textMuted : c.textPrimary,
            ),
          ),
          Text(
            label,
            maxLines: 2,
            style: AppTextStyles.label.copyWith(
              color: zero ? c.textMuted : c.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
