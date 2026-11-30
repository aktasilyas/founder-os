import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:founder_os/l10n/app_localizations.dart';
import 'package:founder_os/presentation/common/app_buttons.dart';
import 'package:founder_os/presentation/settings/settings_providers.dart';
import 'package:founder_os/presentation/theme/app_colors.dart';
import 'package:founder_os/presentation/theme/app_metrics.dart';
import 'package:founder_os/presentation/theme/app_text_styles.dart';

const _codeLength = 6;

/// P5 · Eşleştir alt sayfası. Başarıda `true` ile kapanır.
Future<bool?> showPairSheet(BuildContext context) {
  return showModalBottomSheet<bool>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    useSafeArea: true,
    barrierColor: AppColors.of(context).scrim,
    builder: (sheetContext) => Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.viewInsetsOf(sheetContext).bottom,
      ),
      child: const PairSheet(),
    ),
  );
}

class PairSheet extends ConsumerStatefulWidget {
  const PairSheet({super.key});

  @override
  ConsumerState<PairSheet> createState() => _PairSheetState();
}

class _PairSheetState extends ConsumerState<PairSheet> {
  final _code = TextEditingController();
  bool _busy = false;
  PairOutcome? _failure;

  @override
  void initState() {
    super.initState();
    _code.addListener(() => setState(() => _failure = null));
  }

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  bool get _canSubmit => !_busy && _code.text.length == _codeLength;

  Future<void> _submit() async {
    if (!_canSubmit) return;
    setState(() => _busy = true);
    final outcome = await ref
        .read(settingsControllerProvider.notifier)
        .pair(_code.text);
    // Kapanış animasyonundaki sayfa hâlâ `mounted` sayılır; ona gezinme ve
    // setState yapılmaz (yoksa pop alttaki ekranı kapatır). Eşleşme zaten
    // kaydedildi; geri alınmaz.
    if (!mounted || !_routeIsCurrent) return;
    if (outcome == PairOutcome.paired) {
      Navigator.of(context).pop(true);
      return;
    }
    setState(() {
      _busy = false;
      _failure = outcome;
    });
  }

  /// Sayfanın rotası en üstte mi; yalnız `mounted` iken çağrılır.
  bool get _routeIsCurrent => ModalRoute.of(context)?.isCurrent ?? false;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final l = AppLocalizations.of(context);
    final error = switch (_failure) {
      null => null,
      PairOutcome.wrongCode => l.pairWrongCode,
      PairOutcome.unreachable ||
      PairOutcome.notConfigured ||
      PairOutcome.unexpected => l.bridgeUnreachableHint,
      PairOutcome.paired => null,
    };
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.screen,
        AppSpacing.inner,
        AppSpacing.screen,
        AppSpacing.l,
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
          Text(
            l.pairInstruction,
            style: AppTextStyles.body.copyWith(color: c.textPrimary),
          ),
          const SizedBox(height: AppSpacing.m),
          TextField(
            key: const ValueKey('pair-code'),
            controller: _code,
            autofocus: true,
            keyboardType: TextInputType.number,
            textInputAction: TextInputAction.done,
            maxLength: _codeLength,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            onSubmitted: (_) => _submit(),
            style: AppTextStyles.titleM.copyWith(
              color: c.textPrimary,
              letterSpacing: 4,
            ),
            decoration: InputDecoration(
              labelText: l.pairCodeLabel,
              counterText: '',
            ),
          ),
          if (error != null) ...[
            const SizedBox(height: AppSpacing.s),
            Text(
              error,
              style: AppTextStyles.bodySmall.copyWith(color: c.statusNoGoFg),
            ),
          ],
          const SizedBox(height: AppSpacing.m),
          PrimaryButton(
            key: const ValueKey('pair-submit'),
            label: l.settingsPair,
            onPressed: _canSubmit ? _submit : null,
          ),
        ],
      ),
    );
  }
}
