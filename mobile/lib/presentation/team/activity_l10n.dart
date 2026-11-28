import 'package:founder_os/domain/team/activity_text.dart';
import 'package:founder_os/l10n/app_localizations.dart';

/// Komut metninin domain'deki üst sınırı; doluysa kısaltılmış olabilir.
const _commandLimit = 40;

/// [ActivityText]'in Türkçe cümlesi. [role] (rolün görünen adı) verilirse
/// cümle "Geliştirici testleri çalıştırıyor" biçiminde ondan sonra gelir ve
/// ilk harf Türkçe kurallarla küçülür (dosya adıyla başlayan cümlede dosya
/// adına dokunulmaz).
String activitySentence(AppLocalizations l, ActivityText a, {String? role}) {
  final sentence = _sentence(l, a);
  if (role == null || role.isEmpty) return sentence;
  return l.activityWithRole(role, _lowerFirst(a, sentence));
}

/// Cümlenin bir başka metnin ardına eklenen biçimi: ilk harf
/// [activitySentence]'taki kurallarla küçülür ("Not Defteri · testleri
/// çalıştırıyor").
String activityClause(AppLocalizations l, ActivityText a) =>
    _lowerFirst(a, _sentence(l, a));

String _sentence(AppLocalizations l, ActivityText a) {
  final now = a.tense == ActivityTense.present;
  final arg = a.arg ?? '';
  return switch (a.kind) {
    ActivityKind.webSearch =>
      now ? l.activityWebSearchNow(arg) : l.activityWebSearch(arg),
    ActivityKind.webFetch =>
      now ? l.activityWebFetchNow(arg) : l.activityWebFetch(arg),
    ActivityKind.fileRead =>
      now ? l.activityFileReadNow(arg) : l.activityFileRead(arg),
    ActivityKind.fileWrite =>
      now ? l.activityFileWriteNow(arg) : l.activityFileWrite(arg),
    ActivityKind.fileEdit =>
      now ? l.activityFileEditNow(arg) : l.activityFileEdit(arg),
    ActivityKind.fileSearch =>
      now ? l.activityFileSearchNow : l.activityFileSearch,
    ActivityKind.testsRun => now ? l.activityTestsRunNow : l.activityTestsRun,
    ActivityKind.analyzeRun =>
      now ? l.activityAnalyzeRunNow : l.activityAnalyzeRun,
    ActivityKind.projectCreated =>
      now ? l.activityProjectCreatedNow : l.activityProjectCreated,
    ActivityKind.packagesFetched =>
      now ? l.activityPackagesFetchedNow : l.activityPackagesFetched,
    ActivityKind.packagesVerified => l.activityPackagesVerified,
    ActivityKind.codeFormatted =>
      now ? l.activityCodeFormattedNow : l.activityCodeFormatted,
    ActivityKind.commandRun => _command(l, arg, now),
    ActivityKind.denied => l.activityDenied(arg),
    ActivityKind.testsPassed => l.activityTestsPassed,
    ActivityKind.testsFailed => l.activityTestsFailed,
    ActivityKind.analyzePassed => l.activityAnalyzePassed,
    ActivityKind.analyzeFailed => l.activityAnalyzeFailed,
    ActivityKind.stageFinished => switch (arg) {
      'research' => l.activityResearchFinished,
      'scope' => l.activityScopeFinished,
      'plan' => l.activityPlanFinished,
      'develop' => l.activityDevelopFinished,
      'review' => l.activityReviewFinished,
      _ => arg,
    },
    ActivityKind.specWritten =>
      arg.isEmpty ? l.activitySpecWrittenBare : l.activitySpecWritten(arg),
    ActivityKind.featureMerged => l.activityFeatureMerged(arg),
    ActivityKind.awaitingGate => switch (arg) {
      'birlestirme' => l.activityAwaitingMerge,
      'plan' => l.activityAwaitingPlan,
      _ => l.activityAwaitingScope,
    },
    ActivityKind.userApproved => switch (arg) {
      'birlestirme' => l.activityApprovedMerge,
      'plan' => l.activityApprovedPlan,
      _ => l.activityApprovedScope,
    },
    ActivityKind.userRejected => switch (arg) {
      'birlestirme' => l.activityRejectedMerge,
      'plan' => l.activityRejectedPlan,
      _ => l.activityRejectedScope,
    },
    ActivityKind.userRevised =>
      arg.isEmpty ? l.activityRevised : l.activityRevisedNote(arg),
    ActivityKind.raw => arg,
  };
}

String _command(AppLocalizations l, String arg, bool now) {
  final shown = arg.runes.length >= _commandLimit
      ? l.activityTruncated(arg)
      : arg;
  return now ? l.activityCommandRunNow(shown) : l.activityCommandRun(shown);
}

/// Cümleyi rolün arkasına katarken ilk harfi küçültür. Cümle dosya ya da
/// madde adıyla başlıyorsa dokunulmaz; ham metinde ikinci harf de büyükse
/// (kısaltma: "API ...") dokunulmaz.
String _lowerFirst(ActivityText a, String s) {
  if (s.isEmpty) return s;
  const startsWithArg = {
    ActivityKind.fileRead,
    ActivityKind.fileWrite,
    ActivityKind.fileEdit,
    ActivityKind.featureMerged,
  };
  if (startsWithArg.contains(a.kind)) return s;
  final runes = s.runes.toList();
  if (a.kind == ActivityKind.raw && runes.length > 1) {
    final second = String.fromCharCode(runes[1]);
    if (second != second.toLowerCase()) return s;
  }
  return lowerFirstTr(s);
}

/// İlk harfi Türkçe kuralla küçültür ("I" -> "ı", "İ" -> "i").
String lowerFirstTr(String s) {
  if (s.isEmpty) return s;
  final runes = s.runes.toList();
  final first = String.fromCharCode(runes.first);
  final lower = switch (first) {
    'I' => '\u0131',
    '\u0130' => 'i',
    _ => first.toLowerCase(),
  };
  return lower + String.fromCharCodes(runes.skip(1));
}
