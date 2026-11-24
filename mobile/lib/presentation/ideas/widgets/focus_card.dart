import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:founder_os/domain/ideas/idea.dart';
import 'package:founder_os/l10n/app_localizations.dart';
import 'package:founder_os/presentation/brief/brief_providers.dart';
import 'package:founder_os/presentation/brief/brief_status_text.dart';
import 'package:founder_os/presentation/brief/import_flow.dart';
import 'package:founder_os/presentation/common/app_buttons.dart';
import 'package:founder_os/presentation/common/importance_dots.dart';
import 'package:founder_os/presentation/common/status_tag.dart';
import 'package:founder_os/presentation/theme/app_colors.dart';
import 'package:founder_os/presentation/theme/app_metrics.dart';
import 'package:founder_os/presentation/theme/app_text_styles.dart';

/// Araştırmadaki fikrin odak kartı (A1): etiket, önem, başlık, dosya durumu
/// satırı; solda "Ajana ver" (dosya gelmiş ya da kabul edilmişse "İncele"),
/// sağda "Karar ver".
class FocusCard extends ConsumerStatefulWidget {
  const FocusCard({
    required this.idea,
    required this.onTap,
    required this.onDecide,
    super.key,
  });

  final Idea idea;

  /// Kart ve "İncele": fikrin detayını açar.
  final VoidCallback onTap;
  final VoidCallback onDecide;

  @override
  ConsumerState<FocusCard> createState() => _FocusCardState();
}

class _FocusCardState extends ConsumerState<FocusCard> {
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
    final c = AppColors.of(context);
    final l = AppLocalizations.of(context);
    final idea = widget.idea;
    final radius = BorderRadius.circular(AppRadius.card);
    // Okuma hatasında da kart çalışır: dosya yok sayılır, detay hatayı gösterir.
    final phase = briefPhase(ref.watch(currentBriefProvider(idea.id)).value);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: AppShadows.focusCard,
      ),
      child: Material(
        color: c.bgCard,
        borderRadius: radius,
        child: InkWell(
          onTap: widget.onTap,
          borderRadius: radius,
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.cardPadding),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    StatusTag(
                      label: l.statusResearching,
                      tone: StatusTone.research,
                    ),
                    const Spacer(),
                    ImportanceDots(idea.importance),
                  ],
                ),
                const SizedBox(height: AppSpacing.inner),
                Text(
                  idea.title,
                  style: AppTextStyles.focusTitle.copyWith(
                    color: c.textPrimary,
                  ),
                ),
                const SizedBox(height: AppSpacing.s),
                Row(
                  children: [
                    Icon(
                      LucideIcons.file_text,
                      size: AppIconSize.s,
                      color: c.textSecondary,
                    ),
                    const SizedBox(width: AppSpacing.s),
                    Expanded(
                      child: Text(
                        briefStatusLine(l, phase),
                        style: AppTextStyles.bodySmall.copyWith(
                          color: c.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.m),
                Row(
                  children: [
                    Expanded(
                      child: phase.needsAgent
                          ? PrimaryButton(
                              label: l.handToAgent,
                              icon: LucideIcons.sparkles,
                              onPressed: _busy ? null : _handToAgent,
                            )
                          : PrimaryButton(
                              label: l.review,
                              onPressed: widget.onTap,
                            ),
                    ),
                    const SizedBox(width: AppSpacing.inner),
                    Expanded(
                      child: SecondaryButton(
                        label: l.decide,
                        onPressed: widget.onDecide,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
