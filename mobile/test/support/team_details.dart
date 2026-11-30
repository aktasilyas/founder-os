import 'package:founder_os/domain/team/roadmap.dart';
import 'package:founder_os/domain/team/team_event.dart';
import 'package:founder_os/domain/team/team_job.dart';
import 'package:founder_os/domain/team/team_project.dart';
import 'package:founder_os/domain/team/usage.dart';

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
  int? featureSeq,
  TeamQuality? quality,
  String? decisionNote,
}) => TeamJob(
  id: id,
  projectId: projectId,
  stage: stage,
  status: status,
  result: result,
  error: error,
  createdAt: at ?? detailBase,
  updatedAt: at ?? detailBase,
  featureSeq: featureSeq,
  quality: quality,
  decisionNote: decisionNote,
);

TeamProject project({
  String id = 'not-defteri',
  String name = 'Not Defteri',
  String idea = 'Tek ekranlı basit bir not defteri: not ekle, listele, sil.',
  TeamPhase phase = TeamPhase.working,
  TeamStage stage = TeamStage.develop,
  String? gate,
  List<TeamJob> jobs = const [],
  List<TeamFeature> features = const [],
  TeamRoadmap? roadmap,
}) => TeamProject(
  id: id,
  name: name,
  idea: idea,
  createdAt: detailBase,
  phase: phase,
  stage: stage,
  gate: gate,
  jobs: jobs,
  features: features,
  roadmap: roadmap,
);

/// D12 örneğindeki yol haritası maddelerinin adları.
const buildingTitles = [
  'Fatura ekleme ve listeleme',
  'Ödendi işaretleme',
  'Vade hatırlatması',
  'Aylık tahsilat özeti',
  'CSV dışa aktarma',
];

/// Mimarın plan belgesi (D7 "Mimari").
const planDoc = '''# Mimari

## Paketler

- go_router
- drift
''';

/// Plan onaylı, [count] maddeli, [active]. madde geliştirmede süren K5 projesi
/// (önceki maddeler birleşmiş, sonrakiler sırada). [active] 0 ise süren madde
/// yok. Her birleşen maddenin tam zinciri: görev tanımı, geliştirme,
/// doğrulama, inceleme, birleştirme ([at]).
TeamProject buildingProject({
  int active = 2,
  int count = 5,
  DateTime? at,
  TeamStage stage = TeamStage.develop,
  TeamPhase phase = TeamPhase.working,
}) {
  final merged = active == 0 ? count : active - 1;
  // Takılı projede süren maddenin geliştirmesi düşmüştür.
  final stuck = phase == TeamPhase.failed;
  TeamFeatureState state(int seq) => seq <= merged
      ? TeamFeatureState.merged
      : seq == active
      ? TeamFeatureState.active
      : TeamFeatureState.pending;
  return project(
    phase: phase,
    stage: stage,
    roadmap: TeamRoadmap(
      total: count,
      merged: merged,
      current: active == 0
          ? null
          : TeamRoadmapCurrent(
              seq: active,
              title: buildingTitles[active - 1],
              kind: TeamFeatureKind.feature,
            ),
    ),
    features: [
      for (var seq = 1; seq <= count; seq++)
        TeamFeature(
          seq: seq,
          kind: TeamFeatureKind.feature,
          title: buildingTitles[seq - 1],
          summary: '${buildingTitles[seq - 1]} özeti.',
          state: state(seq),
        ),
    ],
    jobs: [
      job('j-research', TeamStage.research, TeamJobStatus.done, result: '# A'),
      job('j-scope', TeamStage.scope, TeamJobStatus.approved, result: scopeDoc),
      job('j-plan', TeamStage.plan, TeamJobStatus.approved, result: planDoc),
      for (var seq = 1; seq <= merged; seq++) ...[
        job('j-spec-$seq', TeamStage.spec, TeamJobStatus.done, featureSeq: seq),
        job(
          'j-develop-$seq',
          TeamStage.develop,
          TeamJobStatus.done,
          featureSeq: seq,
        ),
        job(
          'j-verify-$seq',
          TeamStage.verify,
          TeamJobStatus.done,
          featureSeq: seq,
        ),
        job(
          'j-review-$seq',
          TeamStage.review,
          TeamJobStatus.done,
          featureSeq: seq,
        ),
        job(
          'j-merge-$seq',
          TeamStage.merge,
          TeamJobStatus.done,
          featureSeq: seq,
          at: at,
        ),
      ],
      if (active > 0) ...[
        job(
          'j-spec-$active',
          TeamStage.spec,
          TeamJobStatus.done,
          featureSeq: active,
        ),
        job(
          'j-develop-$active',
          TeamStage.develop,
          stuck ? TeamJobStatus.failed : TeamJobStatus.running,
          featureSeq: active,
          error: stuck ? 'Geliştirici hiçbir değişiklik yapmadı.' : null,
        ),
      ],
    ],
  );
}

