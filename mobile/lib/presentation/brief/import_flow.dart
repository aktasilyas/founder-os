import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:founder_os/domain/brief/brief_extraction.dart';
import 'package:founder_os/domain/brief/brief_repository.dart';
import 'package:founder_os/domain/brief/brief_validation.dart';
import 'package:founder_os/domain/brief/research_prompt.dart';
import 'package:founder_os/domain/ideas/idea.dart';
import 'package:founder_os/l10n/app_localizations.dart';
import 'package:founder_os/presentation/brief/agent_bridge.dart';
import 'package:founder_os/presentation/brief/brief_providers.dart';
import 'package:founder_os/presentation/common/clock_provider.dart';
import 'package:go_router/go_router.dart';

/// İçe aktarmanın sonucu.
@immutable
sealed class ImportOutcome {
  const ImportOutcome();
}

/// Dosya [ideaId] fikrine `pending` olarak yazıldı (açık ekrandaki fikir
/// olmayabilir).
final class ImportDone extends ImportOutcome {
  const ImportDone(this.ideaId);

  final String ideaId;
}

/// Hiçbir şey yazılmadı; neden [problem].
final class ImportFailed extends ImportOutcome {
  const ImportFailed(this.problem);

  final ImportProblem problem;
}

/// İçe aktarmanın neden olmadığı. `SchemaProblem` hata kutusunda, diğerleri
/// tek satırda gösterilir (KAPSAM §5.3).
@immutable
sealed class ImportProblem {
  const ImportProblem();
}

final class ClipboardEmpty extends ImportProblem {
  const ClipboardEmpty();
}

final class FileUnreadable extends ImportProblem {
  const FileUnreadable();
}

final class ShareUnreadable extends ImportProblem {
  const ShareUnreadable();
}

/// Metinden JSON çıkarılamadı (boş, blok yok, bozuk JSON, 1 MB'tan büyük).
final class ExtractionProblem extends ImportProblem {
  const ExtractionProblem(this.e);

  final Extraction e;
}

/// Şema ya da iş kuralı hataları (alan yolu ve mesaj).
final class SchemaProblem extends ImportProblem {
  const SchemaProblem(this.issues);

  final List<BriefIssue> issues;
}

/// Metni çıkarır, doğrular ve kaydeder. Depo hataları (beklenmeyen) çağırana
/// geçer.
Future<ImportOutcome> importBrief(
  WidgetRef ref, {
  required String raw,
  required ImportVia via,
}) async {
  final extraction = extractBriefJson(raw);
  if (extraction is! Extracted) {
    return ImportFailed(ExtractionProblem(extraction));
  }
  final result = await ref
      .read(briefRepositoryProvider)
      .submit(extraction.json, via: via);
  return switch (result) {
    Submitted(:final ideaId) => ImportDone(ideaId),
    SubmitRejected(:final issues) => ImportFailed(SchemaProblem(issues)),
  };
}

/// Panodan ya da dosya seçiciden okuyup içe aktarır. Dosya seçiminden
/// vazgeçilirse `null`. Seçicinin boyut hatası `extractBriefJson` sınırıyla
/// aynı metni verir.
Future<ImportOutcome?> importFromSource(WidgetRef ref, ImportVia via) async {
  final bridge = ref.read(agentBridgeProvider);
  switch (via) {
    case ImportVia.clipboard:
      final text = await bridge.readClipboardText();
      if (text == null) return const ImportFailed(ClipboardEmpty());
      return importBrief(ref, raw: text, via: via);
    case ImportVia.file:
      final PickedFile? picked;
      try {
        picked = await bridge.pickJsonFile();
      } on PickedFileTooLarge {
        return const ImportFailed(ExtractionProblem(TooLarge()));
      } on PickedFileUnreadable {
        return const ImportFailed(FileUnreadable());
      }
      if (picked == null) return null;
      return importBrief(ref, raw: picked.text, via: via);
    case ImportVia.share:
      // Paylaşım içeriği köprüden gelir (Görev 8); burada okunacak kaynak yok.
      throw ArgumentError.value(via, 'via', 'share is not a pull source');
  }
}

/// Tek satırlık hata metni; `SchemaProblem` için `null` (kutuda gösterilir).
String? importProblemLine(AppLocalizations l, ImportProblem problem) =>
    switch (problem) {
      ClipboardEmpty() => l.importClipboardEmpty,
      FileUnreadable() => l.importFileUnreadable,
      ShareUnreadable() => l.importShareUnreadable,
      ExtractionProblem(:final e) => switch (e) {
        TooLarge() => l.importTooLarge,
        EmptyInput() => l.importEmpty,
        NoJsonBlock() => l.importNoJsonBlock,
        InvalidJson() || Extracted() => l.importInvalidJson,
      },
      SchemaProblem() => null,
    };

/// "Hataları kopyala" metni (KAPSAM §5.3). Kök hatada (boş yol) yalnız mesaj.
String issuesForAgent(AppLocalizations l, List<BriefIssue> issues) => [
  l.briefIssuesForAgent(issues.length),
  for (final i in issues)
    i.path.isEmpty ? '- ${i.message}' : '- ${i.path}: ${i.message}',
].join('\n');

/// Kısa bildirim (kopyalandı, içe aktarıldı). Kural engeli bununla
/// gösterilmez (AGENTS §11.1).
void showNotice(ScaffoldMessengerState messenger, String text) {
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text)));
}

/// İçe alınan dosyanın fikrine gider. Zaten o fikrin detayındaysa yerinde
/// kalır; değilse detay üste açılır (geri, önceki ekrana döner).
void openImportedIdea(GoRouter router, String ideaId) {
  final target = '/fikir/$ideaId';
  if (router.routerDelegate.currentConfiguration.uri.path == target) return;
  router.push(target);
}

/// "Ajana ver": istemi kurar (bu turda reddedilmiş dosya varsa gerekçesiyle),
/// önce panoya kopyalar, sonra paylaşım sayfasını açar (KAPSAM §5.1).
Future<void> handToAgent(BuildContext context, WidgetRef ref, Idea idea) async {
  final l = AppLocalizations.of(context);
  final messenger = ScaffoldMessenger.of(context);
  final bridge = ref.read(agentBridgeProvider);
  final String prompt;
  try {
    final template = await ref.read(researchPromptTemplateProvider.future);
    final current = await ref.read(briefRepositoryProvider).current(idea.id);
    prompt = buildResearchPrompt(
      template,
      ResearchPromptInput(
        ideaId: idea.id,
        title: idea.title,
        importance: idea.importance.value,
        pitch: idea.pitch,
        researchStartedAt:
            idea.researchStartedAt ?? ref.read(clockProvider).now(),
        previousRejectReason: current?.status == BriefStatus.rejected
            ? current?.rejectReason
            : null,
      ),
    );
    await bridge.copyText(prompt);
  } on Object catch (e) {
    if (kDebugMode) debugPrint('hand-to-agent: $e');
    showNotice(messenger, l.unexpectedError('hand-to-agent'));
    return;
  }
  showNotice(messenger, l.copied);
  try {
    await bridge.shareText(prompt);
  } on Object catch (e) {
    // Metin panoda; paylaşım sayfası açılamasa da yapıştırılabilir.
    if (kDebugMode) debugPrint('hand-to-agent share: $e');
  }
}
