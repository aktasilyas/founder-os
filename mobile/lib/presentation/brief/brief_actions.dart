import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:founder_os/domain/brief/brief_repository.dart';
import 'package:founder_os/l10n/app_localizations.dart';
import 'package:founder_os/presentation/brief/brief_providers.dart';
import 'package:founder_os/presentation/brief/import_flow.dart';
import 'package:founder_os/presentation/common/action_error.dart';
import 'package:founder_os/presentation/common/app_buttons.dart';
import 'package:founder_os/presentation/common/rule_sheet.dart';
import 'package:founder_os/presentation/ideas/idea_actions.dart';
import 'package:founder_os/presentation/theme/app_metrics.dart';
import 'package:go_router/go_router.dart';

/// Depo çağrısını sarar; hata fikrin eylem sorununa yazılır (A7 ve A8'in
/// eylem çubuğu gösterir): `BriefStateError` -> bayat uyarı, bulunamadı ->
/// `/fikirler`, diğerleri -> "Bir şey ters gitti (kod)". Başarıda `true`.
Future<bool> _guard(
  BuildContext context,
  WidgetRef ref,
  String ideaId,
  String code,
  Future<bool> Function() body,
) async {
  final issue = ref.read(ideaActionIssueProvider(ideaId).notifier);
  issue.clear();
  try {
    return await body();
  } on Object catch (e) {
    if (!context.mounted) return false;
    switch (mapActionError(e, code: code)) {
      case NotFoundIssue():
        GoRouter.of(context).go('/fikirler');
      case final ActionIssue mapped:
        issue.report(mapped);
    }
    return false;
  }
}

/// "Kabul et": onay sormadan kabul eder (K7: yalnız kullanıcı dokunuşu),
/// "Dosya kabul edildi" bildirir. Fikrin satırı `record.ideaId`'den alınır.
Future<bool> acceptBriefFlow(
  BuildContext context,
  WidgetRef ref,
  BriefRecord record,
) {
  final l = AppLocalizations.of(context);
  final messenger = ScaffoldMessenger.of(context);
  return _guard(context, ref, record.ideaId, 'brief-accept', () async {
    await ref.read(briefRepositoryProvider).accept(record.id);
    showNotice(messenger, l.briefAcceptedNotice);
    return true;
  });
}

/// "Reddet": gerekçe sayfası (gerekçe boşken onay pasif); vazgeçilirse
/// hiçbir şey yazılmaz. Gerekçe bir sonraki isteme eklenir.
Future<bool> rejectBriefFlow(
  BuildContext context,
  WidgetRef ref,
  BriefRecord record,
) => _guard(context, ref, record.ideaId, 'brief-reject', () async {
  final l = AppLocalizations.of(context);
  final reason = await showReasonSheet(
    context,
    title: l.briefRejectTitle,
    body: l.briefRejectBody,
    reasonLabel: l.briefRejectReasonLabel,
    confirmLabel: l.briefReject,
  );
  if (reason == null || !context.mounted) return false;
  await ref.read(briefRepositoryProvider).reject(record.id, reason: reason);
  return true;
});

/// A7 ve A8 alt çubuğu: bekleyen dosyada "Reddet" (ikincil) ve "Kabul et"
/// (birincil); kabul edilmişte "Karar ver" (birincil). Diğer hâllerde boş.
class BriefActions extends ConsumerStatefulWidget {
  const BriefActions({required this.record, this.onRejected, super.key});

  final BriefRecord record;

  /// Ret kaydedildikten sonra (A8 kendini kapatır).
  final VoidCallback? onRejected;

  /// Bu kayıt için çubukta eylem var mı.
  static bool hasActions(BriefRecord? record) =>
      record?.status == BriefStatus.pending ||
      record?.status == BriefStatus.accepted;

  @override
  ConsumerState<BriefActions> createState() => _BriefActionsState();
}

class _BriefActionsState extends ConsumerState<BriefActions> {
  /// Bir eylem sürerken düğmeler pasif (çift dokunma).
  bool _busy = false;

  Future<void> _run(
    Future<bool> Function() action, {
    VoidCallback? done,
  }) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      if (await action()) done?.call();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final record = widget.record;
    switch (record.status) {
      case BriefStatus.pending:
        return Row(
          children: [
            Expanded(
              child: SecondaryButton(
                label: l.briefReject,
                onPressed: _busy
                    ? null
                    : () => _run(
                        () => rejectBriefFlow(context, ref, record),
                        done: widget.onRejected,
                      ),
              ),
            ),
            const SizedBox(width: AppSpacing.inner),
            Expanded(
              child: PrimaryButton(
                label: l.briefAccept,
                onPressed: _busy
                    ? null
                    : () => _run(() => acceptBriefFlow(context, ref, record)),
              ),
            ),
          ],
        );
      case BriefStatus.accepted:
        return PrimaryButton(
          label: l.decide,
          onPressed: () {
            // "Dosya kabul edildi" bildirimi A9'un kaydet düğmesini örtmesin.
            ScaffoldMessenger.of(context).hideCurrentSnackBar();
            context.push('/fikir/${record.ideaId}/karar');
          },
        );
      case BriefStatus.rejected || BriefStatus.expired:
        return const SizedBox.shrink();
    }
  }
}
