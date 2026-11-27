import 'package:founder_os/domain/team/activity_text.dart';
import 'package:founder_os/domain/team/team_event.dart';
import 'package:founder_os/domain/team/team_job.dart';
import 'package:founder_os/domain/team/team_project.dart';

/// D3 akış kartının satırları: koşan işin son etkinliği, her `result`, her
/// kullanıcı kararı, her `error`, köprünün doğrulama satırları ve maddenin
/// kendiliğinden birleştirilmesi (D12). Ara `tool` ve `message` olayları ile
/// köprünün diğer durum satırları girmez. Yeni → eski, en çok [max] satır.
List<TeamEvent> feedHighlights(
  TeamProject p,
  List<TeamEvent> events, {
  int max = 6,
}) {
  if (max < 1) return const [];
  final runningJobId = _runningJobId(p);
  final byId = <int, TeamEvent>{};
  TeamEvent? latestOfRunning;
  for (final e in events) {
    if (e.type == TeamEventType.tool &&
        e.jobId == runningJobId &&
        e.agent != bridgeAgent &&
        (latestOfRunning == null || e.globalId > latestOfRunning.globalId)) {
      latestOfRunning = e;
    }
    if (_isHighlight(e)) byId[e.globalId] = e;
  }
  if (latestOfRunning != null) byId[latestOfRunning.globalId] = latestOfRunning;
  final sorted = byId.values.toList()
    ..sort((a, b) => b.globalId.compareTo(a.globalId));
  return sorted.take(max).toList();
}

bool _isHighlight(TeamEvent e) => switch (e.type) {
  TeamEventType.result || TeamEventType.error => true,
  TeamEventType.status =>
    e.agent == userAgent ||
        (e.agent == bridgeAgent &&
            activityText(e).kind == ActivityKind.featureMerged),
  TeamEventType.tool => e.agent == bridgeAgent,
  _ => false,
};

String? _runningJobId(TeamProject p) {
  for (final job in p.jobs.reversed) {
    if (job.status == TeamJobStatus.running) return job.id;
  }
  return null;
}