/// Plan kapısında bekleyen K5 projesi.
TeamProject planGateProject({String? doc = planDoc}) => project(
  phase: TeamPhase.awaitingDecision,
  stage: TeamStage.plan,
  gate: 'plan',
  features: [
    for (var seq = 1; seq <= 3; seq++)
      TeamFeature(
        seq: seq,
        kind: TeamFeatureKind.feature,
        title: buildingTitles[seq - 1],
        state: TeamFeatureState.pending,
      ),
  ],
  roadmap: const TeamRoadmap(total: 3, merged: 0),
  jobs: [
    job('j-research', TeamStage.research, TeamJobStatus.done, result: '# A'),
    job('j-scope', TeamStage.scope, TeamJobStatus.approved, result: scopeDoc),
    job('j-plan', TeamStage.plan, TeamJobStatus.waitingGate, result: doc),
  ],
);

TeamEvent event(
  int globalId, {
  String jobId = 'j-research',
  String agent = 'arastirmaci',
  TeamEventType type = TeamEventType.tool,
  String text = 'WebSearch: not defteri uygulamaları',
  TeamStage stage = TeamStage.research,
  DateTime? ts,
  int? featureSeq,
}) => TeamEvent(
  jobId: jobId,
  globalId: globalId,
  seq: globalId,
  ts: ts ?? detailBase.add(Duration(minutes: globalId)),
  agent: agent,
  type: type,
  text: text,
  stage: stage,
  featureSeq: featureSeq,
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

/// MA-2: doğrulaması iki kez düşen, köprünün düzeltilebilir saydığı maddeli
/// iş. [status], [featureSeq] ve [fixable] olumsuz durumlar içindir.
TeamProject fixableProject({
  TeamJobStatus status = TeamJobStatus.failed,
  TeamStage stage = TeamStage.verify,
  int? featureSeq = 2,
  bool? fixable = true,
}) => project(
  phase: TeamPhase.failed,
  stage: stage,
  jobs: [
    job('j-research', TeamStage.research, TeamJobStatus.done),
    job('j-scope', TeamStage.scope, TeamJobStatus.approved),
    job('j-develop', TeamStage.develop, TeamJobStatus.done, featureSeq: 2),
    job(
      'j-verify',
      stage,
      status,
      featureSeq: featureSeq,
      error: 'Doğrulama iki kez düştü\nflutter test 2 testte kaldı.',
      quality: fixable == null
          ? null
          : TeamQuality(
              passed: false,
              issues: const ['flutter test 2 testte kaldı.'],
              fixable: fixable,
            ),
    ),
  ],
);

/// MA-2: köprünün UserFix ile açtığı geliştirme işi.
TeamJob userFixJob() => TeamJob(
  id: 'j-fix',
  projectId: 'not-defteri',
  stage: TeamStage.develop,
  status: TeamJobStatus.queued,
  createdAt: detailBase,
  updatedAt: detailBase,
  featureSeq: 2,
  reason: TeamJobReason.userFix,
);
