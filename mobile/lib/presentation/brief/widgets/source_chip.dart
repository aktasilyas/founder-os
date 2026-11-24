import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:founder_os/domain/brief/source_url.dart';
import 'package:founder_os/l10n/app_localizations.dart';
import 'package:founder_os/presentation/brief/agent_bridge.dart';
import 'package:founder_os/presentation/brief/import_flow.dart';
import 'package:founder_os/presentation/theme/app_colors.dart';
import 'package:founder_os/presentation/theme/app_metrics.dart';
import 'package:founder_os/presentation/theme/app_text_styles.dart';

/// Kaynak alan adı çipi (A7, A8). Yalnız tam http(s) adres (`isFullHttpUrl`)
/// bağlantı olur: dokununca dış tarayıcıda açılır, uzun basınca adres
/// panoya kopyalanır. Diğer her değer dokunulamayan düz metindir. Ekran
/// okuyucu tam adresi okur.
class SourceChip extends ConsumerWidget {
  const SourceChip(this.url, {super.key});

  final String url;

  Future<void> _open(BuildContext context, WidgetRef ref) async {
    final l = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    bool opened;
    try {
      opened = await ref.read(agentBridgeProvider).openExternal(Uri.parse(url));
    } on Object catch (e) {
      debugPrint('source-open: $e');
      opened = false;
    }
    if (!opened) showNotice(messenger, l.sourceOpenFailed);
  }

  Future<void> _copy(BuildContext context, WidgetRef ref) async {
    final l = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref.read(agentBridgeProvider).copyText(url);
    } on Object catch (e) {
      debugPrint('source-copy: $e');
      showNotice(messenger, l.unexpectedError('source-copy'));
      return;
    }
    showNotice(messenger, l.sourceCopied);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = AppColors.of(context);
    if (!isFullHttpUrl(url)) {
      return Semantics(
        label: url,
        excludeSemantics: true,
        child: Text(
          url,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTextStyles.label.copyWith(
            color: c.textMuted,
            fontWeight: FontWeight.w400,
          ),
        ),
      );
    }
    final label = sourceLabel(url, fallback: url);
    final radius = BorderRadius.circular(AppRadius.pill);
    return Semantics(
      label: url,
      link: true,
      excludeSemantics: true,
      onTap: () => _open(context, ref),
      onLongPress: () => _copy(context, ref),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: radius,
          onTap: () => _open(context, ref),
          onLongPress: () => _copy(context, ref),
          // Dokunma alanı en az 48 birim; görünen çip ortada ve küçük.
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: AppSpacing.minTouch,
              minWidth: AppSpacing.minTouch,
            ),
            child: Align(
              alignment: Alignment.centerLeft,
              widthFactor: 1,
              heightFactor: 1,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: c.statusPoolBg,
                  borderRadius: radius,
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.titleGap,
                    vertical: AppSpacing.xs,
                  ),
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.label.copyWith(color: c.statusPoolFg),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
