import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:founder_os/domain/experiments/experiment.dart';
import 'package:founder_os/domain/ideas/idea_errors.dart';
import 'package:founder_os/l10n/app_localizations.dart';
import 'package:founder_os/presentation/common/action_error.dart';
import 'package:founder_os/presentation/common/app_buttons.dart';
import 'package:founder_os/presentation/common/choice_boxes.dart';
import 'package:founder_os/presentation/common/clock_provider.dart';
import 'package:founder_os/presentation/common/format.dart';
import 'package:founder_os/presentation/common/load_failure.dart';
import 'package:founder_os/presentation/common/stale_notice.dart';
import 'package:founder_os/presentation/experiments/experiment_number.dart';
import 'package:founder_os/presentation/experiments/experiment_providers.dart';
import 'package:founder_os/presentation/experiments/experiment_text.dart';
import 'package:founder_os/presentation/theme/app_colors.dart';
import 'package:founder_os/presentation/theme/app_metrics.dart';
import 'package:founder_os/presentation/theme/app_text_styles.dart';
import 'package:go_router/go_router.dart';

/// V1-DENEY-1b-2 · Hipoteze deney açma. Biçim hipotez sayfasıyla aynı.
Future<void> showExperimentSheet(BuildContext context, String hypothesisId) {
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
      child: ExperimentSheet(hypothesisId: hypothesisId),
    ),
  );
}

/// Seçilebilir ilk son gün (UTC gün başı): yerel bugün ile UTC bugünden
/// sonraki olan. Depo UTC gününden öncesini reddeder; kurucu da kendi
/// takviminde geçmiş bir gün görmemeli. İki an ayrı gelir ki saat dilimi
/// ayrışması testte kurulabilsin.
@visibleForTesting
DateTime firstDeadlineDay({required DateTime local, required DateTime utc}) {
  final localDay = DateTime.utc(local.year, local.month, local.day);
  final day = utcDay(utc);
  return localDay.isAfter(day) ? localDay : day;
}

class ExperimentSheet extends ConsumerStatefulWidget {
  const ExperimentSheet({required this.hypothesisId, super.key});

  final String hypothesisId;

  @override
  ConsumerState<ExperimentSheet> createState() => _ExperimentSheetState();
}

class _ExperimentSheetState extends ConsumerState<ExperimentSheet> {
  final _method = TextEditingController();
  final _metric = TextEditingController();
  final _unit = TextEditingController();
  final _success = TextEditingController();
  final _stop = TextEditingController();
  late final _texts = [_method, _metric, _unit, _success, _stop];

  /// Kurucu seçene dek boş: ön seçim yanlış değeri sessizce kaydettirirdi.
  Direction? _direction;

  /// Son gün: UTC gün başı.
  DateTime? _deadline;
  bool _busy = false;
  Map<IdeaField, String> _errors = const {};
  ActionIssue? _issue;

  @override
  void dispose() {
    for (final text in _texts) {
      text.dispose();
    }
    super.dispose();
  }

  bool get _canSubmit =>
      !_busy &&
      _direction != null &&
      _deadline != null &&
      _texts.every((t) => t.text.trim().isNotEmpty);

  void _clearErrors() {
    _errors = const {};
    _issue = null;
  }

