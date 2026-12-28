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
import 'package:founder_os/presentation/experiments/experiment_providers.dart';
import 'package:founder_os/presentation/experiments/experiment_text.dart';
import 'package:founder_os/presentation/theme/app_colors.dart';
import 'package:founder_os/presentation/theme/app_metrics.dart';
import 'package:founder_os/presentation/theme/app_text_styles.dart';
import 'package:go_router/go_router.dart';

/// V1-DENEY-1a-2 · GO fikre hipotez ekleme. Biçim kanıt sayfasıyla aynı.
Future<void> showHypothesisSheet(BuildContext context, String ideaId) {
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
      child: HypothesisSheet(ideaId: ideaId),
    ),
  );
}

class HypothesisSheet extends ConsumerStatefulWidget {
  const HypothesisSheet({required this.ideaId, super.key});

  final String ideaId;

  @override
  ConsumerState<HypothesisSheet> createState() => _HypothesisSheetState();
}

class _HypothesisSheetState extends ConsumerState<HypothesisSheet> {
  final _statement = TextEditingController();

  /// Kurucu seçene dek boş: ön seçim yanlış türü sessizce kaydettirirdi.
  HypothesisKind? _kind;
  bool _busy = false;
  String? _statementError;
  ActionIssue? _issue;

  @override
  void dispose() {
    _statement.dispose();
    super.dispose();
  }

  bool get _canSubmit =>
      !_busy && _kind != null && _statement.text.trim().isNotEmpty;

  Future<void> _submit() async {
    final kind = _kind;
    if (!_canSubmit || kind == null) return;
    final l = AppLocalizations.of(context);
    setState(() {
      _busy = true;
      _statementError = null;
      _issue = null;
    });
    var closed = false;
    try {
      await ref
          .read(experimentRepositoryProvider)
          .addHypothesis(
            ideaId: widget.ideaId,
            kind: kind,
            statement: _statement.text,
          );
      if (!mounted || !_routeIsCurrent) return;
      closed = true;
      Navigator.of(context).pop();
    } on ValidationError {
      _statementError = l.hypothesisStatementInvalid;
    } on Object catch (e) {
      switch (mapActionError(e, code: 'hypothesis-add')) {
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

  /// Sayfanın rotası en üstte mi; yalnız `mounted` iken çağrılır.
  bool get _routeIsCurrent => ModalRoute.of(context)?.isCurrent ?? false;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final l = AppLocalizations.of(context);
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
                  l.hypothesisSheetTitle,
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
          Text(
            l.hypothesisKindLegend,
            style: AppTextStyles.label.copyWith(color: c.textPrimary),
          ),
          const SizedBox(height: AppSpacing.s),
          ChoiceBoxes<HypothesisKind>(
            axis: Axis.vertical,
            values: HypothesisKind.values,
            selected: _kind,
            label: (k) => hypothesisKindText(l, k),
            onChanged: (k) => setState(() => _kind = k),
          ),
          const SizedBox(height: AppSpacing.m),
          TextField(
            key: const ValueKey('hypothesis-statement'),
            controller: _statement,
            onChanged: (_) => setState(() {
              _statementError = null;
              _issue = null;
            }),
            maxLength: hypothesisStatementMaxLength,
            minLines: 2,
            maxLines: 4,
            textCapitalization: TextCapitalization.sentences,
            style: AppTextStyles.body.copyWith(color: c.textPrimary),
            decoration: InputDecoration(
              labelText: l.hypothesisStatementLabel,
              hintText: l.hypothesisStatementHint,
              errorText: _statementError,
              errorMaxLines: 4,
            ),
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
            l.hypothesisImmutable,
            style: AppTextStyles.bodySmall.copyWith(color: c.textSecondary),
          ),
          const SizedBox(height: AppSpacing.s),
          PrimaryButton(
            label: l.hypothesisSubmit,
            onPressed: _canSubmit ? _submit : null,
          ),
        ],
      ),
    );
  }
}
