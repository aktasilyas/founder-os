import 'package:founder_os/domain/ideas/violation.dart';
import 'package:founder_os/l10n/app_localizations.dart';

/// Engel metni; web'deki `violationText` ile birebir aynı.
String violationMessage(AppLocalizations l, Violation v) => switch (v) {
  K1Violation() => l.violationK1,
  K2Violation() => l.violationK2,
  K3Violation() => l.violationK3,
  K4Violation(:final hoursLeft) => l.violationK4(hoursLeft),
  K5Violation(:final daysSinceEvidence) =>
    daysSinceEvidence == null
        ? l.violationK5NoEvidence
        : l.violationK5(daysSinceEvidence),
  EvidenceViolation() => l.ruleKanitViolation,
};

/// Kural sayfası başlığı: durumu söyler.
String ruleTitle(AppLocalizations l, Violation v) => switch (v) {
  K1Violation() => l.ruleK1Title,
  K2Violation() => l.ruleK2Title,
  K3Violation() => l.ruleK3Title,
  K4Violation() => l.ruleK4Title,
  K5Violation(:final daysSinceEvidence) =>
    daysSinceEvidence == null
        ? l.ruleK5TitleNoEvidence
        : l.ruleK5Title(daysSinceEvidence),
  EvidenceViolation() => l.ruleKanitTitle,
};

/// Kural sayfası gövdesi: tek paragraf.
String ruleBody(AppLocalizations l, Violation v) => switch (v) {
  K1Violation() => l.ruleK1Body,
  K2Violation() => l.ruleK2Body,
  K3Violation() => l.ruleK3Body,
  K4Violation(:final hoursLeft) => l.ruleK4Body(hoursLeft),
  K5Violation() => l.ruleK5Body,
  EvidenceViolation() => l.ruleKanitBody,
};
