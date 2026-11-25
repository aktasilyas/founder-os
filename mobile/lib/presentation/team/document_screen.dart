import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:founder_os/l10n/app_localizations.dart';
import 'package:founder_os/presentation/brief/agent_bridge.dart';
import 'package:founder_os/presentation/common/screen_header.dart';
import 'package:founder_os/presentation/theme/app_colors.dart';
import 'package:founder_os/presentation/theme/app_metrics.dart';
import 'package:founder_os/presentation/theme/app_text_styles.dart';

/// P4'e giden belge: başlık ("Kapsam", "İleti", "Hata" …) ve Markdown gövde.
/// Rotaya `extra` ile verilir.
@immutable
class ProjectDocument {
  const ProjectDocument({required this.title, required this.body});

  final String title;
  final String body;
}

/// P4 · Belge: Markdown gövde, seçilebilir; bağlantılar dış tarayıcıda açılır,
/// görseller indirilmez (yalnız alt metni görünür). Sağ üstte kopyala.
class DocumentScreen extends ConsumerWidget {
  const DocumentScreen({required this.document, super.key});

  /// Rota `extra`'sız açıldıysa (ör. süreç yeniden başladı) null.
  final ProjectDocument? document;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = AppColors.of(context);
    final l = AppLocalizations.of(context);
    final doc = document;
    final top = MediaQuery.paddingOf(context).top + AppSpacing.xs;
    return Scaffold(
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(
              AppSpacing.screen,
              top,
              AppSpacing.screen,
              AppSpacing.s,
            ),
            child: ScreenHeader(
              title: doc?.title ?? '',
              trailing: doc == null
                  ? null
                  : IconButton(
                      tooltip: l.documentCopy,
                      style: IconButton.styleFrom(
                        minimumSize: const Size(
                          AppSpacing.minTouch,
                          AppSpacing.minTouch,
                        ),
                        backgroundColor: c.bgCard,
                      ),
                      onPressed: () => _copy(context, ref, doc.body),
                      icon: Icon(LucideIcons.copy, color: c.textPrimary),
                    ),
            ),
          ),
          Expanded(
            child: doc == null
                ? Padding(
                    padding: const EdgeInsets.all(AppSpacing.screen),
                    child: Text(
                      l.documentMissing,
                      textAlign: TextAlign.center,
                      style: AppTextStyles.body.copyWith(
                        color: c.textSecondary,
                      ),
                    ),
                  )
                : Markdown(
                    data: doc.body,
                    selectable: true,
                    padding: EdgeInsets.fromLTRB(
                      AppSpacing.screen,
                      AppSpacing.s,
                      AppSpacing.screen,
                      AppSpacing.l + MediaQuery.paddingOf(context).bottom,
                    ),
                    styleSheet: documentStyleSheet(context),
                    onTapLink: (text, href, title) => _open(ref, href),
                    imageBuilder: (uri, title, alt) => Text(
                      alt ?? '',
                      style: AppTextStyles.bodySmall.copyWith(
                        color: c.textMuted,
                      ),
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Future<void> _copy(BuildContext context, WidgetRef ref, String body) async {
    final messenger = ScaffoldMessenger.of(context);
    final copied = AppLocalizations.of(context).documentCopied;
    await ref.read(agentBridgeProvider).copyText(body);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(copied)));
  }

  void _open(WidgetRef ref, String? href) {
    final uri = href == null ? null : Uri.tryParse(href);
    // Köprü yalnız tam http(s) adresi açar; diğerlerini sessizce reddeder.
    if (uri != null) ref.read(agentBridgeProvider).openExternal(uri);
  }
}

/// Belge görünümü: tema yazı stilleri ve renkleri.
MarkdownStyleSheet documentStyleSheet(BuildContext context) {
  final c = AppColors.of(context);
  final body = AppTextStyles.body.copyWith(color: c.textPrimary);
  return MarkdownStyleSheet(
    p: body,
    h1: AppTextStyles.titleL.copyWith(color: c.textPrimary),
    h2: AppTextStyles.titleM.copyWith(color: c.textPrimary),
    h3: AppTextStyles.focusTitle.copyWith(color: c.textPrimary),
    h4: AppTextStyles.cardTitle.copyWith(color: c.textPrimary),
    h5: AppTextStyles.cardTitle.copyWith(color: c.textPrimary),
    h6: AppTextStyles.cardTitle.copyWith(color: c.textSecondary),
    strong: body.copyWith(fontWeight: FontWeight.w700),
    em: body.copyWith(fontStyle: FontStyle.italic),
    a: body.copyWith(
      color: c.accentStrong,
      decoration: TextDecoration.underline,
    ),
    code: AppTextStyles.bodySmall.copyWith(
      color: c.textPrimary,
      backgroundColor: c.bgField,
    ),
    codeblockDecoration: BoxDecoration(
      color: c.bgField,
      borderRadius: BorderRadius.circular(AppRadius.field),
    ),
    codeblockPadding: const EdgeInsets.all(AppSpacing.inner),
    blockquote: body.copyWith(color: c.textSecondary),
    blockquoteDecoration: BoxDecoration(
      color: c.bgField,
      borderRadius: BorderRadius.circular(AppRadius.field),
    ),
    blockquotePadding: const EdgeInsets.all(AppSpacing.inner),
    listBullet: body,
    tableHead: body.copyWith(fontWeight: FontWeight.w600),
    tableBody: body,
    tableBorder: TableBorder.all(color: c.line),
    horizontalRuleDecoration: BoxDecoration(
      border: Border(top: BorderSide(color: c.line)),
    ),
    blockSpacing: AppSpacing.inner,
    h1Padding: const EdgeInsets.only(top: AppSpacing.s),
    h2Padding: const EdgeInsets.only(top: AppSpacing.s),
  );
}
