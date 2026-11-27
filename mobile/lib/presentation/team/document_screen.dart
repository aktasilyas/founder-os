import 'package:collection/collection.dart';
import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:founder_os/domain/team/activity_text.dart';
import 'package:founder_os/domain/team/doc_summary.dart';
import 'package:founder_os/domain/team/team_event.dart';
import 'package:founder_os/domain/team/team_job.dart';
import 'package:founder_os/domain/team/team_project.dart';
import 'package:founder_os/l10n/app_localizations.dart';
import 'package:founder_os/presentation/brief/agent_bridge.dart';
import 'package:founder_os/presentation/common/clock_provider.dart';
import 'package:founder_os/presentation/common/format.dart';
import 'package:founder_os/presentation/common/screen_header.dart';
import 'package:founder_os/presentation/common/status_tag.dart';
import 'package:founder_os/presentation/team/team_text.dart';
import 'package:founder_os/presentation/team/widgets/agent_avatar.dart';
import 'package:founder_os/presentation/team/widgets/detail_card.dart';
import 'package:founder_os/presentation/theme/app_colors.dart';
import 'package:founder_os/presentation/theme/app_metrics.dart';
import 'package:founder_os/presentation/theme/app_text_styles.dart';

/// D7'ye giden belge: başlık ("Kapsam", "İleti", "Hata" …), Markdown gövde ve
/// varsa üst bilgi (yazan, proje, saat, aşama). Rotaya `extra` ile verilir.
@immutable
class ProjectDocument {
  const ProjectDocument({
    required this.title,
    required this.body,
    this.agent,
    this.stage,
    this.projectName,
    this.writtenAt,
  });

  final String title;
  final String body;

  /// Yazan ajan (olaydaki ad); null ise üst bilgi satırı çizilmez.
  final String? agent;

  /// Kapsam belgesinde öneri, inceleme belgesinde hüküm etiketi gösterilir.
  final TeamStage? stage;
  final String? projectName;
  final DateTime? writtenAt;
}

/// Dokununca D7'yi açan olaylar: `message`, `result`, `error`.
bool opensDocument(TeamEvent e) =>
    e.type == TeamEventType.message ||
    e.type == TeamEventType.result ||
    e.type == TeamEventType.error;

/// Olayın belgesi: `result` işin belgesi (yoksa olay metni), `message` "İleti",
/// `error` "Hata". Belgesi olmayan olayda null.
ProjectDocument? documentForEvent(
  AppLocalizations l,
  TeamProject project,
  TeamEvent e,
) {
  switch (e.type) {
    case TeamEventType.message:
      return ProjectDocument(
        title: l.documentMessage,
        body: e.text,
        agent: e.agent,
        projectName: project.name,
        writtenAt: e.ts,
      );
    case TeamEventType.error:
      return ProjectDocument(
        title: l.documentError,
        body: e.text,
        agent: e.agent,
        projectName: project.name,
        writtenAt: e.ts,
      );
    case TeamEventType.result:
      final job = project.jobs.firstWhereOrNull((j) => j.id == e.jobId);
      final stage = job?.stage ?? e.stage;
      final result = job?.result?.trim();
      final agent = stageAgent(stage);
      return ProjectDocument(
        title: documentTitle(l, stage),
        body: result == null || result.isEmpty ? e.text : result,
        agent: agent == bridgeAgent ? e.agent : agent,
        stage: stage,
        projectName: project.name,
        writtenAt: e.ts,
      );
    case TeamEventType.status ||
        TeamEventType.tool ||
        TeamEventType.gate ||
        TeamEventType.unknown:
      return null;
  }
}

/// İşin belgesi (`result`); boşsa null.
ProjectDocument? documentForJob(
  AppLocalizations l,
  TeamProject project,
  TeamJob job,
) {
  final result = job.result?.trim();
  if (result == null || result.isEmpty) return null;
  return ProjectDocument(
    title: documentTitle(l, job.stage),
    body: job.result!,
    agent: stageAgent(job.stage),
    stage: job.stage,
    projectName: project.name,
    writtenAt: job.updatedAt,
  );
}

