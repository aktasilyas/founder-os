import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:founder_os/domain/ideas/idea_status.dart';
import 'package:founder_os/l10n/app_localizations.dart';
import 'package:founder_os/presentation/common/status_tag.dart';
import 'package:founder_os/presentation/theme/app_colors.dart';
import 'package:founder_os/presentation/theme/app_metrics.dart';
import 'package:founder_os/presentation/theme/app_text_styles.dart';

/// Karar tonu: Go -> go, No-go -> ret, Park -> bekleme.
StatusTone verdictTone(Verdict v) => switch (v) {
  Verdict.go => StatusTone.go,
  Verdict.noGo => StatusTone.noGo,
  Verdict.parked => StatusTone.hold,
};

String verdictLabel(AppLocalizations l, Verdict v) => switch (v) {
  Verdict.go => l.statusGo,
  Verdict.noGo => l.statusNoGo,
  Verdict.parked => l.statusParked,
};

IconData _icon(Verdict v) => switch (v) {
  Verdict.go => LucideIcons.circle_check,
  Verdict.noGo => LucideIcons.circle_x,
  Verdict.parked => LucideIcons.circle_pause,
};

/// A9 karar seçenekleri: Go, No-go, Park. `goEnabled` yanlışsa Go pasif.
class VerdictSelector extends StatelessWidget {
  const VerdictSelector({
    required this.value,
    required this.goEnabled,
    required this.onChanged,
    super.key,
  });

  final Verdict? value;
  final bool goEnabled;
  final ValueChanged<Verdict> onChanged;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Row(
      children: [
        for (final v in Verdict.values) ...[
          if (v != Verdict.go) const SizedBox(width: AppSpacing.s),
          Expanded(
            child: _Option(
              key: ValueKey('verdict-${v.name}'),
              verdict: v,
              label: verdictLabel(l, v),
              selected: v == value,
              enabled: v != Verdict.go || goEnabled,
              onTap: () => onChanged(v),
            ),
          ),
        ],
      ],
    );
  }
}

class _Option extends StatelessWidget {
  const _Option({
    required this.verdict,
    required this.label,
    required this.selected,
    required this.enabled,
    required this.onTap,
    super.key,
  });

  final Verdict verdict;
  final String label;
  final bool selected;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final (toneBg, toneFg) = toneColors(c, verdictTone(verdict));
    final radius = BorderRadius.circular(AppRadius.listCard);
    final Color bg;
    final Color fg;
    final Color border;
    if (!enabled) {
      (bg, fg, border) = (c.bgField, c.textMuted, c.bgField);
    } else if (selected) {
      (bg, fg, border) = (toneBg, toneFg, toneFg);
    } else {
      (bg, fg, border) = (c.bgCard, c.textSecondary, c.line);
    }
    return Semantics(
      button: true,
      selected: selected,
      enabled: enabled,
      child: Material(
        color: bg,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: BorderSide(color: border, width: selected ? 1.5 : 1),
        ),
        child: InkWell(
          onTap: enabled ? onTap : null,
          borderRadius: radius,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.m),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(_icon(verdict), size: 22, color: fg),
                const SizedBox(height: AppSpacing.s),
                Text(
                  label,
                  textAlign: TextAlign.center,
                  style: AppTextStyles.body.copyWith(color: fg),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
