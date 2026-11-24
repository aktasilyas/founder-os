import 'package:flutter/material.dart';
import 'package:founder_os/domain/ideas/idea_status.dart';
import 'package:founder_os/l10n/app_localizations.dart';
import 'package:founder_os/presentation/theme/app_colors.dart';
import 'package:founder_os/presentation/theme/app_metrics.dart';

/// Önem anahtarı (`low`, `medium`, `high`); ARB `select` biçimleri için.
String importanceKey(Importance i) => switch (i) {
  Importance.low => 'low',
  Importance.medium => 'medium',
  Importance.high => 'high',
};

/// Üç nokta: dolu `textPrimary`, boş `line`. Ekran okuyucu "Önem: yüksek" okur.
class ImportanceDots extends StatelessWidget {
  const ImportanceDots(this.importance, {super.key});

  final Importance importance;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final l = AppLocalizations.of(context);
    return Semantics(
      label: l.importanceSemantics(importanceKey(importance)),
      child: ExcludeSemantics(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 1; i <= 3; i++) ...[
              if (i > 1) const SizedBox(width: AppSpacing.xs),
              Container(
                width: AppSpacing.s + 1,
                height: AppSpacing.s + 1,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: i <= importance.value ? c.textPrimary : c.line,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
