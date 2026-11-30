import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:founder_os/domain/brief/brief_repository.dart';
import 'package:founder_os/domain/brief/brief_validation.dart';
import 'package:founder_os/l10n/app_localizations.dart';
import 'package:founder_os/presentation/brief/agent_bridge.dart';
import 'package:founder_os/presentation/brief/import_flow.dart';
import 'package:founder_os/presentation/common/app_buttons.dart';
import 'package:founder_os/presentation/common/load_failure.dart';
import 'package:founder_os/presentation/theme/app_colors.dart';
import 'package:founder_os/presentation/theme/app_metrics.dart';
import 'package:founder_os/presentation/theme/app_motion.dart';
import 'package:founder_os/presentation/theme/app_text_styles.dart';
import 'package:go_router/go_router.dart';

/// A6 · Araştırma dosyasını içe aktar. [initial] verilirse (paylaşımla gelen
/// dosya) sayfa o sonuçla açılır: hata gösterilir.
Future<void> showImportSheet(BuildContext context, {ImportOutcome? initial}) {
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    useSafeArea: true,
    barrierColor: AppColors.of(context).scrim,
    builder: (_) => ImportSheet(initial: initial),
  );
}

class ImportSheet extends ConsumerStatefulWidget {
  const ImportSheet({this.initial, super.key});

  final ImportOutcome? initial;

  @override
  ConsumerState<ImportSheet> createState() => _ImportSheetState();
}

class _ImportSheetState extends ConsumerState<ImportSheet> {
  /// Son çalıştırılan yöntem; "Yeniden dene" bunu yineler, seçenek vurgulanır.
  ImportVia? _method;
  ImportProblem? _problem;

  /// Beklenmeyen hata (depo); "Bir şey ters gitti (brief-import)".
  Object? _failure;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    if (widget.initial case ImportFailed(:final problem)) _problem = problem;
  }

  Future<void> _run(ImportVia via) async {
    if (_busy) return;
    final router = GoRouter.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final l = AppLocalizations.of(context);
    // Vazgeçilen dosya seçimi "Yeniden dene" hedefini ve vurguyu bozmasın.
    final previous = _method;
    setState(() {
      _busy = true;
      _method = via;
    });
    var closed = false;
    try {
      final outcome = await importFromSource(ref, via);
      // Kapanış animasyonundaki sayfa hâlâ `mounted` sayılır; ona gezinme ve
      // setState yapılmaz (yoksa pop alttaki ekranı kapatır).
      final current = mounted && _routeIsCurrent;
      if (outcome case ImportDone(:final ideaId)) {
        if (current) {
          closed = true;
          navigator.pop();
          openImportedIdea(router, ideaId);
        }
        // Veri değişti: sayfa kapanmış olsa da bildirim, await'ten önce
        // yakalanan messenger hâlâ bağlıysa gösterilir. context ve ref
        // yeniden okunmaz.
        if (messenger.mounted) showNotice(messenger, l.importDone);
        return;
      }
      if (!current) return;
      switch (outcome) {
        case null:
          // Dosya seçiminden vazgeçildi: hiçbir şey değişmez.
          setState(() => _method = previous);
        case ImportFailed(:final problem):
          setState(() {
            _problem = problem;
            _failure = null;
          });
        case ImportDone():
          break;
      }
    } on Object catch (e) {
      if (mounted && _routeIsCurrent) {
        setState(() {
          _failure = e;
          _problem = null;
        });
      }
    } finally {
      if (mounted && _routeIsCurrent && !closed) {
        setState(() => _busy = false);
      }
    }
  }

  /// Sayfanın rotası en üstte mi; yalnız `mounted` iken çağrılır.
  bool get _routeIsCurrent => ModalRoute.of(context)?.isCurrent ?? false;

  void _copyIssues(List<BriefIssue> issues) {
    final l = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    ref
        .read(agentBridgeProvider)
        .copyText(issuesForAgent(l, issues))
        .then(
          (_) => showNotice(messenger, l.copied),
          onError: (Object e) {
            debugPrint('copy-issues: $e');
            showNotice(messenger, l.unexpectedError('copy-issues'));
          },
        );
  }

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final l = AppLocalizations.of(context);
    final problem = _problem;
    final failure = _failure;
    final method = _method;
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.screen,
        AppSpacing.inner,
        AppSpacing.screen,
        AppSpacing.l + MediaQuery.paddingOf(context).bottom,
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
                  l.importSheetTitle,
                  style: AppTextStyles.titleM.copyWith(color: c.textPrimary),
                ),
              ),
              IconButton(
                tooltip: l.close,
                style: IconButton.styleFrom(
                  minimumSize: const Size(
                    AppSpacing.minTouch,
                    AppSpacing.minTouch,
                  ),
                ),
                onPressed: _busy ? null : () => Navigator.of(context).pop(),
                icon: Icon(LucideIcons.x, color: c.textPrimary),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.s),
          Row(
            children: [
              Expanded(
                child: _SourceOption(
                  icon: LucideIcons.clipboard,
                  label: l.importFromClipboard,
                  selected: method == ImportVia.clipboard,
                  onTap: _busy ? null : () => _run(ImportVia.clipboard),
                ),
              ),
              const SizedBox(width: AppSpacing.inner),
              Expanded(
                child: _SourceOption(
                  icon: LucideIcons.file_text,
                  label: l.importPickFile,
                  selected: method == ImportVia.file,
                  onTap: _busy ? null : () => _run(ImportVia.file),
                ),
              ),
            ],
          ),
          AnimatedSize(
            duration: AppMotion.of(context),
            curve: AppMotion.curve,
            alignment: Alignment.topCenter,
            child: switch ((problem, failure)) {
              (_, final Object e) => Padding(
                padding: const EdgeInsets.only(top: AppSpacing.m),
                child: LoadFailure(
                  error: e,
                  code: 'brief-import',
                  onRefresh: () => setState(() => _failure = null),
                ),
              ),
              (SchemaProblem(:final issues), _) => Padding(
                padding: const EdgeInsets.only(top: AppSpacing.m),
                child: _IssuesBlock(
                  issues: issues,
                  onCopy: () => _copyIssues(issues),
                  showRetry: method != null,
                  onRetry: method == null || _busy ? null : () => _run(method),
                ),
              ),
              (final ImportProblem p, _) => Padding(
                padding: const EdgeInsets.only(top: AppSpacing.m),
                child: Text(
                  importProblemLine(l, p)!,
                  style: AppTextStyles.body.copyWith(color: c.statusNoGoFg),
                ),
              ),
              _ => const SizedBox(width: double.infinity),
            },
          ),
        ],
      ),
    );
  }
}

