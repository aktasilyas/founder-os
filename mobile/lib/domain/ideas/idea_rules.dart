// Fikir kapısı kuralları (web: src/domain/ideas.ts). Saf: zaman parametre olarak gelir.
import 'package:meta/meta.dart';

import 'package:founder_os/domain/ideas/gate.dart';
import 'package:founder_os/domain/ideas/idea_status.dart';
import 'package:founder_os/domain/ideas/limits.dart';
import 'package:founder_os/domain/ideas/violation.dart';

const _hourMs = 3600000;
const _dayMs = 24 * _hourMs;

@immutable
final class IdeaFact {
  const IdeaFact({
    required this.id,
    required this.status,
    required this.pooledAt,
  });

  final String id;
  final IdeaStatus status;
  final DateTime pooledAt;
}

@immutable
final class ActiveProjectFact {
  const ActiveProjectFact({
    required this.id,
    required this.activatedAt,
    required this.lastEvidencedCloseAt,
  });

  final String id;
  final DateTime activatedAt;
  final DateTime? lastEvidencedCloseAt;
}

/// İhlal yoksa geçer; ihlal varsa yalnızca boş olmayan bir gerekçe onları istisnaya çevirir.
Gate _gate(List<Violation> violations, String? overrideReason) {
  if (violations.isEmpty) return const GatePassed([]);
  if (overrideReason != null && overrideReason.trim().isNotEmpty) {
    return GatePassed(violations);
  }
  return GateBlocked(violations);
}

/// Havuza girişten itibaren kalan bekleme saati; yukarı yuvarlanır, en az 0.
int cooldownHoursLeft(DateTime pooledAt, DateTime now) {
  final remainingMs =
      Limits.cooldownHours * _hourMs -
      (now.millisecondsSinceEpoch - pooledAt.millisecondsSinceEpoch);
  if (remainingMs <= 0) return 0;
  return (remainingMs + _hourMs - 1) ~/ _hourMs;
}

/// K1, K4, K5 — ihlaller bu sırayla döner.
Gate canStartResearch(
  IdeaFact idea,
  List<IdeaFact> ideas,
  List<ActiveProjectFact> activeProjects,
  DateTime now, {
  String? overrideReason,
}) {
  final violations = <Violation>[];

  final researching = ideas
      .where((i) => i.status == IdeaStatus.researching && i.id != idea.id)
      .toList();
  if (researching.length >= Limits.maxResearching) {
    violations.add(K1Violation(researching.first.id));
  }

  final hoursLeft = cooldownHoursLeft(idea.pooledAt, now);
  if (hoursLeft > 0) violations.add(K4Violation(hoursLeft));

  const staleMs = Limits.staleDays * _dayMs;
  final nowMs = now.millisecondsSinceEpoch;
  for (final p in activeProjects) {
    if (nowMs - p.activatedAt.millisecondsSinceEpoch <= staleMs) continue;
    final evidenced = p.lastEvidencedCloseAt;
    if (evidenced == null) {
      violations.add(K5Violation(p.id, null));
      continue;
    }
    final since = nowMs - evidenced.millisecondsSinceEpoch;
    if (since > staleMs) violations.add(K5Violation(p.id, since ~/ _dayMs));
  }

  return _gate(violations, overrideReason);
}

/// K3: kabul edilmiş araştırma dosyası olmadan go yok. KANIT (ALPHA-A4):
/// destekleyen kanıt olmadan go yok. İhlaller bu sırayla döner; ikisi de aynı
/// gerekçeyle aşılır.
Gate canDecideGo(
  bool hasAcceptedBrief, {
  required bool hasSupportingEvidence,
  String? overrideReason,
}) => _gate([
  if (!hasAcceptedBrief) const K3Violation(),
  if (!hasSupportingEvidence) const EvidenceViolation(),
], overrideReason);

/// K2: en fazla iki aktif proje.
Gate canActivateProject(
  List<ActiveProjectFact> activeProjects, {
  String? overrideReason,
}) {
  final activeCount = activeProjects.length;
  return _gate(
    activeCount >= Limits.maxActiveProjects
        ? [K2Violation(activeCount)]
        : const [],
    overrideReason,
  );
}

const _transitions = <IdeaStatus, Map<IdeaAction, IdeaStatus>>{
  IdeaStatus.pool: {
    IdeaAction.startResearch: IdeaStatus.researching,
    IdeaAction.decideNoGo: IdeaStatus.noGo,
    IdeaAction.decidePark: IdeaStatus.parked,
  },
  IdeaStatus.researching: {
    IdeaAction.decideGo: IdeaStatus.go,
    IdeaAction.decideNoGo: IdeaStatus.noGo,
    IdeaAction.decidePark: IdeaStatus.parked,
  },
  IdeaStatus.noGo: {IdeaAction.reopen: IdeaStatus.pool},
  IdeaStatus.parked: {IdeaAction.reopen: IdeaStatus.pool},
};

/// Fikir durum geçişleri. Geçersiz geçişte null.
IdeaStatus? nextIdeaStatus(IdeaStatus status, IdeaAction action) =>
    _transitions[status]?[action];
