import 'dart:async' show unawaited;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:founder_os/domain/team/roadmap.dart';
import 'package:founder_os/domain/team/team_errors.dart';
import 'package:founder_os/domain/team/team_job.dart';
import 'package:founder_os/domain/team/team_project.dart';
import 'package:founder_os/l10n/app_localizations.dart';
import 'package:founder_os/presentation/common/status_tag.dart';
import 'package:founder_os/presentation/team/roadmap_screen.dart';
import 'package:go_router/go_router.dart';

import '../../support/app_harness.dart';
import '../../support/router_location.dart';
import '../../support/team_projects.dart';

final _now = DateTime.utc(2026, 11, 27, 15, 30);

TeamFeature _f(
  int seq,
  String title,
  TeamFeatureState state, {
  TeamFeatureKind kind = TeamFeatureKind.feature,
}) => TeamFeature(
  seq: seq,
  kind: kind,
  title: title,
  state: state,
  summary: '$title özeti.',
);

TeamJob _j(String id, TeamStage stage, TeamJobStatus status, int seq) =>
    TeamJob(
      id: id,
      projectId: 'not-defteri',
      stage: stage,
      status: status,
      createdAt: _now,
      updatedAt: _now,
      featureSeq: seq,
    );

TeamRoadmap _road(List<TeamFeature> fs) {
  final live = fs.where((f) => f.state != TeamFeatureState.dropped);
  return TeamRoadmap(
    total: live.length,
    merged: live.where((f) => f.state == TeamFeatureState.merged).length,
    current: const TeamRoadmapCurrent(
      seq: 2,
      title: 'Not listeleme',
      kind: TeamFeatureKind.feature,
    ),
  );
}

TeamProject _project({
  required List<TeamFeature> features,
  List<TeamJob> jobs = const [],
  bool roadmap = false,
}) => TeamProject(
  id: 'not-defteri',
  name: 'Not Defteri',
  idea: 'Basit bir not defteri.',
  createdAt: _now,
  phase: TeamPhase.working,
  stage: TeamStage.develop,
  roadmap: roadmap ? _road(features) : null,
  features: features,
  jobs: jobs,
);

