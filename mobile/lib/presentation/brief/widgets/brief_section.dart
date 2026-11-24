import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:founder_os/domain/brief/research_brief.dart';
import 'package:founder_os/l10n/app_localizations.dart';
import 'package:founder_os/presentation/brief/widgets/source_chip.dart';
import 'package:founder_os/presentation/common/status_tag.dart';
import 'package:founder_os/presentation/theme/app_colors.dart';
import 'package:founder_os/presentation/theme/app_metrics.dart';
import 'package:founder_os/presentation/theme/app_text_styles.dart';

/// Ajanın kararı (`BriefVerdict`) için arayüz adı; karar etiketleriyle aynı.
String briefVerdictLabel(AppLocalizations l, BriefVerdict v) => switch (v) {
  BriefVerdict.go => l.statusGo,
  BriefVerdict.noGo => l.statusNoGo,
  BriefVerdict.park => l.statusParked,
};

/// Dosyadaki farklı kaynak adresi sayısı (A7 "… kaynak").
int briefSourceCount(ResearchBrief b) => {
  for (final x in b.demandSignals) x.sourceUrl,
  for (final x in b.trends) x.sourceUrl,
  for (final x in b.competitors) x.sourceUrl,
  for (final x in b.complaints) x.sourceUrl,
  for (final x in b.regulatory) x.sourceUrl,
}.length;

/// Bölüm başlığı (soluk) ve varsa sayaç rozeti.
class BriefLabel extends StatelessWidget {
  const BriefLabel(this.text, {this.count, super.key});

  final String text;
  final int? count;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final count = this.count;
    return Row(
      children: [
        Flexible(
          child: Text(
            text,
            style: AppTextStyles.bodySmall.copyWith(color: c.textMuted),
          ),
        ),
        if (count != null) ...[
          const SizedBox(width: AppSpacing.s),
          CountBadge(count),
        ],
      ],
    );
  }
}

/// Bölüm sayacı: havuz tonunda yuvarlak rozet.
class CountBadge extends StatelessWidget {
  const CountBadge(this.count, {super.key});

  final int count;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Semantics(
      label: AppLocalizations.of(context).briefCount(count),
      excludeSemantics: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: c.statusPoolBg,
          borderRadius: BorderRadius.circular(AppRadius.pill),
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minWidth: AppBrief.badge),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.s,
              vertical: AppSpacing.xs,
            ),
            child: Text(
              '$count',
              textAlign: TextAlign.center,
              style: AppTextStyles.label.copyWith(color: c.statusPoolFg),
            ),
          ),
        ),
      ),
    );
  }
}

/// A8 bölüm kartı: başlık (sayaçlı), içerik; içerik yoksa "Kayıt yok.".
class BriefSection extends StatelessWidget {
  const BriefSection({
    required this.title,
    required this.children,
    this.count,
    this.footer,
    super.key,
  });

  final String title;

  /// Liste bölümlerinde kayıt sayısı; boşsa rozet çizilmez.
  final int? count;
  final List<Widget> children;

  /// Kayıtlardan sonra (boş bölümde de) gösterilen not.
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final l = AppLocalizations.of(context);
    final count = this.count;
    final footer = this.footer;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: c.bgCard,
        borderRadius: BorderRadius.circular(AppRadius.card),
        boxShadow: AppShadows.card,
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.cardPadding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            BriefLabel(
              title,
              count: count == null || count == 0 ? null : count,
            ),
            const SizedBox(height: AppSpacing.titleGap),
            if (children.isEmpty)
              Text(
                l.briefEmpty,
                style: AppTextStyles.bodySmall.copyWith(color: c.textSecondary),
              )
            else
              ...children,
            if (footer != null) ...[
              const SizedBox(height: AppSpacing.inner),
              footer,
            ],
          ],
        ),
      ),
    );
  }
}

/// Bölüm içi kayıtları ayraçla ayırır.
List<Widget> separated(BuildContext context, List<Widget> items) {
  final c = AppColors.of(context);
  return [
    for (final (i, item) in items.indexed) ...[
      if (i > 0)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.inner),
          child: Divider(height: 1, thickness: 1, color: c.line),
        ),
      item,
    ],
  ];
}

/// Bir kayıt: başlık, sağda isteğe bağlı etiket, alt satırlar ve kaynak çipi.
class BriefItem extends StatelessWidget {
  const BriefItem({
    required this.title,
    this.tag,
    this.lines = const [],
    this.sourceUrl,
    this.accessedAt,
    super.key,
  });

  final String title;
  final Widget? tag;
  final List<String> lines;
  final String? sourceUrl;

