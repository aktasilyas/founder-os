import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:founder_os/domain/brief/research_brief.dart';
import 'package:founder_os/domain/evidence/evidence.dart';
import 'package:founder_os/domain/ideas/idea_errors.dart';
import 'package:founder_os/l10n/app_localizations.dart';
import 'package:founder_os/presentation/common/action_error.dart';
import 'package:founder_os/presentation/common/app_buttons.dart';
import 'package:founder_os/presentation/common/clock_provider.dart';
import 'package:founder_os/presentation/common/format.dart';
import 'package:founder_os/presentation/common/load_failure.dart';
import 'package:founder_os/presentation/common/stale_notice.dart';
import 'package:founder_os/presentation/evidence/evidence_providers.dart';
import 'package:founder_os/presentation/theme/app_colors.dart';
import 'package:founder_os/presentation/theme/app_metrics.dart';
import 'package:founder_os/presentation/theme/app_text_styles.dart';
import 'package:go_router/go_router.dart';

/// ALPHA-A3 · Elle kanıt girişi. Biçim yakalama sayfasıyla aynı.
Future<void> showEvidenceSheet(BuildContext context, String ideaId) {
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
      child: EvidenceSheet(ideaId: ideaId),
    ),
  );
}

class EvidenceSheet extends ConsumerStatefulWidget {
  const EvidenceSheet({required this.ideaId, super.key});

  final String ideaId;

  @override
  ConsumerState<EvidenceSheet> createState() => _EvidenceSheetState();
}

class _EvidenceSheetState extends ConsumerState<EvidenceSheet> {
  final _claim = TextEditingController();
  final _source = TextEditingController();
  Polarity _polarity = Polarity.supports;
  Strength _strength = Strength.medium;

  /// Gözlem günü: UTC gece yarısı (dosyadan gelen kanıtlarla aynı biçim).
  late DateTime _day;
  bool _busy = false;
  String? _claimError;
  String? _sourceError;
  String? _duplicate;
  ActionIssue? _issue;

  @override
  void initState() {
    super.initState();
    final today = ref.read(clockProvider).now().toLocal();
    _day = DateTime.utc(today.year, today.month, today.day);
    void clear() => setState(() {
      _claimError = null;
      _sourceError = null;
      _duplicate = null;
      _issue = null;
    });
    _claim.addListener(clear);
    _source.addListener(clear);
  }

  @override
  void dispose() {
    _claim.dispose();
    _source.dispose();
    super.dispose();
  }

  bool get _canSubmit =>
      !_busy && _claim.text.trim().isNotEmpty && _source.text.trim().isNotEmpty;

