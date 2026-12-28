import 'package:founder_os/domain/experiments/decision.dart';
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

/// Deneyin [now] anındaki etiketi ve tonu. Yalnız gerçek sonuç yeşildir:
/// sentetik ya da kaynağı bilinmeyen başarı `go` tonu almaz. Karar etiketleri
/// burada yoktur (V1-DENEY-2b).
(String, StatusTone) experimentTag(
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
