import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:founder_os/domain/ideas/project_seed.dart';
import 'package:founder_os/domain/ideas/violation.dart';
import 'package:founder_os/domain/team/project_slug.dart';
import 'package:founder_os/domain/team/team_errors.dart';
import 'package:founder_os/l10n/app_localizations.dart';
import 'package:founder_os/presentation/common/app_buttons.dart';
import 'package:founder_os/presentation/common/rule_sheet.dart';
import 'package:founder_os/presentation/team/team_providers.dart';
import 'package:founder_os/presentation/team/widgets/agent_avatar.dart';
import 'package:founder_os/presentation/theme/app_colors.dart';
import 'package:founder_os/presentation/theme/app_metrics.dart';
import 'package:founder_os/presentation/theme/app_text_styles.dart';
import 'package:go_router/go_router.dart';

const _nameMax = projectNameMaxLength;
const _ideaMax = projectIdeaMaxLength;
const _maxAttempts = 5;

/// Köprünün kimlik çakışması kuralı (`rule`); iletinin metnine bakılmaz.
const _projectIdTakenRule = 'projectIdTaken';

/// Köprünün aktif proje sınırı kuralı.
const _activeProjectsRule = 'activeProjects';

/// Fikirden zaten proje açılmış (RADAR-2a); `projectId` o projedir.
const _ideaHasProjectRule = 'ideaHasProject';

/// D8 · Yeni proje alt sayfası. Başarıda sayfa kapanır ve `/proje/<id>` açılır.
/// [initialName] ve [initialIdea] alanları doldurur (RADAR-1: "go" fikirden);
/// kurucu düzenleyip kendisi gönderir. [sourceIdeaId] (RADAR-2b) istekle
/// köprüye gider; köprü o fikrin projesi zaten varsa onu açtırır.
Future<void> showNewProjectSheet(
  BuildContext context, {
  String initialName = '',
  String initialIdea = '',
  String? sourceIdeaId,
}) {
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
      child: NewProjectSheet(
        initialName: initialName,
        initialIdea: initialIdea,
        sourceIdeaId: sourceIdeaId,
      ),
    ),
  );
}

class NewProjectSheet extends ConsumerStatefulWidget {
  const NewProjectSheet({
    this.initialName = '',
    this.initialIdea = '',
    this.sourceIdeaId,
    super.key,
  });

  final String initialName;
  final String initialIdea;
  final String? sourceIdeaId;

  @override
  ConsumerState<NewProjectSheet> createState() => _NewProjectSheetState();
}

class _NewProjectSheetState extends ConsumerState<NewProjectSheet> {
  late final _name = TextEditingController(text: widget.initialName);
  late final _idea = TextEditingController(text: widget.initialIdea);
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

  /// Kimlik çakışırsa (`rule: projectIdTaken`) `-2`, `-3` … ile en çok 5 kez
  /// dener. Sınır yanıtında kural sayfasını açar; gerekçe verilirse aynı istek
  /// `overrideReason` ile yalnızca o dokunuştan sonra bir kez daha gönderilir.
  /// `ideaHasProject` + `projectId`: istek yinelenmez, var olan proje açılır;
  /// teklik otoritesi köprüdür.
  Future<void> _create(String? overrideReason) async {
    final l = AppLocalizations.of(context);
    final router = GoRouter.of(context);
    final container = ProviderScope.containerOf(context);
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
          sourceIdeaId: widget.sourceIdeaId,
        );
      } on TeamException catch (e) {
        last = e.failure;
        if (last is Rejected && last.rule == _projectIdTakenRule) continue;
        if (_existingProject(last) case final existing?) {
          _openProject(container, router, existing);
          return;
        }
        break;
      }
      _openProject(container, router, id);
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

  /// `ideaHasProject` yanıtındaki proje; kimlik boşsa null (hata gösterilir).
  static String? _existingProject(TeamFailure failure) => switch (failure) {
    Rejected(rule: _ideaHasProjectRule, :final projectId?)
        when projectId.trim().isNotEmpty =>
      projectId,
    _ => null,
  };

  void _openProject(ProviderContainer container, GoRouter router, String id) {
    // Sayfa isteğin ortasında kapatılmış olabilir; liste yine yenilenir.
    container.invalidate(projectsProvider);
    container.invalidate(activeProjectLimitProvider);
    if (!mounted) return;
    Navigator.of(context).pop();
    unawaited(router.push<void>('/proje/${Uri.encodeComponent(id)}'));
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
          Text(
            l.projectsNew,
            style: AppTextStyles.titleL.copyWith(color: c.textPrimary),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            l.newProjectIntro,
            style: AppTextStyles.bodySmall.copyWith(color: c.textSecondary),
          ),
          const SizedBox(height: AppSpacing.m),
          _FieldLabel(l.newProjectName),
          Semantics(
            label: l.newProjectName,
            child: TextField(
              key: const ValueKey('new-project-name'),
              controller: _name,
              autofocus: true,
              maxLength: _nameMax,
              textInputAction: TextInputAction.next,
              textCapitalization: TextCapitalization.sentences,
              style: AppTextStyles.body.copyWith(color: c.textPrimary),
              decoration: InputDecoration(
                contentPadding: const EdgeInsets.all(AppSpacing.fieldPadding),
                counterText: '',
                errorText: _error,
                errorMaxLines: 3,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.inner),
          _FieldLabel(l.newProjectIdea),
          Semantics(
            label: l.newProjectIdea,
            child: TextField(
              key: const ValueKey('new-project-idea'),
              controller: _idea,
              minLines: 4,
              maxLines: 8,
              maxLength: _ideaMax,
              keyboardType: TextInputType.multiline,
              textCapitalization: TextCapitalization.sentences,
              style: AppTextStyles.body.copyWith(color: c.textPrimary),
              decoration: const InputDecoration(
                contentPadding: EdgeInsets.all(AppSpacing.fieldPadding),
                counterText: '',
              ),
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
          const SizedBox(height: AppSpacing.inner),
          Row(
            children: [
              const _TeamStack(),
              const SizedBox(width: AppSpacing.s),
              Expanded(
                child: Text(
                  l.newProjectStarts,
                  style: AppTextStyles.chip.copyWith(
                    color: c.textSecondary,
                    fontWeight: FontWeight.w400,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.inner),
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

class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.s),
      child: ExcludeSemantics(
        child: Text(
          text,
          style: AppTextStyles.label.copyWith(
            color: AppColors.of(context).textSecondary,
          ),
        ),
      ),
    );
  }
}

/// Dört rolün avatarı üst üste binmiş: 26 çap, 2 `bgCard` kenar, -6 aralık.
/// Yazı ("Araştırmacı hemen başlayacak") anlamı taşıdığı için avatarlar
/// ekran okuyucuda okunmaz.
class _TeamStack extends StatelessWidget {
  const _TeamStack();

  static const _roles = ['arastirmaci', 'sef', 'gelistirici', 'inceleyici'];

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    const outer = AppAvatar.stack + 2 * AppAvatar.stackBorder;
    const step = outer - AppAvatar.stackOverlap;
    return ExcludeSemantics(
      child: SizedBox(
        key: const ValueKey('new-project-team'),
        width: step * (_roles.length - 1) + outer,
        height: outer,
        child: Stack(
          children: [
            for (final (i, role) in _roles.indexed)
              Positioned(
                left: step * i,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: c.bgCard,
                      width: AppAvatar.stackBorder,
                    ),
                  ),
                  child: AgentAvatar(agent: role, size: AppAvatar.stack),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
