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
  DateTime? at,
}) => TeamJob(
  id: id,
  projectId: projectId,
  stage: stage,
  status: status,
  result: result,
  error: error,
  createdAt: at ?? detailBase,
  updatedAt: at ?? detailBase,
);

TeamProject project({
  String id = 'not-defteri',
  String name = 'Not Defteri',
  String idea = 'Tek ekranlı basit bir not defteri: not ekle, listele, sil.',
  TeamPhase phase = TeamPhase.working,
  TeamStage stage = TeamStage.develop,
  String? gate,
  List<TeamJob> jobs = const [],
}) => TeamProject(
  id: id,
  name: name,
  idea: idea,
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

/// D7 örneğindeki kapsam belgesi (rol dosyasının zorunlu başlıklarıyla).
const scopeDoc = '''# Kapsam

## Öneri

Öneri: go

Go. Rakipler fatura kesmeye odaklı; tahsilat takibi ve hatırlatma boşluğu açık, serbest çalışanlar bunu forumlarda sık dile getiriyor.

## Platform ve teknoloji

Flutter ile mobil uygulama. Veriler önce cihazda; hesap ve senkron v1'de yok.

## v1 kapsamı

- Fatura ekle, listele, ödendi işaretle
- Vadesi geçenler için hatırlatma
- Aylık tahsilat özeti

## İlk özellik

Fatura ekleme ve listeleme
''';

const reviewDoc = '''# İnceleme

## Hüküm

Hüküm: birleştirilebilir

## Bulgular

- 1 küçük (boş not kaydedilebiliyor)
''';

const developDoc = '''# Geliştirme

## Yapılan

- Not ekleme ve listeleme ekranı
- 6 test · 4 dosya değişti
- Kabul ölçütleri: 4/4 karşılanıyor
''';

/// Kapsam kapısında bekleyen proje.
TeamProject scopeGateProject({
  String name = 'Not Defteri',
  String? doc = scopeDoc,
}) => project(
  name: name,
  phase: TeamPhase.awaitingDecision,
  stage: TeamStage.scope,
  gate: 'kapsam',
  jobs: [
    job('j-research', TeamStage.research, TeamJobStatus.done, result: '# A'),
    job('j-scope', TeamStage.scope, TeamJobStatus.waitingGate, result: doc),
  ],
);

/// Birleştirme kapısında bekleyen proje; doğrulama [verify] durumunda.
TeamProject mergeGateProject({
  TeamJobStatus? verify = TeamJobStatus.done,
  String? review = reviewDoc,
}) => project(
  phase: TeamPhase.awaitingDecision,
  stage: TeamStage.review,
  gate: 'birlestirme',
  jobs: [
    job('j-research', TeamStage.research, TeamJobStatus.done),
    job('j-scope', TeamStage.scope, TeamJobStatus.approved),
    job('j-develop', TeamStage.develop, TeamJobStatus.done, result: developDoc),
    if (verify != null)
      job('j-verify', TeamStage.verify, verify, result: '# Doğrulama'),
    job(
      'j-review',
      TeamStage.review,
      TeamJobStatus.waitingGate,
      result: review,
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
TeamProject failedProject({String name = 'Not Defteri'}) => project(
  name: name,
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
          'Doğrulama başarısız\n'
          'flutter test 2 testte kaldı. Geliştirme dalı olduğu gibi duruyor, '
          'ana dal temiz.\n'
          '00:03 +4 -1: not silinince liste güncellenir [E]\n'
          '  Expected: <2>\n'
          '  Actual: <3>\n'
          'test/notes_test.dart 41:7  main.<fn>\n'
          '00:03 +4 -1: Some tests failed.',
    ),
  ],
);
