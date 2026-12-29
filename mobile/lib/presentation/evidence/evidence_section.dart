import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:founder_os/domain/brief/source_url.dart';
import 'package:founder_os/domain/evidence/evidence.dart';
import 'package:founder_os/l10n/app_localizations.dart';
import 'package:founder_os/presentation/common/action_error.dart';
import 'package:founder_os/presentation/common/app_buttons.dart';
import 'package:founder_os/presentation/common/format.dart';
import 'package:founder_os/presentation/common/load_failure.dart';
import 'package:founder_os/presentation/common/status_tag.dart';
import 'package:founder_os/presentation/evidence/evidence_providers.dart';
import 'package:founder_os/presentation/evidence/evidence_sheet.dart';
import 'package:founder_os/presentation/theme/app_colors.dart';
import 'package:founder_os/presentation/theme/app_metrics.dart';
import 'package:founder_os/presentation/theme/app_text_styles.dart';

/// Yön etiketi: metinli, renk tek başına anlam taşımaz.
(String, StatusTone) evidencePolarityTag(AppLocalizations l, Polarity p) =>
    switch (p) {
      Polarity.supports => (l.evidenceSupports, StatusTone.go),
      Polarity.contradicts => (l.evidenceContradicts, StatusTone.noGo),
    };

/// Kaynağın görünen metni: tam adresse yalnız alan adı, değilse olduğu gibi.
String evidenceSourceText(String sourceRef) => isFullHttpUrl(sourceRef)
    ? sourceLabel(sourceRef, fallback: sourceRef)
    : sourceRef;

/// ALPHA-A3 · Fikir ayrıntısındaki kanıt bölümü: özet, aktarım, liste.
class EvidenceSection extends ConsumerStatefulWidget {
  const EvidenceSection({required this.ideaId, super.key});

  final String ideaId;

  @override
  ConsumerState<EvidenceSection> createState() => _EvidenceSectionState();
}

class _EvidenceSectionState extends ConsumerState<EvidenceSection> {
  bool _importing = false;

  void _refresh() => ref
    ..invalidate(ideaEvidenceProvider(widget.ideaId))
    ..invalidate(evidenceImportableProvider(widget.ideaId));

  Future<void> _import() async {
    if (_importing) return;
    final l = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _importing = true);
    String text;
    try {
      final r = await ref
          .read(evidenceRepositoryProvider)
          .importFromBrief(widget.ideaId);
      text = l.evidenceImported(r.added, r.skipped);
    } on Object catch (e) {
      if (kDebugMode) debugPrint('evidence-import: $e');
      text = switch (mapActionError(e, code: 'evidence-import')) {
        StaleIssue() => l.staleIdea,
        _ => l.unexpectedError('evidence-import'),
      };
    } finally {
      if (mounted) setState(() => _importing = false);
    }
    messenger.showSnackBar(SnackBar(content: Text(text)));
  }

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final l = AppLocalizations.of(context);
    final async = ref.watch(ideaEvidenceProvider(widget.ideaId));
    final importable =
        ref.watch(evidenceImportableProvider(widget.ideaId)).value ?? false;

    final Widget body;
    if (async is AsyncError<List<Evidence>>) {
      body = LoadFailure(
        error: async.error,
        code: 'evidence-load',
        onRefresh: _refresh,
      );
    } else if (async.value case final list?) {
      final summary = summarize(list);
      body = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l.evidenceSummary(
              summary.supports,
              summary.contradicts,
              summary.score,
            ),
            style: AppTextStyles.bodySmall.copyWith(color: c.textSecondary),
          ),
          if (importable) ...[
            const SizedBox(height: AppSpacing.inner),
            SecondaryButton(
              key: const ValueKey('evidence-import'),
              label: l.evidenceImport,
              icon: LucideIcons.download,
              onPressed: _importing ? null : _import,
            ),
          ],
          const SizedBox(height: AppSpacing.inner),
          if (list.isEmpty)
            Text(
              l.evidenceEmpty,
              style: AppTextStyles.body.copyWith(color: c.textSecondary),
            )
          else
            for (final (i, e) in list.reversed.indexed) ...[
              if (i > 0)
                Padding(
                  padding: const EdgeInsets.symmetric(
                    vertical: AppSpacing.inner,
                  ),
                  child: Divider(height: 1, thickness: 1, color: c.line),
                ),
              EvidenceRow(evidence: e),
            ],
        ],
      );
    } else {
      body = const Center(
        child: Padding(
          padding: EdgeInsets.all(AppSpacing.s),
          child: CircularProgressIndicator(),
        ),
      );
    }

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
            Row(
              children: [
                Expanded(
                  child: Text(
                    l.evidenceTitle,
                    style: AppTextStyles.cardTitle.copyWith(
                      color: c.textPrimary,
                    ),
                  ),
                ),
                TextButton.icon(
                  key: const ValueKey('evidence-add'),
                  onPressed: () => showEvidenceSheet(context, widget.ideaId),
                  style: TextButton.styleFrom(
                    minimumSize: const Size(
                      AppSpacing.minTouch,
                      AppSpacing.minTouch,
                    ),
                    foregroundColor: c.accentStrong,
                    textStyle: AppTextStyles.button,
                  ),
                  icon: const Icon(LucideIcons.plus, size: AppIconSize.m),
                  label: Text(l.evidenceAdd),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xs),
            body,
          ],
        ),
      ),
    );
  }
}

/// Bir kanıtın satırı: yön, güç ve gün; altında iddia ve kaynak.
class EvidenceRow extends StatelessWidget {
  const EvidenceRow({required this.evidence, super.key});

  final Evidence evidence;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final l = AppLocalizations.of(context);
    final (label, tone) = evidencePolarityTag(l, evidence.polarity);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            StatusTag(label: label, tone: tone, small: true),
            const SizedBox(width: AppSpacing.s),
            Expanded(
              child: Text(
                l.evidenceMeta(
                  l.evidenceStrength(evidence.strength.json),
                  utcDate(evidence.observedAt),
                ),
                style: AppTextStyles.label.copyWith(color: c.textSecondary),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.s),
        Text(
          evidence.claim,
          style: AppTextStyles.body.copyWith(color: c.textPrimary),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          evidenceSourceText(evidence.sourceRef),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: AppTextStyles.bodySmall.copyWith(color: c.textSecondary),
        ),
      ],
    );
  }
}
