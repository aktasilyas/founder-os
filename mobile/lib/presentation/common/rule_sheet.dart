import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:founder_os/domain/ideas/violation.dart';
import 'package:founder_os/l10n/app_localizations.dart';
import 'package:founder_os/presentation/common/app_buttons.dart';
import 'package:founder_os/presentation/common/violation_text.dart';
import 'package:founder_os/presentation/theme/app_colors.dart';
import 'package:founder_os/presentation/theme/app_metrics.dart';
import 'package:founder_os/presentation/theme/app_motion.dart';
import 'package:founder_os/presentation/theme/app_text_styles.dart';

IconData _ruleIcon(Violation v) => switch (v) {
  K1Violation() => LucideIcons.lock,
  K2Violation() => LucideIcons.folder,
  K3Violation() => LucideIcons.file_text,
  K4Violation() => LucideIcons.hourglass,
  K5Violation() => LucideIcons.clock,
  EvidenceViolation() => LucideIcons.scale,
};

/// Kural sayfası. K1'de [onGoToResearching] "Fikre git", K3'te
/// [onBackToBrief] birincil "Araştırma dosyasına dön" olur (sayfayı kapatır,
/// sonra çağrılır). "Bekle" ya da kapatma `null`; gerekçe alanı açık gelir ve
/// "Gerekçeyle aş" gerekçe boşken pasiftir, doluyken kırpılmış gerekçeyi
/// döndürür.
Future<String?> showRuleSheet(
  BuildContext context, {
  required List<Violation> violations,
  String? researchingTitle,
  VoidCallback? onGoToResearching,
  VoidCallback? onBackToBrief,
  String? titleOverride,
  List<String> details = const [],
  String? cancelLabel,
}) {
  final l = AppLocalizations.of(context);
  return _showSheet(
    context,
    (sheetContext) => _GateSheet(
      header: [
        for (final v in violations)
          _RuleCard(
            violation: v,
            titleOverride: titleOverride,
            details: details,
            researchingTitle: v is K1Violation ? researchingTitle : null,
            onGoToResearching: v is K1Violation && onGoToResearching != null
                ? () {
                    Navigator.of(sheetContext).pop();
                    onGoToResearching();
                  }
                : null,
            onBackToBrief: v is K3Violation && onBackToBrief != null
                ? () {
                    Navigator.of(sheetContext).pop();
                    onBackToBrief();
                  }
                : null,
          ),
      ],
      reasonLabel: l.ruleReasonLabel,
      reasonHint: l.ruleReasonHint,
      note: l.ruleOverrideNote,
      cancelLabel: cancelLabel ?? l.ruleWait,
      confirmLabel: l.ruleOverride,
      startOpen: true,
      warning: true,
    ),
  );
}

/// Gerekçe alanı baştan açık alt sayfa (ör. "Havuza geri al").
Future<String?> showReasonSheet(
  BuildContext context, {
  required String title,
  required String body,
  required String reasonLabel,
  required String confirmLabel,
}) {
  final l = AppLocalizations.of(context);
  return _showSheet(
    context,
    (_) => _GateSheet(
      header: [
        Text(
          title,
          style: AppTextStyles.titleM.copyWith(
            color: AppColors.of(context).textPrimary,
          ),
        ),
        const SizedBox(height: AppSpacing.s),
        Text(
          body,
          style: AppTextStyles.body.copyWith(
            color: AppColors.of(context).textSecondary,
          ),
        ),
      ],
      reasonLabel: reasonLabel,
      reasonHint: null,
      note: null,
      cancelLabel: l.cancel,
      confirmLabel: confirmLabel,
      startOpen: true,
      warning: false,
    ),
  );
}

Future<String?> _showSheet(BuildContext context, WidgetBuilder builder) {
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: false,
    barrierColor: AppColors.of(context).scrim,
    builder: (sheetContext) => Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.viewInsetsOf(sheetContext).bottom,
      ),
      child: builder(sheetContext),
    ),
  );
}

class _RuleCard extends StatelessWidget {
  const _RuleCard({
    required this.violation,
    this.titleOverride,
    this.details = const [],
    this.researchingTitle,
    this.onGoToResearching,
    this.onBackToBrief,
  });

  final Violation violation;

  /// Köprünün kendi başlık iletisi (K3 sınırı); verilirse kural başlığının yerine geçer.
  final String? titleOverride;

  /// Başlık altında satır satır listelenen adlar (aktif projeler).
  final List<String> details;

  /// K1: araştırmadaki fikrin adı; verilirse kutuda gösterilir.
  final String? researchingTitle;

  /// K1: "Fikre git"; verilirse eylem düğmesi ve kutunun dokunuşu olur.
  final VoidCallback? onGoToResearching;

