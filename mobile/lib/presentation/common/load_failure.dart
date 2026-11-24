import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:founder_os/l10n/app_localizations.dart';
import 'package:founder_os/presentation/theme/app_colors.dart';
import 'package:founder_os/presentation/theme/app_metrics.dart';
import 'package:founder_os/presentation/theme/app_text_styles.dart';

/// Yükleme hatası: "Bir şey ters gitti (kod)" ve yenileme eylemi (AGENTS
/// §11.4). Ayrıntı yalnızca debug derlemesinde, hata başına bir kez yazılır
/// (her yeniden çizimde değil).
class LoadFailure extends StatefulWidget {
  const LoadFailure({
    required this.error,
    required this.code,
    required this.onRefresh,
    super.key,
  });

  final Object error;
  final String code;
  final VoidCallback onRefresh;

  @override
  State<LoadFailure> createState() => _LoadFailureState();
}

class _LoadFailureState extends State<LoadFailure> {
  @override
  void initState() {
    super.initState();
    _log();
  }

  @override
  void didUpdateWidget(LoadFailure oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.error, widget.error)) _log();
  }

  void _log() {
    if (kDebugMode) debugPrint('${widget.code}: ${widget.error}');
  }

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final l = AppLocalizations.of(context);
    return Row(
      children: [
        Expanded(
          child: Text(
            l.unexpectedError(widget.code),
            style: AppTextStyles.body.copyWith(color: c.statusNoGoFg),
          ),
        ),
        const SizedBox(width: AppSpacing.s),
        TextButton(
          onPressed: widget.onRefresh,
          style: TextButton.styleFrom(
            minimumSize: const Size(AppSpacing.minTouch, AppSpacing.minTouch),
            foregroundColor: c.accentStrong,
            textStyle: AppTextStyles.button,
          ),
          child: Text(l.refresh),
        ),
      ],
    );
  }
}
