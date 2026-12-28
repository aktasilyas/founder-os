import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:founder_os/domain/experiments/experiment.dart';
import 'package:founder_os/domain/ideas/idea_errors.dart';
import 'package:founder_os/l10n/app_localizations.dart';
import 'package:founder_os/presentation/common/action_error.dart';
import 'package:founder_os/presentation/common/app_buttons.dart';
import 'package:founder_os/presentation/common/choice_boxes.dart';
import 'package:founder_os/presentation/common/load_failure.dart';
import 'package:founder_os/presentation/common/stale_notice.dart';
import 'package:founder_os/presentation/experiments/experiment_number.dart';
import 'package:founder_os/presentation/experiments/experiment_providers.dart';
import 'package:founder_os/presentation/experiments/experiment_text.dart';
import 'package:founder_os/presentation/theme/app_colors.dart';
import 'package:founder_os/presentation/theme/app_metrics.dart';
import 'package:founder_os/presentation/theme/app_text_styles.dart';
import 'package:go_router/go_router.dart';

/// V1-DENEY-2a-2 · Deneyin sonucunu bir kez yazma (M6). Biçim deney açma
/// sayfasıyla aynı.
Future<void> showResultSheet(BuildContext context, Experiment experiment) {
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    useSafeArea: true,
    barrierColor: AppColors.of(context).scrim,
    builder: (sheetContext) => Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.viewInsetsOf(sheetContext).bottom,
      ),
      child: ResultSheet(experimentId: experiment.id, unit: experiment.unit),
    ),
  );
}

/// Seçeneklerin ekrandaki sırası; `ResultSource.values` sırası farklıdır.
const _sources = [
  ResultSource.real,
  ResultSource.synthetic,
  ResultSource.unknown,
];

/// Dar ekranda ve büyük metinde hata kısalmasın: kaynak alanında sayaç da
/// aynı satırda yer kaplar.
const _errorMaxLines = 12;

class ResultSheet extends ConsumerStatefulWidget {
  const ResultSheet({
    required this.experimentId,
    required this.unit,
    super.key,
  });

  final String experimentId;

  /// Deneyin birimi: sonuç değişmediği için değerin altında görünür.
  final String unit;

  @override
  ConsumerState<ResultSheet> createState() => _ResultSheetState();
}

class _ResultSheetState extends ConsumerState<ResultSheet> {
  final _value = TextEditingController();
  final _ref = TextEditingController();

  /// Kurucu seçene dek boş: ön seçim yanlış beyanı sessizce kaydettirirdi.
  ResultSource? _source;
  bool _busy = false;

  /// Sonuç başka yerde yazılmış: sayfa kapanana dek kaydedilemez.
  bool _exists = false;
  Map<IdeaField, String> _errors = const {};
  ActionIssue? _issue;

  @override
  void dispose() {
    _value.dispose();
    _ref.dispose();
    super.dispose();
  }

  /// Gerçek sonuç kaynaksız yazılmaz.
  bool get _refMissing =>
      _source == ResultSource.real && _ref.text.trim().isEmpty;

  bool get _canSubmit =>
      !_busy &&
      !_exists &&
      _source != null &&
      !_refMissing &&
      _value.text.trim().isNotEmpty;

  void _clearErrors() {
    _errors = const {};
    _issue = null;
  }

  Future<void> _submit() async {
    final source = _source;
    if (!_canSubmit || source == null) return;
    final l = AppLocalizations.of(context);
    final value = parseExperimentValue(_value.text);
    if (value == null) {
      setState(() {
        _issue = null;
        _errors = {IdeaField.resultValue: l.experimentNumberInvalid};
      });
      return;
    }
    setState(() {
      _busy = true;
      _clearErrors();
    });
    var closed = false;
    try {
      await ref
          .read(experimentRepositoryProvider)
          .recordResult(
            experimentId: widget.experimentId,
            value: value,
            source: source,
            // Depo boş metni reddeder; boş kaynak null'dur.
            ref: _ref.text.trim().isEmpty ? null : _ref.text,
          );
      if (!mounted || !_routeIsCurrent) return;
      closed = true;
      Navigator.of(context).pop();
    } on ExperimentStateError {
      _exists = true;
    } on Object catch (e) {
      final fieldError = e is ValidationError ? _fieldError(l, e.field) : null;
      if (e is ValidationError && fieldError != null) {
        _errors = {e.field: fieldError};
        return;
      }
      switch (mapActionError(e, code: 'experiment-result')) {
        case NotFoundIssue():
          if (!mounted || !_routeIsCurrent) return;
          closed = true;
          Navigator.of(context).pop();
          GoRouter.of(context).go('/fikirler');
        case final ActionIssue issue:
          _issue = issue;
      }
    } finally {
      // Kapanış animasyonundaki sayfa hâlâ `mounted` sayılır; ona gezinme ve
      // setState yapılmaz (yoksa pop alttaki ekranı kapatır).
      if (mounted && _routeIsCurrent && !closed) setState(() => _busy = false);
    }
  }

