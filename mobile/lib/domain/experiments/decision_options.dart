import 'dart:collection';

import 'package:meta/meta.dart';

import 'package:founder_os/domain/evidence/evidence.dart';
import 'package:founder_os/domain/experiments/decision.dart';
import 'package:founder_os/domain/experiments/experiment.dart';
import 'package:founder_os/domain/ideas/idea_status.dart';

// Deney kararının seçenekleri: hangi karar açık, kapalı olan neden kapalı ve
// `go` hangi kanıtlara dayanabilir. Seçeneği yalnız `allowedDecisions` açar;
// neden yalnız açıklamadır ve hiçbir kararı açmaz.

/// Kapalı kararın nedeni. Metni ekran üretir.
enum DecisionBlock {
  /// Şimdiki an deneyin ya da sonucun kaydından önce.
  clock,

  /// Sonuç yazılmamış.
  noResult,

  /// Sonuç başarı eşiğini karşılamıyor.
  belowThreshold,

  /// Sonuç gerçek ve kaynaklı değil.
  notReal,

  /// Fikir güncel olarak GO değil.
  ideaNotGo,

  /// `go` için uygun kanıt yok.
  noEvidence,

  /// Sonuç yok ve deneyin son günü geçmedi.
  notDue,
}

/// Bir deneyin karar seçenekleri; [open] ile [closed] birlikte her kararı tam
/// bir kez içerir.
@immutable
final class DecisionOptions {
  DecisionOptions._({
    required Set<Decision> open,
    required Map<Decision, DecisionBlock> closed,
    required List<Evidence> goEvidence,
  }) : open = UnmodifiableSetView(open),
       closed = UnmodifiableMapView(closed),
       goEvidence = UnmodifiableListView(goEvidence);

  /// Verilebilen kararlar.
  final Set<Decision> open;

  /// Kapalı kararlar ve ilk uyan nedenleri.
  final Map<Decision, DecisionBlock> closed;

  /// `go` için uygun kanıtlar: güçlü, sonra orta; eşitlikte yeni gözlem önde,
  /// sonra kimlik.
  final List<Evidence> goEvidence;
}

// Kural sahip kimliği ister, `Evidence` ve `Experiment` taşımaz: iki tarafa
// aynı sabit verilir. Asıl sahip denetimi karar yazılırken depodadır.
const String _owner = 'owner';

/// [now] anındaki karar seçenekleri. [ideaId] deneyin hipotezinin fikri,
/// [evidence] o fikrin kanıtlarıdır. Kararı verilmiş deney için çağrılmaz.
DecisionOptions decisionOptions({
  required Experiment experiment,
  required String ideaId,
  required IdeaStatus ideaStatus,
  required List<Evidence> evidence,
  required DateTime now,
}) {
  Set<Decision> allowed([Evidence? ev]) => allowedDecisions(
    DecisionContext(
      ownerId: _owner,
      experiment: experiment,
      ideaId: ideaId,
      ideaStatus: ideaStatus,
      evidence: ev == null
          ? null
          : DecisionEvidence(
              ownerId: _owner,
              ideaId: ev.ideaId,
              kind: ev.kind,
              polarity: ev.polarity,
              strength: ev.strength,
              observedAt: ev.observedAt,
            ),
    ),
    now: now,
  );

  final fit = [
    for (final ev in evidence)
      if (allowed(ev).contains(Decision.go)) ev,
  ]..sort(_byStrengthThenNewest);
  // Kanıt yalnız `go`yu etkiler; öteki kararlar kanıtsız çağrıdan gelir.
  final open = {if (fit.isNotEmpty) Decision.go, ...allowed()};
  return DecisionOptions._(
    open: open,
    closed: {
      for (final d in Decision.values)
        if (!open.contains(d)) d: _block(d, open, experiment, ideaStatus),
    },
    goEvidence: fit,
  );
}

int _byStrengthThenNewest(Evidence a, Evidence b) {
  final s = strengthWeight(b.strength).compareTo(strengthWeight(a.strength));
  if (s != 0) return s;
  final o = b.observedAt.compareTo(a.observedAt);
  return o != 0 ? o : a.id.compareTo(b.id);
}

/// Kapalı [d] kararının ilk uyan nedeni.
DecisionBlock _block(
  Decision d,
  Set<Decision> open,
  Experiment e,
  IdeaStatus ideaStatus,
) {
  // Kural yalnız saat deneyin kaydından gerideyken hiçbir kararı açmaz.
  if (open.isEmpty) return DecisionBlock.clock;
  if (d == Decision.stop) return DecisionBlock.notDue;
  if (!e.hasResult) return DecisionBlock.noResult;
  // Sonuç varken pivotu yalnız sonuç kaydından geri kalan saat kapatır.
  if (!open.contains(Decision.pivot)) return DecisionBlock.clock;
  if (resultOutcome(e) != ResultOutcome.success) {
    return DecisionBlock.belowThreshold;
  }
  if (e.resultSource != ResultSource.real || e.resultRef == null) {
    return DecisionBlock.notReal;
  }
  if (ideaStatus != IdeaStatus.go) return DecisionBlock.ideaNotGo;
  return DecisionBlock.noEvidence;
}
