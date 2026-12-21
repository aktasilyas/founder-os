import 'package:founder_os/domain/team/merge_gate.dart';
import 'package:founder_os/domain/team/team_board.dart';
import 'package:founder_os/domain/team/team_job.dart';
import 'package:founder_os/domain/team/team_project.dart';

/// Karar kuyruğu kaleminin türü (F1, `docs/teknik/f1-karar-kuyrugu.md` 1.
/// bölüm): K1 `scope`, K2 `plan`, K3 `merge`, K4 `quality`, K5 `failed`,
/// K6 `cancelled`. K7 ve K8'in verisi yoktur; kuyruk onları üretmez.
enum DecisionKind { scope, plan, merge, quality, failed, cancelled }

/// Kuyruğun bir kalemi. Kalem öneridir; karar ve yeniden deneme proje
/// detayındaki mevcut eylemlerle yapılır, kuyruk hiçbir kalemi kapatmaz.
class DecisionQueueItem {
  const DecisionQueueItem({
    required this.project,
    required this.kind,
    required this.waitingSince,
    this.qualityReason,
    this.errorLine,
  });

  final TeamProjectSummary project;
  final DecisionKind kind;

  /// Bekleme başlangıcı: kapı ya da son işin `updatedAt`'ı; ayrıntı yoksa
  /// projenin `lastEventAt`'ı, o da yoksa `createdAt`.
  final DateTime waitingSince;

  /// Yalnız `quality` (K4): ilk kalite nedeni; neden yoksa null.
  final String? qualityReason;

  /// Yalnız `failed` (K5): hatanın ilk satırı; hata yoksa null.
  final String? errorLine;

  bool get isGate => switch (kind) {
    DecisionKind.scope ||
    DecisionKind.plan ||
    DecisionKind.merge ||
    DecisionKind.quality => true,
    DecisionKind.failed || DecisionKind.cancelled => false,
  };
}

/// Karar kuyruğu (F1 Dilim 1): arşivlenmemiş ve evresi `awaitingDecision`
/// ya da `failed` olan projelerden proje başına en çok bir kalem.
///
/// [details] proje kimliğine göre ayrıntıdır; okunamayan proje için yoktur ve
/// kalem özetteki `gate` ile `stage`'den çıkar. Sıra: önce kapı kalemleri,
/// sonra düşen ve durdurulan; grup içinde bekleme başlangıcı eski olan önce;
/// eşitlikte proje kimliği artan.
///
/// [now] bugün kullanılmaz; ekranın göreli zamanı için imzada durur.
/// Ayrıntısız ya da kapı işi bulunamayan bir `awaitingDecision` projesinin
/// kapısı hiçbir kurala uymuyorsa (ör. K1'den göçen `gate: null` kapsam işi)
/// kalem üretilmez; [gateJob] de bu işi karar kartına çıkarmaz.
List<DecisionQueueItem> decisionQueue(
  List<TeamProjectSummary> projects,
  Map<String, TeamProject> details,
  DateTime now,
) {
  final seen = <String>{};
  final items = <DecisionQueueItem>[];
  for (final p in projects) {
    if (p.archivedAt != null || !seen.add(p.id)) continue;
    final detail = details[p.id];
    final item = switch (p.phase) {
      TeamPhase.awaitingDecision => _gateItem(p, detail),
      TeamPhase.failed => _fallenItem(p, detail),
      TeamPhase.working ||
      TeamPhase.merged ||
      TeamPhase.stopped ||
      TeamPhase.unknown => null,
    };
    if (item != null) items.add(item);
  }
  items.sort((a, b) {
    final byGroup = (a.isGate ? 0 : 1).compareTo(b.isGate ? 0 : 1);
    if (byGroup != 0) return byGroup;
    final byTime = a.waitingSince.compareTo(b.waitingSince);
    return byTime != 0 ? byTime : a.project.id.compareTo(b.project.id);
  });
  return items;
}

DecisionQueueItem? _gateItem(TeamProjectSummary p, TeamProject? detail) {
  final job = detail == null ? null : gateJob(detail);
  if (job != null) {
    final gate = detail!.gate;
    final kind = _gateKind(gate, job.stage);
    if (kind == null) return null;
    final quality = job.quality;
    final failedQuality =
        kind == DecisionKind.merge &&
        job.featureSeq != null &&
        quality != null &&
        !quality.passed;
    return DecisionQueueItem(
      project: p,
      kind: failedQuality ? DecisionKind.quality : kind,
      waitingSince: job.updatedAt,
      qualityReason: failedQuality && quality.issues.isNotEmpty
          ? quality.issues.first
          : null,
    );
  }
  final kind = _gateKind(p.gate, p.stage);
  if (kind == null) return null;
  return DecisionQueueItem(
    project: p,
    kind: kind,
    waitingSince: _fallbackSince(p, detail),
  );
}

DecisionQueueItem _fallenItem(TeamProjectSummary p, TeamProject? detail) {
  final last = detail == null || detail.jobs.isEmpty ? null : detail.jobs.last;
  if (last == null) {
    return DecisionQueueItem(
      project: p,
      kind: DecisionKind.failed,
      waitingSince: _fallbackSince(p, detail),
    );
  }
  final cancelled = last.status == TeamJobStatus.cancelled;
  return DecisionQueueItem(
    project: p,
    kind: cancelled ? DecisionKind.cancelled : DecisionKind.failed,
    waitingSince: last.updatedAt,
    errorLine: cancelled ? null : _firstLine(last.error),
  );
}

/// Kapı türü; sıra `kapsam`, plan, birleştirme (ekranların kuralı). Hiçbirine
/// uymuyorsa null.
DecisionKind? _gateKind(String? gate, TeamStage stage) {
  if (gate == 'kapsam') return DecisionKind.scope;
  if (isPlanGate(gate, stage)) return DecisionKind.plan;
  if (isMergeGate(gate, stage)) return DecisionKind.merge;
  return null;
}

/// Kapı işi bulunamadıysa: ayrıntıda iş varsa son işin `updatedAt`'ı; yoksa
/// `lastEventAt`, o da yoksa `createdAt`.
DateTime _fallbackSince(TeamProjectSummary p, TeamProject? detail) {
  if (detail != null && detail.jobs.isNotEmpty) {
    return detail.jobs.last.updatedAt;
  }
  return p.lastEventAt ?? p.createdAt;
}

String? _firstLine(String? text) {
  if (text == null) return null;
  final line = text.split('\n').first.trimRight();
  return line.isEmpty ? null : line;
}
