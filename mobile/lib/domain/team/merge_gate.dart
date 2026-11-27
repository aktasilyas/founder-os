import 'package:founder_os/domain/team/activity_text.dart';
import 'package:founder_os/domain/team/team_event.dart';
import 'package:founder_os/domain/team/team_job.dart';

/// Birleştirme kapısı mı: kapı adı `birlestirme`; ad bilinmiyorsa (kapsam
/// değilse) kapıdaki işin aşaması `review`. Tek kural; ekranlar buna bakar.
bool isMergeGate(String? gate, TeamStage stage) =>
    gate == 'birlestirme' || (gate != 'kapsam' && stage == TeamStage.review);

/// Plan kapısı mı: kapı adı `plan`; ad bilinmiyorsa (kapsam ya da
/// birleştirme değilse) kapıdaki işin aşaması `plan`. [isMergeGate]'in
/// karşılığı; ekranlar önce buna bakar.
bool isPlanGate(String? gate, TeamStage stage) =>
    gate == 'plan' ||
    (gate != 'kapsam' && gate != 'birlestirme' && stage == TeamStage.plan);

/// [jobId] işinin en yeni `tool` olayı; yoksa null. Köprü olayları yalnız
/// [includeBridge] ile sayılır (köprü işinde etkinlik köprüden gelir).
TeamEvent? latestToolEvent(
  String jobId,
  List<TeamEvent> events, {
  bool includeBridge = false,
}) {
  TeamEvent? last;
  for (final e in events) {
    if (e.type != TeamEventType.tool || e.jobId != jobId) continue;
    if (!includeBridge && e.agent == bridgeAgent) continue;
    if (last == null || e.globalId > last.globalId) last = e;
  }
  return last;
}