  /// K3: "Araştırma dosyasına dön"; verilirse birincil düğme olur.
  final VoidCallback? onBackToBrief;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final l = AppLocalizations.of(context);
    final related = researchingTitle;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.m),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              color: c.statusHoldBg,
              borderRadius: BorderRadius.circular(AppRadius.field),
            ),
            child: SizedBox.square(
              dimension: AppSpacing.minTouch,
              child: Icon(
                _ruleIcon(violation),
                color: c.statusHoldFg,
                size: 22,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.inner),
          Text(
            titleOverride ?? ruleTitle(l, violation),
            style: AppTextStyles.titleM.copyWith(color: c.textPrimary),
          ),
          // Köprü kendi iletisini verdiyse (titleOverride) kural gövdesi yok.
          if (titleOverride == null) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(
              ruleBody(l, violation),
              style: AppTextStyles.body.copyWith(color: c.textSecondary),
            ),
          ],
          if (details.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.s),
            for (final name in details)
              Padding(
                padding: const EdgeInsets.only(top: AppSpacing.xs),
                child: Text(
                  name,
                  style: AppTextStyles.cardTitle.copyWith(color: c.textPrimary),
                ),
              ),
          ],
          if (related != null) ...[
            const SizedBox(height: AppSpacing.inner),
            _RelatedBox(title: related, onTap: onGoToResearching),
          ],
          if (onGoToResearching != null) ...[
            const SizedBox(height: AppSpacing.s),
            SizedBox(
              width: double.infinity,
              child: PrimaryButton(
                label: l.ruleGoToIdea,
                onPressed: onGoToResearching,
              ),
            ),
          ],
          if (onBackToBrief != null) ...[
            const SizedBox(height: AppSpacing.inner),
            SizedBox(
              width: double.infinity,
              child: PrimaryButton(
                label: l.ruleBackToBrief,
                onPressed: onBackToBrief,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// K1'de ilgili öğe: başlık ve sağda chevron, kutu içinde (C2).
class _RelatedBox extends StatelessWidget {
  const _RelatedBox({required this.title, required this.onTap});

  final String title;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final radius = BorderRadius.circular(AppRadius.listCard);
    return Material(
      color: c.bgField,
      borderRadius: radius,
      child: InkWell(
        onTap: onTap,
        borderRadius: radius,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppSpacing.minTouch),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.m,
              vertical: AppSpacing.inner,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.cardTitle.copyWith(
                      color: c.textPrimary,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.s),
                Icon(LucideIcons.chevron_right, size: 18, color: c.textMuted),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _GateSheet extends StatefulWidget {
  const _GateSheet({
    required this.header,
    required this.reasonLabel,
    required this.reasonHint,
    required this.note,
    required this.cancelLabel,
    required this.confirmLabel,
    required this.startOpen,
    required this.warning,
  });

  final List<Widget> header;
  final String reasonLabel;
  final String? reasonHint;
  final String? note;
  final String cancelLabel;
  final String confirmLabel;
  final bool startOpen;
  final bool warning;

  @override
  State<_GateSheet> createState() => _GateSheetState();
}

class _GateSheetState extends State<_GateSheet> {
  final _controller = TextEditingController();
  late bool _open = widget.startOpen;

  @override
  void initState() {
    super.initState();
    _controller.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  String get _reason => _controller.text.trim();

  void _confirm() {
    if (!_open) {
      setState(() => _open = true);
      return;
    }
    if (_reason.isEmpty) return;
    Navigator.of(context).pop(_reason);
  }

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final canConfirm = !_open || _reason.isNotEmpty;
    final confirmPressed = canConfirm ? _confirm : null;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.screen,
        AppSpacing.inner,
        AppSpacing.screen,
        AppSpacing.screen,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: c.line,
                borderRadius: BorderRadius.circular(AppRadius.pill),
              ),
              child: const SizedBox(width: 36, height: AppSpacing.xs),
            ),
          ),
          const SizedBox(height: AppSpacing.m),
          ...widget.header,
          AnimatedSize(
            duration: AppMotion.of(context),
            curve: AppMotion.curve,
            alignment: Alignment.topCenter,
            child: _open
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const SizedBox(height: AppSpacing.s),
                      Text(
                        widget.reasonLabel,
                        style: AppTextStyles.cardTitle.copyWith(
                          color: c.textPrimary,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.s),
                      TextField(
                        controller: _controller,
                        autofocus: true,
                        minLines: 3,
                        maxLines: 6,
                        textCapitalization: TextCapitalization.sentences,
                        style: AppTextStyles.body.copyWith(
                          color: c.textPrimary,
                        ),
                        decoration: InputDecoration(
                          hintText: widget.reasonHint,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(
                              AppRadius.listCard,
                            ),
                            borderSide: BorderSide.none,
                          ),
                        ),
                      ),
                      if (widget.note != null) ...[
                        const SizedBox(height: AppSpacing.s),
                        Row(
                          children: [
                            Icon(
                              LucideIcons.file_text,
                              size: 14,
                              color: c.textMuted,
                            ),
                            const SizedBox(width: AppSpacing.s),
                            Expanded(
                              child: Text(
                                widget.note!,
                                style: AppTextStyles.label.copyWith(
                                  color: c.textMuted,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  )
                : const SizedBox(width: double.infinity),
          ),
          const SizedBox(height: AppSpacing.l),
          Row(
            children: [
              Expanded(
                child: SecondaryButton(
                  label: widget.cancelLabel,
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ),
              const SizedBox(width: AppSpacing.inner),
              Expanded(
                child: SecondaryButton(
                  label: widget.confirmLabel,
                  warning: widget.warning,
                  onPressed: confirmPressed,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