void main() {
  final l = lookupAppLocalizations(const Locale('tr'));

  final features = [
    _f(1, 'Not ekleme', TeamFeatureState.merged),
    _f(2, 'Not listeleme', TeamFeatureState.active),
    _f(3, 'Not silme', TeamFeatureState.pending),
    _f(
      4,
      'Boş not uyarısı',
      TeamFeatureState.pending,
      kind: TeamFeatureKind.request,
    ),
    _f(5, 'Eski düzeltme', TeamFeatureState.pending, kind: TeamFeatureKind.fix),
    _f(6, 'Çıkarılmış', TeamFeatureState.dropped),
  ];
  final jobs = [
    _j('a', TeamStage.develop, TeamJobStatus.done, 1),
    _j('b', TeamStage.merge, TeamJobStatus.done, 1),
    _j('c', TeamStage.develop, TeamJobStatus.running, 2),
  ];

  Future<AppHarness> open(WidgetTester t, TeamProject p) async {
    final h = AppHarness(_now);
    h.team
      ..projects = [summary(p.id, name: p.name)]
      ..details[p.id] = p;
    await h.pump(t);
    await t.tap(find.text(l.navProjects));
    await t.pumpAndSettle();
    await t.tap(find.text(p.name));
    await t.pumpAndSettle();
    unawaited(
      GoRouter.of(t.element(find.byType(Scaffold).first))
          .push('/proje/${p.id}/yol-haritasi'),
    );
    await t.pumpAndSettle();
    expect(routerLocation(t), '/proje/${p.id}/yol-haritasi');
    return h;
  }

  StatusTone toneOf(WidgetTester t, String label) =>
      t.widget<StatusTag>(find.widgetWithText(StatusTag, label)).tone;

  testWidgets('başlık ve sayı satırı; çıkarılan madde görünmez', (t) async {
    final h = await open(t, _project(features: features, jobs: jobs));
    expect(find.byType(RoadmapScreen), findsOneWidget);
    expect(find.text(l.roadmapTitle), findsOneWidget);
    // 5 görünen iş: 1 birleşti, 1 sürüyor, 3 sırada.
    expect(find.text(l.roadmapCounts(5, 1, 1, 3)), findsOneWidget);
    expect(find.text('Çıkarılmış'), findsNothing);
    expect(find.text('Not ekleme'), findsOneWidget);
    expect(find.text('Not ekleme özeti.'), findsOneWidget);
    await h.dispose(t);
  });

  testWidgets('her durumun etiketi ve tonu', (t) async {
    final fs = [
      _f(1, 'A', TeamFeatureState.merged),
      _f(2, 'B', TeamFeatureState.active),
      _f(3, 'C', TeamFeatureState.active),
      _f(4, 'D', TeamFeatureState.active),
      _f(5, 'E', TeamFeatureState.pending),
    ];
    final js = [
      _j('a', TeamStage.merge, TeamJobStatus.done, 1),
      _j('b', TeamStage.develop, TeamJobStatus.running, 2),
      _j('c', TeamStage.review, TeamJobStatus.waitingGate, 3),
      _j('d', TeamStage.verify, TeamJobStatus.failed, 4),
    ];
    final h = await open(t, _project(features: fs, jobs: js));
    expect(toneOf(t, l.roadmapStatusMerged), StatusTone.go);
    expect(toneOf(t, l.teamStageDevelop), StatusTone.research);
    expect(toneOf(t, l.roadmapStatusWaiting), StatusTone.hold);
    expect(toneOf(t, l.roadmapStatusStuck), StatusTone.noGo);
    expect(toneOf(t, l.roadmapStatusPending), StatusTone.neutral);
    await h.dispose(t);
  });

  testWidgets('istek ve düzeltme etiketi pool tonunda', (t) async {
    final h = await open(t, _project(features: features, jobs: jobs));
    expect(toneOf(t, l.roadmapKindRequest), StatusTone.pool);
    expect(toneOf(t, l.roadmapKindFix), StatusTone.pool);
    await h.dispose(t);
  });

  testWidgets('"Çıkar" yalnız bekleyen satırlarda', (t) async {
    final h = await open(t, _project(features: features, jobs: jobs));
    expect(find.text(l.roadmapDrop), findsNWidgets(3));
    expect(find.byKey(const ValueKey('roadmap-drop-1')), findsNothing);
    expect(find.byKey(const ValueKey('roadmap-drop-2')), findsNothing);
    expect(find.byKey(const ValueKey('roadmap-drop-3')), findsOneWidget);
    await h.dispose(t);
  });

  testWidgets('vazgeçilen onay hiçbir istek göndermez', (t) async {
    final h = await open(t, _project(features: features, jobs: jobs));
    await t.tap(find.byKey(const ValueKey('roadmap-drop-3')));
    await t.pumpAndSettle();
    expect(find.text(l.roadmapDropTitle), findsOneWidget);
    expect(find.text(l.roadmapDropBody('Not silme')), findsOneWidget);
    expect(h.team.dropCalls, isEmpty);
    await t.tap(find.text(l.cancel));
    await t.pumpAndSettle();
    expect(h.team.dropCalls, isEmpty);
    expect(find.text('Not silme'), findsOneWidget);
    await h.dispose(t);
  });

  testWidgets('onaylanınca tek istek gider; satır kaybolur, proje güncel', (
    t,
  ) async {
    final p = _project(features: features, jobs: jobs, roadmap: true);
    final h = await open(t, p);
    final after = [
      for (final f in features)
        f.seq == 3 ? _f(3, 'Not silme', TeamFeatureState.dropped) : f,
    ];
    h.team.details[p.id] = _project(features: after, jobs: jobs, roadmap: true);
    await t.tap(find.byKey(const ValueKey('roadmap-drop-3')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('confirm-sheet-ok')));
    await t.pumpAndSettle();
    expect(h.team.dropCalls, [('not-defteri', 3)]);
    expect(find.text('Not silme'), findsNothing);
    expect(find.text(l.roadmapCounts(4, 1, 1, 2)), findsOneWidget);
    // Geri dönünce proje ekranındaki çubuk 4 işe iner.
    await t.tap(find.byTooltip(l.back));
    await t.pumpAndSettle();
    expect(
      find.text(l.teamRoadmapCaption(2, 4, 'Not listeleme')),
      findsOneWidget,
    );
    await h.dispose(t);
  });

  testWidgets('köprünün 409 metni gösterilir; liste yenilenir', (t) async {
    final h = await open(t, _project(features: features, jobs: jobs));
    h.team.dropFailure = const TeamException(
      Rejected('Başlamış iş yol haritasından çıkarılamaz.'),
    );
    final getsBefore = h.team.getCalls.length;
    await t.tap(find.byKey(const ValueKey('roadmap-drop-3')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('confirm-sheet-ok')));
    await t.pumpAndSettle();
    expect(
      find.text('Başlamış iş yol haritasından çıkarılamaz.'),
      findsOneWidget,
    );
    expect(h.team.getCalls.length, greaterThan(getsBefore));
    await h.dispose(t);
  });

  testWidgets('boş yol haritası: tek cümle, çökmez', (t) async {
    final h = await open(t, _project(features: const []));
    expect(find.text(l.roadmapEmpty), findsOneWidget);
    await h.dispose(t);
  });

  testWidgets('yalnız çıkarılmış maddeler: boş durum', (t) async {
    final h = await open(
      t,
      _project(features: [_f(1, 'X', TeamFeatureState.dropped)]),
    );
    expect(find.text(l.roadmapEmpty), findsOneWidget);
    await h.dispose(t);
  });

  testWidgets('metin ölçeği 2.0 taşmaz', (t) async {
    t.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    final h = await open(t, _project(features: features, jobs: jobs));
    expect(t.takeException(), isNull);
    await h.dispose(t);
  });
}
