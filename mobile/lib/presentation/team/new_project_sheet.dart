import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:founder_os/domain/ideas/violation.dart';
import 'package:founder_os/domain/team/project_slug.dart';
import 'package:founder_os/domain/team/team_errors.dart';
import 'package:founder_os/l10n/app_localizations.dart';
import 'package:founder_os/presentation/common/app_buttons.dart';
import 'package:founder_os/presentation/common/rule_sheet.dart';
import 'package:founder_os/presentation/team/team_providers.dart';
import 'package:founder_os/presentation/theme/app_colors.dart';
import 'package:founder_os/presentation/theme/app_metrics.dart';
import 'package:founder_os/presentation/theme/app_text_styles.dart';
import 'package:go_router/go_router.dart';

const _nameMax = 80;
const _ideaMax = 8000;
const _maxAttempts = 5;

/// Köprünün kimlik çakışması iletisi (`Contracts.ProjectExists`).
const _projectExists = 'Bu kimlikle bir proje zaten var.';

/// Köprünün aktif proje sınırı kuralı.
const _activeProjectsRule = 'activeProjects';

/// P2 · Yeni proje alt sayfası. Başarıda sayfa kapanır ve `/proje/<id>` açılır.
Future<void> showNewProjectSheet(BuildContext context) {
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
      child: const NewProjectSheet(),
    ),
  );
}

class NewProjectSheet extends ConsumerStatefulWidget {
  const NewProjectSheet({super.key});

  @override
  ConsumerState<NewProjectSheet> createState() => _NewProjectSheetState();
}

class _NewProjectSheetState extends ConsumerState<NewProjectSheet> {
  final _name = TextEditingController();
  final _idea = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _name.addListener(_changed);
    _idea.addListener(_changed);
  }

  @override
  void dispose() {
    _name.dispose();
    _idea.dispose();
    super.dispose();
  }

  void _changed() => setState(() => _error = null);

  bool get _canSubmit =>
      !_busy && _name.text.trim().isNotEmpty && _idea.text.trim().isNotEmpty;

  Future<void> _submit() async {
    if (!_canSubmit) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await _create(null);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// Kimlik çakışırsa `-2`, `-3` … ile en çok 5 kez dener. Sınır yanıtında
  /// kural sayfasını açar; gerekçe verilirse aynı istek `overrideReason` ile
  /// yalnızca o dokunuştan sonra bir kez daha gönderilir.
  Future<void> _create(String? overrideReason) async {
    final l = AppLocalizations.of(context);
    final router = GoRouter.of(context);
    final gateway = ref.read(teamGatewayProvider);
    final name = _name.text.trim();
    final idea = _idea.text.trim();
    final slug = projectSlug(name);
    TeamFailure? last;
    for (var attempt = 1; attempt <= _maxAttempts; attempt++) {
      final id = attempt == 1 ? slug : '$slug-$attempt';
      try {
        await gateway.createProject(
          id: id,
          name: name,
          idea: idea,
          overrideReason: overrideReason,
        );
      } on TeamException catch (e) {
        last = e.failure;
        if (last is Rejected &&
            last.rule != _activeProjectsRule &&
            last.message == _projectExists) {
          continue;
        }
        break;
      }
      if (!mounted) return;
      ref.invalidate(projectsProvider);
      Navigator.of(context).pop();
      unawaited(router.push<void>('/proje/$id'));
      return;
    }
    if (!mounted) return;
    if (last case Rejected(rule: _activeProjectsRule) && final limit
        when overrideReason == null) {
      final reason = await showRuleSheet(
        context,
        violations: [K2Violation(limit.activeNames.length)],
        titleOverride: limit.message,
        details: limit.activeNames,
        cancelLabel: l.cancel,
      );
      if (reason == null || !mounted) return;
      await _create(reason);
      return;
    }
    setState(() => _error = _failureText(l, last));
  }

  String? _failureText(AppLocalizations l, TeamFailure? failure) =>
      switch (failure) {
        null => null,
        Rejected(:final message) => message,
        Unreachable() => l.bridgeUnreachableHint,
        Unauthorized() => l.bridgeUnauthorized,
        NotConfigured() => l.bridgeNotConfigured,
        Unexpected(:final code) => l.unexpectedError(code),
      };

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
                  l.projectsNew,
                  style: AppTextStyles.titleM.copyWith(color: c.textPrimary),
                ),
              ),
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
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
          TextField(
            key: const ValueKey('new-project-name'),
            controller: _name,
            autofocus: true,
            maxLength: _nameMax,
            textInputAction: TextInputAction.next,
            textCapitalization: TextCapitalization.sentences,
            style: AppTextStyles.body.copyWith(color: c.textPrimary),
            decoration: InputDecoration(
              labelText: l.newProjectName,
              counterText: '',
              errorText: _error,
              errorMaxLines: 3,
            ),
          ),
          const SizedBox(height: AppSpacing.m),
          TextField(
            key: const ValueKey('new-project-idea'),
            controller: _idea,
            minLines: 4,
            maxLines: 8,
            maxLength: _ideaMax,
            keyboardType: TextInputType.multiline,
            textCapitalization: TextCapitalization.sentences,
            style: AppTextStyles.body.copyWith(color: c.textPrimary),
            decoration: InputDecoration(
              labelText: l.newProjectIdea,
              alignLabelWithHint: true,
              counterText: '',
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Align(
            alignment: Alignment.centerRight,
            child: Text(
              l.newProjectCounter(_idea.text.length, _ideaMax),
              style: AppTextStyles.label.copyWith(
                color: c.textMuted,
                fontWeight: FontWeight.w400,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.m),
          PrimaryButton(
            key: const ValueKey('new-project-submit'),
            label: l.newProjectSubmit,
            onPressed: _canSubmit ? _submit : null,
          ),
        ],
      ),
    );
  }
}
