import 'package:collection/collection.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:founder_os/domain/ideas/idea.dart';
import 'package:founder_os/domain/ideas/idea_repository.dart';
import 'package:founder_os/domain/ideas/idea_status.dart';
import 'package:founder_os/domain/ideas/violation.dart';
import 'package:founder_os/l10n/app_localizations.dart';
import 'package:founder_os/presentation/common/action_error.dart';
import 'package:founder_os/presentation/common/rule_sheet.dart';
import 'package:founder_os/presentation/ideas/idea_providers.dart';
import 'package:go_router/go_router.dart';

class IdeaActionIssueNotifier extends Notifier<ActionIssue?> {
  IdeaActionIssueNotifier(this.ideaId);

  final String ideaId;

  @override
  ActionIssue? build() => null;

  void report(ActionIssue issue) => state = issue;

  void clear() => state = null;
}

/// Fikir başına son eylem sorunu; ekran kapanınca düşer.
final ideaActionIssueProvider = NotifierProvider.autoDispose
    .family<IdeaActionIssueNotifier, ActionIssue?, String>(
      IdeaActionIssueNotifier.new,
    );

/// Depo çağrısını sarar; hata `mapActionError` ile eşlenir: bayat durum ->
/// uyarı ve "Yenile", `NotFoundError` -> `/fikirler`, diğerleri (`Error` dahil)
/// -> "Bir şey ters gitti (kod)".
Future<void> _guard(
  BuildContext context,
  WidgetRef ref,
  String ideaId,
  String code,
  Future<void> Function() body,
) async {
  final issue = ref.read(ideaActionIssueProvider(ideaId).notifier);
  issue.clear();
  try {
    await body();
  } on Object catch (e) {
    if (!context.mounted) return;
    switch (mapActionError(e, code: code)) {
      case NotFoundIssue():
        GoRouter.of(context).go('/fikirler');
      case final ActionIssue mapped:
        issue.report(mapped);
    }
  }
}

Future<String?> _researchingTitle(IdeaRepository repo, String id) async =>
    (await repo.lists()).researching.firstWhereOrNull((i) => i.id == id)?.title;

/// "Araştırmaya al": engelde kural sayfası açılır, gerekçe verilirse aynı
/// çağrı gerekçeyle yinelenir. "Bekle" hiçbir şey yazmaz.
Future<void> startResearchFlow(
  BuildContext context,
  WidgetRef ref,
  Idea idea,
) => _guard(context, ref, idea.id, 'start-research', () async {
  final repo = ref.read(ideaRepositoryProvider);
  String? reason;
  while (true) {
    final outcome = await repo.startResearch(
      idea.id,
      overrideReason: reason,
      expectedStatus: idea.status,
    );
    if (!context.mounted) return;
    switch (outcome) {
      case Applied():
        return;
      case Blocked(:final violations):
        final k1 = violations.whereType<K1Violation>().firstOrNull;
        final title = k1 == null
            ? null
            : await _researchingTitle(repo, k1.researchingIdeaId);
        if (!context.mounted) return;
        reason = await showRuleSheet(
          context,
          violations: violations,
          researchingTitle: title,
          onGoToResearching: k1 == null
              ? null
              : () => context.push('/fikir/${k1.researchingIdeaId}'),
        );
        if (reason == null || !context.mounted) return;
    }
  }
});

/// "Havuza geri al": gerekçe zorunlu; fikir havuza döner, bekleme yeniden
/// başlar.
Future<void> reopenFlow(BuildContext context, WidgetRef ref, Idea idea) =>
    _guard(context, ref, idea.id, 'reopen', () async {
      final l = AppLocalizations.of(context);
      final reason = await showReasonSheet(
        context,
        title: l.reopen,
        body: l.reopenBody,
        reasonLabel: l.reopenReasonLabel,
        confirmLabel: l.reopenSubmit,
      );
      if (reason == null || !context.mounted) return;
      await ref
          .read(ideaRepositoryProvider)
          .reopen(idea.id, reason: reason, expectedStatus: idea.status);
    });

/// Önem seçimi; olay kaydına `idea.importance_set` yazılır.
Future<void> setImportanceFlow(
  BuildContext context,
  WidgetRef ref,
  Idea idea,
  Importance importance,
) => _guard(context, ref, idea.id, 'importance', () async {
  if (importance == idea.importance) return;
  await ref.read(ideaRepositoryProvider).setImportance(idea.id, importance);
});