/// İçe aktarma kaynağı seçeneği: simge üstte, etiket altta; son kullanılan
/// yöntem vurgulu (A6).
class _SourceOption extends StatelessWidget {
  const _SourceOption({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final radius = BorderRadius.circular(AppRadius.listCard);
    final fg = selected ? c.statusResearchFg : c.textPrimary;
    return Semantics(
      button: true,
      enabled: onTap != null,
      selected: selected,
      child: Material(
        color: selected ? c.statusResearchBg : c.bgField,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: BorderSide(color: selected ? c.accent : c.bgField, width: 1.5),
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: radius,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.s,
              vertical: AppSpacing.m,
            ),
            child: Column(
              children: [
                Icon(icon, size: AppIconSize.l, color: fg),
                const SizedBox(height: AppSpacing.s),
                Text(
                  label,
                  textAlign: TextAlign.center,
                  style: AppTextStyles.body.copyWith(color: fg),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Şema hataları: ret tonunda kutu (başlık, her hata için yol ve mesaj), ipucu
/// ve iki eylem (A6, KAPSAM §5.3).
class _IssuesBlock extends StatelessWidget {
  const _IssuesBlock({
    required this.issues,
    required this.onCopy,
    required this.showRetry,
    required this.onRetry,
  });

  final List<BriefIssue> issues;
  final VoidCallback onCopy;

  /// Paylaşımla gelen sonuçta yinelenecek yöntem yok.
  final bool showRetry;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final l = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            color: c.statusNoGoBg,
            borderRadius: BorderRadius.circular(AppRadius.infoBox),
          ),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.m),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      LucideIcons.triangle_exclamation_point,
                      size: AppIconSize.m,
                      color: c.statusNoGoFg,
                    ),
                    const SizedBox(width: AppSpacing.s),
                    Expanded(
                      child: Text(
                        l.briefIssuesTitle(issues.length),
                        style: AppTextStyles.cardTitle.copyWith(
                          color: c.statusNoGoFg,
                        ),
                      ),
                    ),
                  ],
                ),
                for (final issue in issues) ...[
                  const SizedBox(height: AppSpacing.inner),
                  // Figma A6: yol ve mesaj 12 birim (yol orta kalınlık).
                  if (issue.path.isNotEmpty)
                    Text(
                      issue.path,
                      style: AppTextStyles.label.copyWith(
                        color: c.statusNoGoFg,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  Text(
                    issue.message,
                    style: AppTextStyles.label.copyWith(
                      color: c.textPrimary,
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.inner),
        Text(
          l.briefIssuesHint,
          style: AppTextStyles.label.copyWith(
            color: c.textSecondary,
            fontWeight: FontWeight.w400,
          ),
        ),
        const SizedBox(height: AppSpacing.m),
        Row(
          children: [
            Expanded(
              child: SecondaryButton(label: l.copyIssues, onPressed: onCopy),
            ),
            if (showRetry) ...[
              const SizedBox(width: AppSpacing.inner),
              Expanded(
                child: PrimaryButton(label: l.retry, onPressed: onRetry),
              ),
            ],
          ],
        ),
      ],
    );
  }
}
