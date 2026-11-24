import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:founder_os/l10n/app_localizations.dart';
import 'package:founder_os/presentation/common/info_row.dart';
import 'package:founder_os/presentation/common/status_tag.dart';
import 'package:founder_os/presentation/theme/app_metrics.dart';

/// M1'de henüz yapılmamış sekme: tek cümlelik bilgi satırı.
class NotReadyScreen extends StatelessWidget {
  const NotReadyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.screen),
        child: Align(
          alignment: Alignment.topCenter,
          child: InfoRow(
            icon: LucideIcons.info,
            text: AppLocalizations.of(context).notReady,
            tone: StatusTone.neutral,
          ),
        ),
      ),
    );
  }
}
