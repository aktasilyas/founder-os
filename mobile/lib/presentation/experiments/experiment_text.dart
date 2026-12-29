import 'package:founder_os/domain/experiments/decision.dart';
import 'package:founder_os/domain/experiments/decision_options.dart';
import 'package:founder_os/domain/experiments/experiment.dart';
import 'package:founder_os/l10n/app_localizations.dart';
import 'package:founder_os/presentation/common/status_tag.dart';

/// Hipotez türünün Türkçe adı ("Hedef müşteri").
String hypothesisKindText(AppLocalizations l, HypothesisKind kind) =>
    l.hypothesisKind(kind.json);

/// Ölçütün iyi yönünün Türkçe adı ("Yüksek").
String directionText(AppLocalizations l, Direction direction) =>
    l.experimentDirection(direction.json);

/// Sonucun kaynak türünün Türkçe adı ("Gerçek").
String resultSourceText(AppLocalizations l, ResultSource source) =>
    l.experimentResultSource(source.json);

/// Deney kararının Türkçe adı ("Riskle ilerle").
String experimentDecisionText(AppLocalizations l, Decision decision) =>
    l.experimentDecisionName(decision.json);

/// Kapalı deney kararının nedeni ("Önce sonucu yaz.").
String decisionBlockText(AppLocalizations l, DecisionBlock block) =>
    switch (block) {
      DecisionBlock.clock => l.experimentResultClockInvalid,
      DecisionBlock.noResult => l.experimentDecisionNeedsResult,
      DecisionBlock.belowThreshold => l.experimentDecisionBelowThreshold,
      DecisionBlock.notReal => l.experimentDecisionNotReal,
      DecisionBlock.ideaNotGo => l.experimentDecisionIdeaNotGo,
      DecisionBlock.noEvidence => l.experimentDecisionNoEvidence,
      DecisionBlock.notDue => l.experimentDecisionStopLocked,
    };

/// Deneyin [now] anındaki etiketi ve tonu. Verilmiş [decision] sonuçtan ve
/// süreden önce gelir; "Riskle ilerle" başarılı sonuçta da yeşil değildir.
/// Karar yoksa yalnız gerçek sonuç yeşildir: sentetik ya da kaynağı
/// bilinmeyen başarı `go` tonu almaz.
(String, StatusTone) experimentTag(
  AppLocalizations l,
  Experiment e,
  DateTime now, {
  Decision? decision,
}) => switch (decision) {
  null => _resultTag(l, e, now),
  final d => (
    experimentDecisionText(l, d),
    switch (d) {
      Decision.go => StatusTone.go,
      Decision.pivot => StatusTone.neutral,
      Decision.stop => StatusTone.noGo,
      Decision.riskProceed => StatusTone.hold,
    },
  ),
};

(String, StatusTone) _resultTag(
  AppLocalizations l,
  Experiment e,
  DateTime now,
) => switch (resultOutcome(e)) {
  ResultOutcome.success => switch (e.resultSource) {
    ResultSource.real => (l.experimentTagSuccess, StatusTone.go),
    ResultSource.synthetic => (
      l.experimentTagSuccessSynthetic,
      StatusTone.neutral,
    ),
    ResultSource.unknown ||
    null => (l.experimentTagSuccessUnknown, StatusTone.neutral),
  },
  ResultOutcome.stopHit => (l.experimentTagStopHit, StatusTone.noGo),
  ResultOutcome.inconclusive => (l.experimentTagInconclusive, StatusTone.hold),
  ResultOutcome.pending =>
    experimentState(e, now) == ExperimentState.overdue
        ? (l.experimentTagOverdue, StatusTone.hold)
        : (l.experimentTagRunning, StatusTone.research),
};
