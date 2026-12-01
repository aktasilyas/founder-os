import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:founder_os/domain/ideas/idea.dart';
import 'package:founder_os/domain/ideas/idea_errors.dart';
import 'package:founder_os/domain/ideas/idea_status.dart';
import 'package:founder_os/l10n/app_localizations.dart';
import 'package:founder_os/presentation/common/action_error.dart';
import 'package:founder_os/presentation/common/app_buttons.dart';
import 'package:founder_os/presentation/common/importance_selector.dart';
import 'package:founder_os/presentation/common/info_row.dart';
import 'package:founder_os/presentation/common/load_failure.dart';
import 'package:founder_os/presentation/common/stale_notice.dart';
import 'package:founder_os/presentation/common/status_tag.dart';
import 'package:founder_os/presentation/ideas/idea_providers.dart';
import 'package:founder_os/presentation/theme/app_colors.dart';
import 'package:founder_os/presentation/theme/app_metrics.dart';
import 'package:founder_os/presentation/theme/app_motion.dart';
import 'package:founder_os/presentation/theme/app_text_styles.dart';
import 'package:go_router/go_router.dart';

/// A2 · Fikir yakala. Her sekmeden açılır; alt gezinmenin de üstünü örter.
Future<void> showCaptureSheet(BuildContext context) {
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
      child: const CaptureSheet(),
    ),
  );
}

class CaptureSheet extends ConsumerStatefulWidget {
  const CaptureSheet({super.key});

  @override
  ConsumerState<CaptureSheet> createState() => _CaptureSheetState();
}

class _CaptureSheetState extends ConsumerState<CaptureSheet> {
  final _title = TextEditingController();
  final _pitch = TextEditingController();
  final _titleFocus = FocusNode();
  Importance _importance = Importance.medium;
  bool _pitchOpen = false;
  bool _busy = false;
  String? _error;
  ActionIssue? _issue;

  @override
  void initState() {
    super.initState();
    _title.addListener(
      () => setState(() {
        _error = null;
        _issue = null;
      }),
    );
  }

  @override
  void dispose() {
    _title.dispose();
    _pitch.dispose();
    _titleFocus.dispose();
    super.dispose();
  }

  bool get _canSubmit => !_busy && _title.text.trim().isNotEmpty;

  Future<void> _submit() async {
    if (!_canSubmit) return;
    final l = AppLocalizations.of(context);
    setState(() {
      _busy = true;
      _error = null;
      _issue = null;
    });
    var closed = false;
    try {
      await ref
          .read(ideaRepositoryProvider)
          .capture(
            title: _title.text.trim(),
            pitch: _pitch.text.trim(),
            importance: _importance,
          );
      if (!mounted || !_routeIsCurrent) return;
      closed = true;
      Navigator.of(context).pop();
    } on ValidationError {
      _error = l.fieldErrorTitle;
    } on Object catch (e) {
      switch (mapActionError(e, code: 'capture')) {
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
      // ve setState yapılmaz (yoksa pop alttaki ekranı kapatır).
      if (mounted && _routeIsCurrent && !closed) {
        setState(() => _busy = false);
      }
    }
  }

  /// Sayfanın rotası en üstte mi; yalnız `mounted` iken çağrılır.
  bool get _routeIsCurrent => ModalRoute.of(context)?.isCurrent ?? false;

  void _refresh() => setState(() => _issue = null);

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
                  l.captureTitle,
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
          _TitleBox(
            controller: _title,
            focusNode: _titleFocus,
            helper: _error ?? l.captureTitleHint,
            helperColor: _error == null ? c.textMuted : c.statusNoGoFg,
            onDone: _submit,
          ),
          if (_issue case final issue?) ...[
            const SizedBox(height: AppSpacing.s),
            switch (issue) {
              UnexpectedIssue(:final code, :final error) => LoadFailure(
                error: error ?? code,
                code: code,
                onRefresh: _refresh,
              ),
              _ => StaleNotice(onRefresh: _refresh),
            },
          ],
          const SizedBox(height: AppSpacing.section),
          Text(
            l.importanceLegend,
            style: AppTextStyles.label.copyWith(color: c.textPrimary),
          ),
          const SizedBox(height: AppSpacing.s),
          ImportanceSelector(
            value: _importance,
            onChanged: (v) => setState(() => _importance = v),
          ),
          const SizedBox(height: AppSpacing.inner),
          AnimatedSize(
            duration: AppMotion.of(context),
            curve: AppMotion.curve,
            alignment: Alignment.topCenter,
            child: _pitchOpen
                ? Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.inner),
                    child: TextField(
                      key: const ValueKey('capture-pitch'),
                      controller: _pitch,
                      autofocus: true,
                      minLines: 1,
                      maxLines: 3,
                      textCapitalization: TextCapitalization.sentences,
                      style: AppTextStyles.body.copyWith(color: c.textPrimary),
                      decoration: InputDecoration(hintText: l.capturePitchHint),
                    ),
                  )
                : Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(
                      onPressed: () => setState(() => _pitchOpen = true),
                      style: TextButton.styleFrom(
                        minimumSize: const Size(
                          AppSpacing.minTouch,
                          AppSpacing.minTouch,
                        ),
                        padding: EdgeInsets.zero,
                        foregroundColor: c.accentStrong,
                        textStyle: AppTextStyles.button,
                      ),
                      icon: const Icon(LucideIcons.plus, size: 18),
                      label: Text(l.captureAddPitch),
                    ),
                  ),
          ),
          InfoRow(
            icon: LucideIcons.clock,
            text: l.capturePoolInfo,
            tone: StatusTone.pool,
          ),
          const SizedBox(height: AppSpacing.m),
          PrimaryButton(
            label: l.captureSubmit,
            onPressed: _canSubmit ? _submit : null,
          ),
        ],
      ),
    );
  }
}

/// Başlık alanı ve altında yardım satırı aynı kutuda (A2).
class _TitleBox extends StatelessWidget {
  const _TitleBox({
    required this.controller,
    required this.focusNode,
    required this.helper,
    required this.helperColor,
    required this.onDone,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final String helper;
  final Color helperColor;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return GestureDetector(
      onTap: focusNode.requestFocus,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: c.bgField,
          borderRadius: BorderRadius.circular(AppRadius.listCard),
        ),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.m),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                key: const ValueKey('capture-title'),
                controller: controller,
                focusNode: focusNode,
                autofocus: true,
                maxLength: ideaTitleMaxLength,
                maxLines: null,
                keyboardType: TextInputType.text,
                textInputAction: TextInputAction.done,
                textCapitalization: TextCapitalization.sentences,
                onSubmitted: (_) => onDone(),
                style: AppTextStyles.cardTitle.copyWith(color: c.textPrimary),
                decoration: const InputDecoration(
                  isCollapsed: true,
                  contentPadding: EdgeInsets.zero,
                  filled: false,
                  border: InputBorder.none,
                  counterText: '',
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                helper,
                style: AppTextStyles.label.copyWith(
                  color: helperColor,
                  fontWeight: FontWeight.w400,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
