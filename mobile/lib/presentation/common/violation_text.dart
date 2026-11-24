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
};

/// Kural sayfası başlığı.
String ruleTitle(AppLocalizations l, Violation v) => switch (v) {
  K1Violation() => l.ruleK1Title,
  K2Violation() => l.ruleK2Title,
  K3Violation() => l.ruleK3Title,
  K4Violation() => l.ruleK4Title,
  K5Violation() => l.ruleK5Title,
};

/// Kuralın neden var olduğunu anlatan kısa cümle.
String ruleWhy(AppLocalizations l, Violation v) => switch (v) {
  K1Violation() => l.ruleK1Why,
  K2Violation() => l.ruleK2Why,
  K3Violation() => l.ruleK3Why,
  K4Violation() => l.ruleK4Why,
  K5Violation() => l.ruleK5Why,
};
