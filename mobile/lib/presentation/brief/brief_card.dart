import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:founder_os/domain/brief/brief_repository.dart';
import 'package:founder_os/domain/ideas/idea.dart';
import 'package:founder_os/l10n/app_localizations.dart';
import 'package:founder_os/presentation/brief/brief_providers.dart';
import 'package:founder_os/presentation/brief/brief_status_text.dart';
import 'package:founder_os/presentation/brief/brief_summary_card.dart';
import 'package:founder_os/presentation/brief/import_flow.dart';
import 'package:founder_os/presentation/brief/import_sheet.dart';
import 'package:founder_os/presentation/common/app_buttons.dart';
import 'package:founder_os/presentation/common/info_row.dart';
import 'package:founder_os/presentation/common/load_failure.dart';
import 'package:founder_os/presentation/common/status_tag.dart';
import 'package:founder_os/presentation/theme/app_colors.dart';
import 'package:founder_os/presentation/theme/app_metrics.dart';
import 'package:founder_os/presentation/theme/app_text_styles.dart';

/// Araştırmadaki fikrin detayında dosya bölümü: dosya yoksa ya da
/// reddedildiyse A5 adımlar kartı, bekleyen ya da kabul edilmişse A7 dosya
/// kartı.
class ResearchBriefSection extends ConsumerStatefulWidget {
  const ResearchBriefSection({required this.idea, super.key});

  final Idea idea;

  @override
  ConsumerState<ResearchBriefSection> createState() =>
      _ResearchBriefSectionState();
}

class _ResearchBriefSectionState extends ConsumerState<ResearchBriefSection> {
  /// "Ajana ver" sürerken düğme pasif (çift dokunma iki paylaşım açmasın).
  bool _busy = false;

  Future<void> _handToAgent() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await handToAgent(context, ref, widget.idea);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(currentBriefProvider(widget.idea.id));
    if (async is AsyncError<BriefRecord?>) {
      return LoadFailure(
        error: async.error,
        code: 'brief-load',
        onRefresh: () => ref.invalidate(currentBriefProvider(widget.idea.id)),
      );
    }
    // İlk değer gelene dek boş: adımlar kartı bir an görünüp kaybolmasın.
    if (!async.hasValue) return const SizedBox(width: double.infinity);
    final record = async.value;
    final phase = briefPhase(record);
    if (phase.needsAgent) {
      return BriefStepsCard(
        rejectReason: phase == BriefPhase.rejected
            ? record?.rejectReason
            : null,
        rejected: phase == BriefPhase.rejected,
        onHandToAgent: _busy ? null : _handToAgent,
        onImport: () => showImportSheet(context),
      );
    }
    // Bekleyen ya da kabul edilmiş: kayıt vardır (A7).
    return BriefSummaryCard(record!);
  }
}

/// A5 · Üç adımlı rehber: ajana ver, ajan araştırsın, içe aktar. Altında
/// "Ajan yalnızca öneri yazar; karar sende." notu. Reddedilmiş dosyada etiket
/// "Reddedildi" ve kartın üstünde ret gerekçesi.
class BriefStepsCard extends StatelessWidget {
  const BriefStepsCard({
    required this.rejected,
    required this.rejectReason,
    required this.onHandToAgent,
    required this.onImport,
    super.key,
  });