  Future<void> _pickDay() async {
    final today = ref.read(clockProvider).now().toLocal();
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime(_day.year, _day.month, _day.day),
      firstDate: DateTime(today.year - 10),
      lastDate: DateTime(today.year, today.month, today.day),
    );
    if (picked == null || !mounted) return;
    setState(() => _day = DateTime.utc(picked.year, picked.month, picked.day));
  }

  Future<void> _submit() async {
    if (!_canSubmit) return;
    final l = AppLocalizations.of(context);
    setState(() {
      _busy = true;
      _claimError = null;
      _sourceError = null;
      _duplicate = null;
      _issue = null;
    });
    var closed = false;
    try {
      await ref
          .read(evidenceRepositoryProvider)
          .addManual(
            ideaId: widget.ideaId,
            polarity: _polarity,
            strength: _strength,
            claim: _claim.text,
            sourceRef: _source.text,
            observedAt: _day,
          );
      if (!mounted || !_routeIsCurrent) return;
      closed = true;
      Navigator.of(context).pop();
    } on ValidationError catch (e) {
      if (e.field == IdeaField.sourceRef) {
        _sourceError = l.evidenceSourceInvalid;
      } else {
        _claimError = l.evidenceClaimInvalid;
      }
    } on DuplicateEvidenceError catch (e) {
      _duplicate = l.evidenceDuplicate(e.kind.json, e.strength.json);
    } on Object catch (e) {
      switch (mapActionError(e, code: 'evidence-add')) {
        case NotFoundIssue():
          if (!mounted || !_routeIsCurrent) return;
          closed = true;
          Navigator.of(context).pop();
          GoRouter.of(context).go('/fikirler');
        case final ActionIssue issue:
          _issue = issue;
      }
    } finally {
      // Sayfa açık ve en üstteyse düğme her durumda yeniden etkin olur.
      // Kapanış animasyonundaki sayfa hâlâ `mounted` sayılır; ona gezinme
      // ve setState yapılmaz (yoksa pop alttaki fikir ayrıntısını kapatır).
      if (mounted && _routeIsCurrent && !closed) setState(() => _busy = false);
    }
  }

  /// Sayfanın rotası en üstte mi; yalnız `mounted` iken çağrılır.
  bool get _routeIsCurrent => ModalRoute.of(context)?.isCurrent ?? false;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final l = AppLocalizations.of(context);
    final legend = AppTextStyles.label.copyWith(color: c.textPrimary);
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
                  l.evidenceSheetTitle,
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
          Text(l.evidencePolarityLegend, style: legend),
          const SizedBox(height: AppSpacing.s),
          _Choices<Polarity>(
            values: Polarity.values,
            selected: _polarity,
            label: (p) => switch (p) {
              Polarity.supports => l.evidenceSupports,
              Polarity.contradicts => l.evidenceContradicts,
            },
            onChanged: (p) => setState(() => _polarity = p),
          ),
          const SizedBox(height: AppSpacing.m),
          Text(l.evidenceStrengthLegend, style: legend),
          const SizedBox(height: AppSpacing.s),
          _Choices<Strength>(
            values: Strength.values,
            selected: _strength,
            label: (s) => l.evidenceStrength(s.json),
            onChanged: (s) => setState(() => _strength = s),
          ),
          const SizedBox(height: AppSpacing.m),
          TextField(
            key: const ValueKey('evidence-claim'),
            controller: _claim,
            maxLength: evidenceClaimMaxLength,
            minLines: 2,
            maxLines: 4,
            textCapitalization: TextCapitalization.sentences,
            style: AppTextStyles.body.copyWith(color: c.textPrimary),
            decoration: InputDecoration(
              labelText: l.evidenceClaimLabel,
              hintText: l.evidenceClaimHint,
              errorText: _claimError,
              errorMaxLines: 2,
            ),
          ),
          const SizedBox(height: AppSpacing.s),
          TextField(
            key: const ValueKey('evidence-source'),
            controller: _source,
            maxLength: evidenceSourceRefMaxLength,
            minLines: 1,
            maxLines: 3,
            keyboardType: TextInputType.url,
            style: AppTextStyles.body.copyWith(color: c.textPrimary),
            decoration: InputDecoration(
              labelText: l.evidenceSourceLabel,
              hintText: l.evidenceSourceHint,
              errorText: _sourceError,
              errorMaxLines: 2,
            ),
          ),
          const SizedBox(height: AppSpacing.s),
          Row(
            children: [
              Text(l.evidenceDateLabel, style: legend),
              const SizedBox(width: AppSpacing.s),
              Expanded(
                child: Text(
                  utcDate(_day),
                  style: AppTextStyles.body.copyWith(color: c.textPrimary),
                ),
              ),
              TextButton(
                onPressed: _busy ? null : _pickDay,
                style: TextButton.styleFrom(
                  minimumSize: const Size(
                    AppSpacing.minTouch,
                    AppSpacing.minTouch,
                  ),
                  foregroundColor: c.accentStrong,
                  textStyle: AppTextStyles.button,
                ),
                child: Text(l.evidenceDateChange),
              ),
            ],
          ),
          if (_duplicate case final text?) ...[
            const SizedBox(height: AppSpacing.s),
            Text(
              text,
              style: AppTextStyles.body.copyWith(color: c.statusNoGoFg),
            ),
          ],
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
          PrimaryButton(
            label: l.evidenceSubmit,
            onPressed: _canSubmit ? _submit : null,
          ),
        ],
      ),
    );
  }
}

/// Yan yana seçenek kutuları (önem seçicisiyle aynı görünüm, noktasız).
class _Choices<T> extends StatelessWidget {
  const _Choices({
    required this.values,
    required this.selected,
    required this.label,
    required this.onChanged,
  });

  final List<T> values;
  final T selected;
  final String Function(T) label;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final radius = BorderRadius.circular(AppRadius.field);
    return Row(
      children: [
        for (final (i, v) in values.indexed) ...[
          if (i > 0) const SizedBox(width: AppSpacing.s),
          Expanded(
            child: Semantics(
              button: true,
              selected: v == selected,
              child: Material(
                color: v == selected ? c.statusResearchBg : c.bgField,
                shape: RoundedRectangleBorder(
                  borderRadius: radius,
                  side: BorderSide(
                    color: v == selected ? c.accent : c.bgField,
                    width: 1.5,
                  ),
                ),
                child: InkWell(
                  onTap: () => onChanged(v),
                  borderRadius: radius,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      minHeight: AppSpacing.minTouch,
                    ),
                    child: Center(
                      child: Text(
                        label(v),
                        textAlign: TextAlign.center,
                        style: AppTextStyles.label.copyWith(
                          color: v == selected
                              ? c.statusResearchFg
                              : c.textPrimary,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}