  /// Deponun alan hatası; bu sayfada yeri olmayan alan için null (beklenmeyen
  /// hata sayılır, sessiz kalmaz).
  String? _fieldError(AppLocalizations l, IdeaField field) => switch (field) {
    IdeaField.resultValue => l.experimentNumberInvalid,
    IdeaField.resultRef => l.experimentTextInvalid(
      l.evidenceSourceLabel,
      experimentResultRefMaxLength,
    ),
    IdeaField.resultRecordedAt => l.experimentResultClockInvalid,
    _ => null,
  };

  /// Sayfanın rotası en üstte mi; yalnız `mounted` iken çağrılır.
  bool get _routeIsCurrent => ModalRoute.of(context)?.isCurrent ?? false;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final l = AppLocalizations.of(context);
    final input = AppTextStyles.body.copyWith(color: c.textPrimary);
    final note = AppTextStyles.bodySmall.copyWith(color: c.textSecondary);
    final refOptional = _source != null && _source != ResultSource.real;
    final blocked = _exists
        ? l.experimentResultExists
        : _errors[IdeaField.resultRecordedAt];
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
          Row(
            children: [
              Expanded(
                child: Text(
                  l.experimentResultTitle,
                  style: AppTextStyles.titleM.copyWith(color: c.textPrimary),
                ),
              ),
              TextButton(
                onPressed: _busy ? null : () => Navigator.of(context).pop(),
                style: TextButton.styleFrom(
                  minimumSize: const Size(
                    AppSpacing.minTouch,
                    AppSpacing.minTouch,
                  ),
                  foregroundColor: c.textSecondary,
                  textStyle: AppTextStyles.body,
                ),
                child: Text(l.cancel),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.s),
          // Sayı klavyesi istenmez: bazı klavyelerde virgül ya da eksi yok,
          // nokta ise reddediliyor.
          TextField(
            key: const ValueKey('result-value'),
            controller: _value,
            onChanged: (_) => setState(_clearErrors),
            style: input,
            decoration: InputDecoration(
              labelText: l.experimentResultValueLabel,
              helperText: widget.unit,
              // Birim hiçbir genişlikte kısaltılmaz (satıra en az bir harf).
              helperMaxLines: experimentUnitMaxLength,
              errorText: _errors[IdeaField.resultValue],
              errorMaxLines: _errorMaxLines,
            ),
          ),
          const SizedBox(height: AppSpacing.m),
          Text(
            l.experimentResultSourceLegend,
            style: AppTextStyles.label.copyWith(color: c.textPrimary),
          ),
          const SizedBox(height: AppSpacing.s),
          ChoiceBoxes<ResultSource>(
            axis: Axis.vertical,
            values: _sources,
            selected: _source,
            label: (s) => resultSourceText(l, s),
            onChanged: (s) => setState(() {
              _source = s;
              _clearErrors();
            }),
          ),
          const SizedBox(height: AppSpacing.s),
          Text(l.experimentResultRealNote, style: note),
          const SizedBox(height: AppSpacing.m),
          TextField(
            key: const ValueKey('result-ref'),
            controller: _ref,
            onChanged: (_) => setState(_clearErrors),
            maxLength: experimentResultRefMaxLength,
            minLines: 1,
            maxLines: 3,
            style: input,
            decoration: InputDecoration(
              labelText: refOptional
                  ? l.experimentResultRefOptional
                  : l.evidenceSourceLabel,
              hintText: l.experimentResultRefHint,
              errorText: _refMissing
                  ? l.experimentResultRefRequired
                  : _errors[IdeaField.resultRef],
              errorMaxLines: _errorMaxLines,
            ),
          ),
          const SizedBox(height: AppSpacing.m),
          Text(l.experimentResultImmutable, style: note),
          const SizedBox(height: AppSpacing.s),
          if (blocked != null) ...[
            Text(
              blocked,
              style: AppTextStyles.body.copyWith(color: c.statusNoGoFg),
            ),
            const SizedBox(height: AppSpacing.s),
          ],
          if (_issue case final issue?) ...[
            switch (issue) {
              UnexpectedIssue(:final code, :final error) => LoadFailure(
                error: error ?? code,
                code: code,
                onRefresh: () => setState(() => _issue = null),
              ),
              _ => StaleNotice(onRefresh: () => setState(() => _issue = null)),
            },
            const SizedBox(height: AppSpacing.s),
          ],
          PrimaryButton(
            label: l.experimentResultSubmit,
            onPressed: _canSubmit ? _submit : null,
          ),
        ],
      ),
    );
  }
}