  final bool rejected;
  final String? rejectReason;
  final VoidCallback? onHandToAgent;
  final VoidCallback onImport;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final l = AppLocalizations.of(context);
    final reason = rejectReason?.trim();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (reason != null && reason.isNotEmpty) ...[
          InfoRow(
            icon: LucideIcons.circle_x,
            text: l.briefRejectedWith(reason),
            tone: StatusTone.noGo,
          ),
          const SizedBox(height: AppSpacing.inner),
        ],
        BriefCardFrame(
          tag: rejected
              ? StatusTag(
                  label: l.briefTagRejected,
                  tone: StatusTone.noGo,
                  small: true,
                )
              : StatusTag(
                  label: l.briefTagWaiting,
                  tone: StatusTone.hold,
                  small: true,
                ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _Step(
                number: 1,
                title: l.briefStep1Title,
                body: rejected ? l.briefStep1Rejected : l.briefStep1Body,
                action: PrimaryButton(
                  label: l.handToAgent,
                  icon: LucideIcons.sparkle,
                  onPressed: onHandToAgent,
                ),
              ),
              const SizedBox(height: AppSpacing.l),
              _Step(
                number: 2,
                title: l.briefStep2Title,
                body: l.briefStep2Body,
              ),
              const SizedBox(height: AppSpacing.l),
              _Step(
                number: 3,
                title: l.briefStep3Title,
                body: l.briefStep3Body,
                action: SecondaryButton(
                  label: l.importAction,
                  onPressed: onImport,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.m),
        Row(
          children: [
            Icon(LucideIcons.sparkle, size: AppIconSize.s, color: c.textMuted),
            const SizedBox(width: AppSpacing.s),
            Expanded(
              child: Text(
                l.briefAgentNote,
                style: AppTextStyles.label.copyWith(
                  color: c.textMuted,
                  fontWeight: FontWeight.w400,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// Dosya kartının durum etiketi: bekleyen dosyada "Ajan önerisi" (ışıltılı),
/// kabul edilmişte "Kabul edildi".
Widget briefTag(AppLocalizations l, BriefStatus status) =>
    status == BriefStatus.accepted
    ? StatusTag(label: l.briefTagAccepted, tone: StatusTone.go, small: true)
    : StatusTag(
        label: l.briefTagSuggested,
        tone: StatusTone.research,
        small: true,
        icon: LucideIcons.sparkle,
      );

/// Dosya kartı çerçevesi (A5, A7): simge, "Araştırma dosyası" başlığı, sağda
/// etiket.
class BriefCardFrame extends StatelessWidget {
  const BriefCardFrame({required this.tag, this.child, this.onTap, super.key});

  final Widget tag;
  final Widget? child;

  /// Verilirse kartın tamamı dokunulabilir (A7: A8'i açar).
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final l = AppLocalizations.of(context);
    final child = this.child;
    final radius = BorderRadius.circular(AppRadius.card);
    return DecoratedBox(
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
            padding: const EdgeInsets.all(AppSpacing.cardPadding),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Icon(
                      LucideIcons.file_text,
                      size: AppIconSize.m,
                      color: c.textPrimary,
                    ),
                    const SizedBox(width: AppSpacing.s),
                    Expanded(
                      child: Text(
                        l.briefCardTitle,
                        style: AppTextStyles.cardTitle.copyWith(
                          color: c.textPrimary,
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.s),
                    tag,
                  ],
                ),
                if (child != null) ...[
                  const SizedBox(height: AppSpacing.section),
                  child,
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Numaralı adım: solda numara dairesi, sağda başlık, açıklama ve varsa düğme.
class _Step extends StatelessWidget {
  const _Step({
    required this.number,
    required this.title,
    required this.body,
    this.action,
  });

  final int number;
  final String title;
  final String body;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final action = this.action;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ExcludeSemantics(
          child: Container(
            width: AppStep.number,
            height: AppStep.number,
            alignment: Alignment.center,
            // Yalnız ilk adım (kullanıcının şimdiki işi) vurgulu; diğerleri
            // nötr (Figma A5).
            decoration: BoxDecoration(
              color: number == 1 ? c.statusResearchBg : c.bgField,
              shape: BoxShape.circle,
            ),
            child: Text(
              '$number',
              style: AppTextStyles.label.copyWith(
                color: number == 1 ? c.statusResearchFg : c.textSecondary,
              ),
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.inner),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: AppTextStyles.cardTitle.copyWith(color: c.textPrimary),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                body,
                style: AppTextStyles.bodySmall.copyWith(color: c.textSecondary),
              ),
              if (action != null) ...[
                const SizedBox(height: AppSpacing.inner),
                ConstrainedBox(
                  constraints: const BoxConstraints(
                    minWidth: AppStep.actionMinWidth,
                  ),
                  child: action,
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
