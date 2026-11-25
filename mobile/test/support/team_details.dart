import 'package:founder_os/domain/team/team_event.dart';
import 'package:founder_os/domain/team/team_job.dart';
import 'package:founder_os/domain/team/team_project.dart';

/// P3 testleri ve golden'ları için proje, iş ve olay kurucuları.
final detailBase = DateTime.utc(2026, 11, 25, 14, 58);

TeamJob job(
  String id,
  TeamStage stage,
  TeamJobStatus status, {
  String? result,
  String? error,
  String projectId = 'not-defteri',
}) => TeamJob(
  id: id,
  projectId: projectId,
  stage: stage,
  status: status,
  result: result,
  error: error,
  createdAt: detailBase,
  updatedAt: detailBase,
);

TeamProject project({
  String id = 'not-defteri',
  String name = 'Not Defteri',
  TeamPhase phase = TeamPhase.working,
  TeamStage stage = TeamStage.develop,
  String? gate,
  List<TeamJob> jobs = const [],
}) => TeamProject(
  id: id,
  name: name,
  idea: 'Tek ekranlı basit bir not defteri: not ekle, listele, sil.',
  createdAt: detailBase,
  phase: phase,
  stage: stage,
  gate: gate,
  jobs: jobs,
);

TeamEvent event(
  int globalId, {
  String jobId = 'j-research',
  String agent = 'arastirmaci',
  TeamEventType type = TeamEventType.tool,
  String text = 'WebSearch: not defteri uygulamaları',
  TeamStage stage = TeamStage.research,
  DateTime? ts,
}) => TeamEvent(
  jobId: jobId,
  globalId: globalId,
  seq: globalId,
  ts: ts ?? detailBase.add(Duration(minutes: globalId)),
  agent: agent,
  type: type,
  text: text,
  stage: stage,
);

const scopeDoc =
    '# Kapsam\n\nÖneri: go\n\n## Yapılacaklar\n\n- Not ekle\n- Notları listele\n- Not sil\n';

const reviewDoc =
    '# İnceleme\n\nHüküm: birleştir\n\n- Testler geçti\n- Kod okunaklı\n';

/// Kapsam kapısında bekleyen proje.
TeamProject scopeGateProject() => project(
  phase: TeamPhase.awaitingDecision,
  stage: TeamStage.scope,
  gate: 'kapsam',
  jobs: [
    job('j-research', TeamStage.research, TeamJobStatus.done, result: '# A'),
    job(
      'j-scope',
      TeamStage.scope,
      TeamJobStatus.waitingGate,
      result: scopeDoc,
    ),
  ],
);

/// Birleştirme kapısında bekleyen proje; doğrulama [verify] durumunda.
TeamProject mergeGateProject({TeamJobStatus? verify = TeamJobStatus.done}) =>
    project(
      phase: TeamPhase.awaitingDecision,
      stage: TeamStage.review,
      gate: 'birlestirme',
      jobs: [
        job('j-research', TeamStage.research, TeamJobStatus.done),
        job('j-scope', TeamStage.scope, TeamJobStatus.approved),
        job('j-develop', TeamStage.develop, TeamJobStatus.done),
        if (verify != null) job('j-verify', TeamStage.verify, verify),
        job(
          'j-review',
          TeamStage.review,
          TeamJobStatus.waitingGate,
          result: reviewDoc,
        ),
      ],
    );

/// Geliştirme süren proje.
TeamProject workingProject() => project(
  jobs: [
    job('j-research', TeamStage.research, TeamJobStatus.done),
    job('j-scope', TeamStage.scope, TeamJobStatus.approved),
    job('j-develop', TeamStage.develop, TeamJobStatus.running),
  ],
);

/// Doğrulaması düşen proje.
TeamProject failedProject() => project(
  phase: TeamPhase.failed,
  stage: TeamStage.verify,
  jobs: [
    job('j-research', TeamStage.research, TeamJobStatus.done),
    job('j-scope', TeamStage.scope, TeamJobStatus.approved),
    job('j-develop', TeamStage.develop, TeamJobStatus.done),
    job(
      'j-verify',
      TeamStage.verify,
      TeamJobStatus.failed,
      error:
          'Doğrulama başarısız: flutter test\n'
          '00:03 +4 -1: not silinince liste güncellenir [E]\n'
          '  Expected: <2>\n'
          '  Actual: <3>\n'
          'test/notes_test.dart 41:7  main.<fn>\n'
          '00:03 +4 -1: Some tests failed.',
    ),
  ],
);
