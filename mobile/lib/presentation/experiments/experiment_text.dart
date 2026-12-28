import 'package:founder_os/domain/experiments/experiment.dart';
import 'package:founder_os/l10n/app_localizations.dart';

/// Hipotez türünün Türkçe adı ("Hedef müşteri").
String hypothesisKindText(AppLocalizations l, HypothesisKind kind) =>
    l.hypothesisKind(kind.json);

/// Ölçütün iyi yönünün Türkçe adı ("Yüksek").
String directionText(AppLocalizations l, Direction direction) =>
    l.experimentDirection(direction.json);
