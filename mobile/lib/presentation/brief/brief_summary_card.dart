import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:founder_os/domain/brief/brief_repository.dart';
import 'package:founder_os/domain/brief/research_brief.dart';
import 'package:founder_os/l10n/app_localizations.dart';
import 'package:founder_os/presentation/brief/brief_card.dart';
import 'package:founder_os/presentation/brief/widgets/brief_section.dart';
import 'package:founder_os/presentation/brief/widgets/source_chip.dart';
import 'package:founder_os/presentation/theme/app_colors.dart';
import 'package:founder_os/presentation/theme/app_metrics.dart';
import 'package:founder_os/presentation/theme/app_text_styles.dart';
import 'package:go_router/go_router.dart';

/// A7'de gösterilen en fazla rakip sayısı.
const _shownCompetitors = 3;

/// A8'in yolu; fikir kimliği kaydın satırından (`BriefRecord.ideaId`).
String briefRoute(BriefRecord record) => '/fikir/${record.ideaId}/dosya';

/// A7 · Fikir detayındaki dosya kartı (bekleyen ya da kabul edilmiş): özet,
/// ilk üç rakip, şikâyet ve arama kaydı satırları, en sonda nötr renkte
/// ajanın önerisi. Karta ya da satırlara dokunmak A8'i açar.
class BriefSummaryCard extends StatelessWidget {
  const BriefSummaryCard(this.record, {super.key});

  final BriefRecord record;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final l = AppLocalizations.of(context);
    final brief = record.brief;
    void open() => context.push(briefRoute(record));
    return BriefCardFrame(
      tag: briefTag(l, record.status),
      onTap: open,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          BriefLabel(l.briefSummary),
          const SizedBox(height: AppSpacing.xs),
          Text(
            brief.summary.trim().isEmpty ? l.briefEmpty : brief.summary.trim(),
            style: AppTextStyles.body.copyWith(color: c.textPrimary),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.inner),
            child: Divider(height: 1, thickness: 1, color: c.line),
          ),
          BriefLabel(
            l.briefCompetitors,
            count: brief.competitors.isEmpty ? null : brief.competitors.length,
          ),
          const SizedBox(height: AppSpacing.s),
          if (brief.competitors.isEmpty)
            Text(
              l.briefEmpty,
              style: AppTextStyles.bodySmall.copyWith(color: c.textSecondary),
            ),
          for (final competitor in brief.competitors.take(_shownCompetitors))
            _CompetitorRow(competitor),
          const SizedBox(height: AppSpacing.xs),
          _LinkRow(
            label: l.briefComplaintsRow(brief.complaints.length),
            onTap: open,
          ),
          _LinkRow(
            label: l.briefSearchLogRow(brief.searchLog.length),
            onTap: open,
          ),
          const SizedBox(height: AppSpacing.inner),
          RecommendationBox(
            verdict: brief.recommendation.verdict,
            details: l.briefTotals(
              brief.competitors.length,
              brief.complaints.length,
              briefSourceCount(brief),
            ),
          ),
        ],
      ),
    );
  }
}

/// Rakip: ad, altında fiyat (yoksa ilk boşluk), sağda kaynak çipi.
class _CompetitorRow extends StatelessWidget {
  const _CompetitorRow(this.competitor);

  final Competitor competitor;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final l = AppLocalizations.of(context);
    final pricing = competitor.pricing?.trim();
    final gap = competitor.gaps
        .map((g) => g.trim())
        .firstWhere((g) => g.isNotEmpty, orElse: () => '');
    final detail = pricing != null && pricing.isNotEmpty
        ? l.briefPricing(pricing)
        : gap.isNotEmpty
        ? l.briefGap(gap)
        : null;
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                competitor.name,
                style: AppTextStyles.cardTitle.copyWith(color: c.textPrimary),
              ),
              if (detail != null)
                Text(
                  detail,
                  style: AppTextStyles.label.copyWith(
                    color: c.textSecondary,
                    fontWeight: FontWeight.w400,
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(width: AppSpacing.s),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: AppBrief.chipMaxWidth),
          child: SourceChip(competitor.sourceUrl),
        ),
      ],
    );
  }
}

/// A8'i açan satır: metin ve sağda chevron, en az 48 birim yükseklik.
class _LinkRow extends StatelessWidget {
  const _LinkRow({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Semantics(
      button: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.field),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppSpacing.minTouch),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  style: AppTextStyles.button.copyWith(color: c.textPrimary),
                ),
              ),
              Icon(
                LucideIcons.chevron_right,
                size: AppIconSize.m,
                color: c.textSecondary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
