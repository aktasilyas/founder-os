import 'package:founder_os/domain/brief/brief_repository.dart';
import 'package:founder_os/l10n/app_localizations.dart';

/// Dosyanın arayüzdeki hâli. Süresi dolmuş dosya "yok" sayılır: yenisi
/// beklenir.
enum BriefPhase { waiting, rejected, pending, accepted }

BriefPhase briefPhase(BriefRecord? record) => switch (record?.status) {
  null || BriefStatus.expired => BriefPhase.waiting,
  BriefStatus.rejected => BriefPhase.rejected,
  BriefStatus.pending => BriefPhase.pending,
  BriefStatus.accepted => BriefPhase.accepted,
};

/// Bu hâlde kullanıcıdan beklenen iş: ajana vermek mi (dosya yok ya da
/// reddedildi), gelen dosyayı incelemek mi.
extension BriefPhaseX on BriefPhase {
  bool get needsAgent =>
      this == BriefPhase.waiting || this == BriefPhase.rejected;
}

/// A1 odak kartındaki dosya durumu satırı.
String briefStatusLine(AppLocalizations l, BriefPhase phase) => switch (phase) {
  BriefPhase.waiting => l.briefWaiting,
  BriefPhase.rejected => l.briefRejectedLine,
  BriefPhase.pending => l.briefArrived,
  BriefPhase.accepted => l.briefAcceptedLine,
};