  /// Kaynağın erişim tarihi; çipin yanında "erişim …" (KAPSAM A8).
  final String? accessedAt;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final tag = this.tag;
    final sourceUrl = this.sourceUrl;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Text(
                title,
                style: AppTextStyles.cardTitle.copyWith(color: c.textPrimary),
              ),
            ),
            if (tag != null) ...[const SizedBox(width: AppSpacing.s), tag],
          ],
        ),
        for (final line in lines) ...[
          const SizedBox(height: AppSpacing.xs),
          Text(
            line,
            style: AppTextStyles.bodySmall.copyWith(color: c.textSecondary),
          ),
        ],
        if (sourceUrl != null)
          Row(
            children: [
              Flexible(child: SourceChip(sourceUrl)),
              if (accessedAt case final at? when at.trim().isNotEmpty) ...[
                const SizedBox(width: AppSpacing.s),
                Text(
                  AppLocalizations.of(context).briefAccessed(at.trim()),
                  style: AppTextStyles.label.copyWith(
                    color: c.textMuted,
                    fontWeight: FontWeight.w400,
                  ),
                ),
              ],
            ],
          ),
      ],
    );
  }
}

/// Kısa başlıklı alt alan (Sorun: Kim, Acı, Bugünkü çözümler).
class BriefField extends StatelessWidget {
  const BriefField({required this.label, required this.value, super.key});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final l = AppLocalizations.of(context);
    final text = value.trim();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: AppTextStyles.label.copyWith(color: c.textPrimary)),
        const SizedBox(height: AppSpacing.xs),
        Text(
          text.isEmpty ? l.briefEmpty : text,
          style: AppTextStyles.bodySmall.copyWith(color: c.textSecondary),
        ),
      ],
    );
  }
}

/// Madde işaretli liste (riskler, açık sorular, arama kaydı).
List<Widget> bullets(BuildContext context, List<String> items) {
  final c = AppColors.of(context);
  return [
    for (final (i, item) in items.indexed) ...[
      if (i > 0) const SizedBox(height: AppSpacing.inner),
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ExcludeSemantics(
            child: Padding(
              padding: const EdgeInsets.only(top: AppBrief.bulletTop),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: c.textSecondary,
                  shape: BoxShape.circle,
                ),
                child: const SizedBox.square(dimension: AppDot.bullet),
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.s),
          Expanded(
            child: Text(
              item,
              style: AppTextStyles.bodySmall.copyWith(color: c.textPrimary),
            ),
          ),
        ],
      ),
    ],
  ];
}

/// Talep sinyali gücü: güçlü go, orta bekleme, zayıf ret tonunda.
StatusTone strengthTone(Strength s) => switch (s) {
  Strength.strong => StatusTone.go,
  Strength.medium => StatusTone.hold,
  Strength.weak => StatusTone.noGo,
};

/// Ajanın önerisi: dosyanın sonunda, nötr kutu (TASARIM "Ajanın önerisi
/// karar vermez"). [details] A7'de sayılar, A8'de gerekçe; [confidence]
/// yalnız A8'de.
class RecommendationBox extends StatelessWidget {
  const RecommendationBox({
    required this.verdict,
    required this.details,
    this.confidence,
    this.large = false,
    super.key,
  });

  final BriefVerdict verdict;
  final String details;
  final Confidence? confidence;

  /// A8: büyük başlık ve kart iç boşluğu.
  final bool large;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final l = AppLocalizations.of(context);
    final confidence = this.confidence;
    final title = Text(
      l.briefAgentVerdict(briefVerdictLabel(l, verdict)),
      style: (large ? AppTextStyles.titleM : AppTextStyles.cardTitle).copyWith(
        color: c.textPrimary,
      ),
    );
    return DecoratedBox(
      decoration: BoxDecoration(
        color: c.bgField,
        borderRadius: BorderRadius.circular(
          large ? AppRadius.card : AppRadius.listCard,
        ),
      ),
      child: Padding(
        padding: EdgeInsets.all(
          large ? AppSpacing.cardPadding : AppSpacing.listCardPadding,
        ),
        child: large
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Icon(
                        LucideIcons.circle_check,
                        size: AppIconSize.l,
                        color: c.textPrimary,
                      ),
                      const SizedBox(width: AppSpacing.s),
                      Expanded(child: title),
                      if (confidence != null) ...[
                        const SizedBox(width: AppSpacing.s),
                        _CardPill(l.briefConfidence(confidence.json)),
                      ],
                    ],
                  ),
                  const SizedBox(height: AppSpacing.s),
                  Text(
                    details,
                    style: AppTextStyles.bodySmall.copyWith(
                      color: c.textSecondary,
                    ),
                  ),
                ],
              )
            : Row(
                children: [
                  Icon(
                    LucideIcons.circle_check,
                    size: AppIconSize.l,
                    color: c.textPrimary,
                  ),
                  const SizedBox(width: AppSpacing.inner),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        title,
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          details,
                          style: AppTextStyles.label.copyWith(
                            color: c.textSecondary,
                            fontWeight: FontWeight.w400,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

/// Nötr kutu üstünde beyaz etiket ("Güven: orta").
class _CardPill extends StatelessWidget {
  const _CardPill(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: c.bgCard,
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.s,
          vertical: AppSpacing.xs,
        ),
        child: Text(
          label,
          style: AppTextStyles.chip.copyWith(color: c.textSecondary),
        ),
      ),
    );
  }
}