/// D7 · Belge: üst bilgi (yazan rol, proje ve saat, varsa öneri ya da hüküm)
/// ve beyaz kartta Markdown gövde, seçilebilir; bağlantılar dış tarayıcıda
/// açılır, görseller indirilmez (yalnız alt metni görünür). Sağ üstte kopyala.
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
      backgroundColor: c.bgPage,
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
                : SingleChildScrollView(
                    padding: EdgeInsets.fromLTRB(
                      AppSpacing.screen,
                      AppSpacing.s,
                      AppSpacing.screen,
                      AppSpacing.l + MediaQuery.paddingOf(context).bottom,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (doc.agent != null) ...[
                          _Byline(doc: doc),
                          const SizedBox(height: AppSpacing.inner),
                        ],
                        DetailCard(
                          radius: AppRadius.card,
                          padding: const EdgeInsets.all(AppSpacing.cardPadding),
                          child: MarkdownBody(
                            data: doc.body,
                            selectable: true,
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

/// Üst bilgi: avatar 32, `<Rol> yazdı`, `<Proje> · <tarih saat>`, sağda varsa
/// öneri ya da hüküm etiketi.
class _Byline extends ConsumerWidget {
  const _Byline({required this.doc});

  final ProjectDocument doc;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = AppColors.of(context);
    final l = AppLocalizations.of(context);
    final agent = doc.agent!;
    final at = doc.writtenAt;
    final when = at == null
        ? null
        : sameLocalDay(at, ref.read(clockProvider).now())
        ? l.documentToday(clockTime(at))
        : dayTime(at);
    final name = doc.projectName;
    final meta = switch ((name, when)) {
      (final String n, final String w) => l.teamDotPair(n, w),
      (final String n, null) => n,
      (null, final String w) => w,
      (null, null) => null,
    };
    final tag = _tag(l, doc);
    return Row(
      children: [
        AgentAvatar(agent: agent, size: AppAvatar.decision),
        const SizedBox(width: AppSpacing.titleGap),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l.documentWrittenBy(agentName(l, agent)),
                style: AppTextStyles.cardTitle.copyWith(color: c.textPrimary),
              ),
              if (meta != null)
                Text(
                  meta,
                  style: AppTextStyles.chip.copyWith(
                    color: c.textMuted,
                    fontWeight: FontWeight.w400,
                  ),
                ),
            ],
          ),
        ),
        if (tag != null) ...[
          const SizedBox(width: AppSpacing.s),
          StatusTag(label: tag.$1, tone: tag.$2, small: true),
        ],
      ],
    );
  }

  (String, StatusTone)? _tag(AppLocalizations l, ProjectDocument doc) {
    switch (doc.stage) {
      case TeamStage.scope:
        return switch (scopeSummary(doc.body).recommendation) {
          Recommendation.go => (l.documentRecommendationGo, StatusTone.go),
          Recommendation.noGo => (
            l.documentRecommendationNoGo,
            StatusTone.noGo,
          ),
          Recommendation.unclear => (
            l.documentRecommendationUnclear,
            StatusTone.hold,
          ),
          null => null,
        };
      case TeamStage.review:
        return switch (mergeSummary(reviewMarkdown: doc.body).verdict) {
          Verdict.mergeable => (l.documentVerdictMergeable, StatusTone.go),
          Verdict.needsFix => (l.documentVerdictNeedsFix, StatusTone.hold),
          null => null,
        };
      default:
        return null;
    }
  }
}

/// Belge görünümü (D7): başlıklar 15 SemiBold `textPrimary`, paragraflar 13
/// `textSecondary`, bağlantılar `accent`.
MarkdownStyleSheet documentStyleSheet(BuildContext context) {
  final c = AppColors.of(context);
  final body = AppTextStyles.bodySmall.copyWith(color: c.textSecondary);
  final heading = AppTextStyles.cardTitle.copyWith(color: c.textPrimary);
  return MarkdownStyleSheet(
    p: body,
    h1: heading,
    h2: heading,
    h3: heading,
    h4: heading,
    h5: heading,
    h6: heading,
    strong: body.copyWith(fontWeight: FontWeight.w700),
    em: body.copyWith(fontStyle: FontStyle.italic),
    a: body.copyWith(color: c.accent, decoration: TextDecoration.underline),
    code: AppTextStyles.bodySmall.copyWith(
      color: c.textPrimary,
      backgroundColor: c.bgField,
    ),
    codeblockDecoration: BoxDecoration(
      color: c.bgField,
      borderRadius: BorderRadius.circular(AppRadius.field),
    ),
    codeblockPadding: const EdgeInsets.all(AppSpacing.inner),
    blockquote: body,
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
    h1Padding: const EdgeInsets.only(top: AppSpacing.xs),
    h2Padding: const EdgeInsets.only(top: AppSpacing.xs),
    h3Padding: const EdgeInsets.only(top: AppSpacing.xs),
  );
}
