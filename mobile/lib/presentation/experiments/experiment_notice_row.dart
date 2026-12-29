import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:founder_os/l10n/app_localizations.dart';
import 'package:founder_os/presentation/common/info_row.dart';
import 'package:founder_os/presentation/experiments/experiment_providers.dart';
import 'package:founder_os/presentation/experiments/experiment_text.dart';
import 'package:founder_os/presentation/theme/app_metrics.dart';

/// V1-DENEY-3c · "Projeye dönüştür"ün üstündeki tek satırlık deney uyarısı.
/// Yalnız bilgi verir: dokunulmaz, düğmeyi kapatmaz. Yüklenirken satır da
/// altındaki boşluk da yoktur.
class ExperimentNoticeRow extends ConsumerWidget {
  const ExperimentNoticeRow({required this.ideaId, super.key});

  final String ideaId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final async = ref.watch(experimentNoticeProvider(ideaId));
    final notice = async.value;
    if (!async.hasError && notice == null) return const SizedBox.shrink();
    final (text, tone) = async.hasError || notice == null
        ? experimentNoticeLoadFailed(l)
        : experimentNoticeText(l, notice);
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.s),
      child: InfoRow(icon: LucideIcons.flask_conical, text: text, tone: tone),
    );
  }
}