  Future<void> _pickDay() async {
    final now = ref.read(clockProvider).now();
    final first = firstDeadlineDay(local: now.toLocal(), utc: now.toUtc());
    final last = DateTime.utc(first.year + 1, first.month, first.day);
    // Sayfa açıkken gün dönmüş olabilir: eski seçim sınırların dışındaysa
    // seçici açılmazdı.
    var initial = _deadline ?? first;
    if (initial.isBefore(first)) initial = first;
    if (initial.isAfter(last)) initial = last;
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime(initial.year, initial.month, initial.day),
      firstDate: DateTime(first.year, first.month, first.day),
      lastDate: DateTime(last.year, last.month, last.day),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _deadline = DateTime.utc(picked.year, picked.month, picked.day);
      _clearErrors();
    });
  }

  Future<void> _submit() async {
    final direction = _direction;
    final deadline = _deadline;
    if (!_canSubmit || direction == null || deadline == null) return;
    final l = AppLocalizations.of(context);
    final success = parseExperimentValue(_success.text);
    final stop = parseExperimentValue(_stop.text);
    if (success == null || stop == null) {
      setState(() {
        _issue = null;
        _errors = {
          if (success == null)
            IdeaField.successValue: l.experimentNumberInvalid,
          if (stop == null) IdeaField.stopValue: l.experimentNumberInvalid,
        };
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
          .addExperiment(
            hypothesisId: widget.hypothesisId,
            method: _method.text,
            metric: _metric.text,
            unit: _unit.text,
            direction: direction,
            successValue: success,
            stopValue: stop,
            deadline: deadline,
          );
      if (!mounted || !_routeIsCurrent) return;
      closed = true;
      Navigator.of(context).pop();
    } on Object catch (e) {
      final fieldError = e is ValidationError ? _fieldError(l, e.field) : null;
      if (e is ValidationError && fieldError != null) {
        _errors = {e.field: fieldError};
        return;
      }
      switch (mapActionError(e, code: 'experiment-add')) {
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
    IdeaField.method => l.experimentTextInvalid(
      l.experimentMethodLabel,
      experimentMethodMaxLength,
    ),
    IdeaField.metric => l.experimentTextInvalid(
      l.experimentMetricLabel,
      experimentMetricMaxLength,
    ),
    IdeaField.unit => l.experimentTextInvalid(
      l.experimentUnitLabel,
      experimentUnitMaxLength,
    ),
    IdeaField.stopValue => l.experimentStopInvalid,
    IdeaField.deadline => l.experimentDeadlineInvalid,
    _ => null,
  };

  /// Sayfanın rotası en üstte mi; yalnız `mounted` iken çağrılır.
  bool get _routeIsCurrent => ModalRoute.of(context)?.isCurrent ?? false;

  /// Eşik alanlarında sayı klavyesi istenmez: bazı klavyelerde virgül ya da
  /// eksi yok, nokta ise reddediliyor.
  Widget _field(
    IdeaField field,
    TextEditingController controller,
    String label, {
    String? hint,
    int? maxLength,
    int minLines = 1,
    int maxLines = 1,
  }) => TextField(
    key: ValueKey('experiment-${field.name}'),
    controller: controller,
    onChanged: (_) => setState(_clearErrors),
    maxLength: maxLength,
    minLines: minLines,
    maxLines: maxLines,
    style: AppTextStyles.body.copyWith(
      color: AppColors.of(context).textPrimary,
    ),
    decoration: InputDecoration(
      labelText: label,
      hintText: hint,
      errorText: _errors[field],
      errorMaxLines: 4,
    ),
  );

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final l = AppLocalizations.of(context);
    final legend = AppTextStyles.label.copyWith(color: c.textPrimary);
    const touch = Size(AppSpacing.minTouch, AppSpacing.minTouch);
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
                  l.experimentSheetTitle,
                  style: AppTextStyles.titleM.copyWith(color: c.textPrimary),
                ),
              ),
              TextButton(
                onPressed: _busy ? null : () => Navigator.of(context).pop(),
                style: TextButton.styleFrom(
                  minimumSize: touch,
                  foregroundColor: c.textSecondary,
                  textStyle: AppTextStyles.body,
                ),
                child: Text(l.cancel),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.s),
          _field(
            IdeaField.method,
            _method,
            l.experimentMethodLabel,
            hint: l.experimentMethodHint,
            maxLength: experimentMethodMaxLength,
            minLines: 2,
            maxLines: 4,
          ),
          const SizedBox(height: AppSpacing.s),
          _field(
            IdeaField.metric,
            _metric,
            l.experimentMetricLabel,
            hint: l.experimentMetricHint,
            maxLength: experimentMetricMaxLength,
          ),
          const SizedBox(height: AppSpacing.s),
          _field(
            IdeaField.unit,
            _unit,
            l.experimentUnitLabel,
            hint: l.experimentUnitHint,
            maxLength: experimentUnitMaxLength,
          ),
          const SizedBox(height: AppSpacing.s),
          Text(l.experimentDirectionLegend, style: legend),
          const SizedBox(height: AppSpacing.s),
          ChoiceBoxes<Direction>(
            values: Direction.values,
            selected: _direction,
            label: (d) => directionText(l, d),
            onChanged: (d) => setState(() {
              _direction = d;
              _clearErrors();
            }),
          ),
          const SizedBox(height: AppSpacing.m),
          _field(IdeaField.successValue, _success, l.experimentSuccessLabel),
          const SizedBox(height: AppSpacing.m),
          _field(IdeaField.stopValue, _stop, l.experimentStopLabel),
          const SizedBox(height: AppSpacing.s),
          Wrap(
            spacing: AppSpacing.s,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(l.experimentDeadlineLabel, style: legend),
              if (_deadline case final day?)
                Text(
                  utcDate(day),
                  style: AppTextStyles.body.copyWith(color: c.textPrimary),
                ),
              TextButton(
                onPressed: _busy ? null : _pickDay,
                style: TextButton.styleFrom(
                  minimumSize: touch,
                  foregroundColor: c.accentStrong,
                  textStyle: AppTextStyles.button,
                ),
                child: Text(l.experimentDeadlinePick),
              ),
            ],
          ),
          if (_errors[IdeaField.deadline] case final text?)
            Text(
              text,
              style: AppTextStyles.body.copyWith(color: c.statusNoGoFg),
            ),
          if (_issue case final issue?) ...[
            const SizedBox(height: AppSpacing.s),
            switch (issue) {
              UnexpectedIssue(:final code, :final error) => LoadFailure(
                error: error ?? code,
                code: code,
                onRefresh: () => setState(() => _issue = null),
              ),
              _ => StaleNotice(onRefresh: () => setState(() => _issue = null)),
            },
          ],
          const SizedBox(height: AppSpacing.m),
          Text(
            l.experimentImmutable,
            style: AppTextStyles.bodySmall.copyWith(color: c.textSecondary),
          ),
          const SizedBox(height: AppSpacing.s),
          PrimaryButton(
            label: l.experimentSubmit,
            onPressed: _canSubmit ? _submit : null,
          ),
        ],
      ),
    );
  }
}
