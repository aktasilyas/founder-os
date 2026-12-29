import 'package:collection/collection.dart';
import 'package:founder_os/domain/evidence/evidence.dart';
import 'package:founder_os/domain/experiments/decision.dart';
import 'package:founder_os/domain/experiments/experiment.dart';
import 'package:founder_os/domain/ideas/idea.dart';
import 'package:founder_os/domain/ideas/idea_status.dart';
import 'package:founder_os/l10n/app_localizations.dart';
import 'package:founder_os/presentation/common/format.dart';
import 'package:founder_os/presentation/common/importance_dots.dart';
import 'package:founder_os/presentation/experiments/experiment_text.dart';
import 'package:founder_os/presentation/ideas/widgets/verdict_selector.dart';

String _text(Map<String, Object?> payload, String key) {
  final v = payload[key];
  return v is String ? v : '';
}

/// Olay kaydı satırının metni. Bilinmeyen tip ya da bozuk payload tipin
/// kendisini döndürür.
String eventText(AppLocalizations l, IdeaEvent e) {
  final p = e.payload;
  switch (e.type) {
    case 'idea.captured':
      return l.evCaptured;
    case 'idea.importance_set':
      final raw = p['importance'];
      final importance = Importance.values.firstWhereOrNull(
        (i) => i.value == raw,
      );
      if (importance == null) return e.type;
      return l.evImportance(importanceKey(importance));
    case 'research.started':
      return l.evResearch;
    case 'limit.overridden':
      return l.evOverride(_text(p, 'rule'), _text(p, 'reason'));
    case 'idea.decided':
      final verdict = Verdict.values.firstWhereOrNull(
        (v) => v.dbValue == p['verdict'],
      );
      if (verdict == null) return e.type;
      return l.evDecided(verdictLabel(l, verdict));
    case 'idea.reopened':
      return l.evReopened(_text(p, 'reason'));
    case 'brief.submitted':
      return l.evBriefSubmitted;
    case 'brief.accepted':
      return l.evBriefAccepted;
    case 'brief.rejected':
      final reason = _text(p, 'reason').trim();
      if (reason.isEmpty) return l.evBriefRejected;
      return l.evBriefRejectedReason(reason);
    case 'idea_evidence.added':
      final polarity = Polarity.values.firstWhereOrNull(
        (v) => v.json == p['polarity'],
      );
      if (polarity == null) return e.type;
      return l.evEvidenceAdded(polarity.json);
    case 'idea_evidence.imported':
      final added = p['added'];
      final skipped = p['skipped'];
      if (added is! int || skipped is! int) return e.type;
      return l.evEvidenceImported(added, skipped);
    case 'hypothesis.added':
      final kind = HypothesisKind.values.firstWhereOrNull(
        (v) => v.json == p['kind'],
      );
      if (kind == null) return e.type;
      return l.evHypothesisAdded(hypothesisKindText(l, kind));
    case 'experiment.added':
      return l.evExperimentAdded;
    case 'experiment.result_recorded':
      final source = ResultSource.values.firstWhereOrNull(
        (v) => v.json == p['source'],
      );
      if (source == null) return e.type;
      return l.evExperimentResult(resultSourceText(l, source));
    case 'experiment.decided':
      final decision = Decision.values.firstWhereOrNull(
        (v) => v.json == p['decision'],
      );
      if (decision == null) return e.type;
      return l.experimentDecisionEvent(experimentDecisionText(l, decision));
    default:
      return e.type;
  }
}

bool _sameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

/// Yerel gün farkı: 0 bugün, 1 dün, başka değerde null.
int? _dayOffset(DateTime at, DateTime now) {
  final a = at.toLocal();
  final n = now.toLocal();
  if (_sameDay(a, n)) return 0;
  if (_sameDay(a, DateTime(n.year, n.month, n.day - 1))) return 1;
  return null;
}

/// Cümle içi zaman: "bugün 20:05", "dün 20:05", "20 Kasım 2026 20:05".
String whenText(AppLocalizations l, DateTime at, DateTime now) {
  final time = clockTime(at);
  return switch (_dayOffset(at, now)) {
    0 => l.whenToday(time),
    1 => l.whenYesterday(time),
    _ => l.whenDate(shortDate(at), time),
  };
}

/// Geçmiş satırının zaman sütunu: "Bugün 20:05", "Dün 20:05", tarih ve saat.
String historyTime(AppLocalizations l, DateTime at, DateTime now) {
  final time = clockTime(at);
  return switch (_dayOffset(at, now)) {
    0 => l.historyToday(time),
    1 => l.historyYesterday(time),
    _ => l.whenDate(shortDate(at), time),
  };
}
