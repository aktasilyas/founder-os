import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:founder_os/domain/team/roadmap.dart';
import 'package:founder_os/domain/team/team_errors.dart';
import 'package:founder_os/domain/team/team_job.dart';
import 'package:founder_os/domain/team/team_project.dart';
import 'package:founder_os/l10n/app_localizations.dart';
import 'package:founder_os/presentation/common/status_tag.dart';
import 'package:founder_os/presentation/team/project_detail_notifier.dart';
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
  TeamPhase phase = TeamPhase.working,
  DateTime? archivedAt,
}) => TeamProject(
  id: 'not-defteri',
  name: 'Not Defteri',
  idea: 'Basit bir not defteri.',
  createdAt: _now,
  phase: phase,
  stage: TeamStage.develop,
  archivedAt: archivedAt,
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

  group('takılan maddeyi atlama', () {
    final stuckFeatures = [
      _f(1, 'Not ekleme', TeamFeatureState.merged),
      _f(2, 'Not listeleme', TeamFeatureState.active),
      _f(3, 'Not silme', TeamFeatureState.pending),
    ];
    final dropStuck = find.byKey(const ValueKey('roadmap-drop-2'));

    TeamProject stuck(
      TeamPhase phase, [
      TeamJobStatus status = TeamJobStatus.failed,
    ]) => _project(
      features: stuckFeatures,
      jobs: [
        _j('a', TeamStage.merge, TeamJobStatus.done, 1),
        _j('b', TeamStage.develop, status, 2),
      ],
      phase: phase,
    );

    testWidgets('takılmış projede "Çıkar" var; onaydan sonra tek istek', (
      t,
    ) async {
      for (final status in [TeamJobStatus.failed, TeamJobStatus.cancelled]) {
        final h = await open(t, stuck(TeamPhase.failed, status));
        expect(find.text(l.roadmapDrop), findsNWidgets(2));
        expect(t.getSize(dropStuck).height, greaterThanOrEqualTo(48));
        await t.tap(dropStuck);
        await t.pumpAndSettle();
        expect(find.text(l.roadmapDropBody('Not listeleme')), findsOneWidget);
        expect(h.team.dropCalls, isEmpty);
        await t.tap(find.byKey(const ValueKey('confirm-sheet-ok')));
        await t.pumpAndSettle();
        expect(h.team.dropCalls, [('not-defteri', 2)]);
        await h.dispose(t);
      }
    });

    testWidgets('onaydan vazgeçilince istek gitmez', (t) async {
      final h = await open(t, stuck(TeamPhase.failed));
      await t.tap(dropStuck);
      await t.pumpAndSettle();
      await t.tap(find.text(l.cancel));
      await t.pumpAndSettle();
      expect(h.team.dropCalls, isEmpty);
      await h.dispose(t);
    });

    testWidgets('proje takılmış değilken takılan satırda "Çıkar" yok', (
      t,
    ) async {
      for (final p in [
        stuck(TeamPhase.working),
        stuck(TeamPhase.awaitingDecision),
        stuck(TeamPhase.stopped, TeamJobStatus.rejected),
      ]) {
        final h = await open(t, p);
        expect(find.text(l.roadmapStatusStuck), findsOneWidget);
        expect(dropStuck, findsNothing);
        expect(find.byKey(const ValueKey('roadmap-drop-3')), findsOneWidget);
        await h.dispose(t);
      }
    });
  });

  testWidgets('arşivli projede "Çıkar", "Düzeltme iste" ve "İstek ekle" yok; '
      'maddeler görünür', (t) async {
    for (final (phase, status) in [
      (TeamPhase.working, TeamJobStatus.running),
      (TeamPhase.failed, TeamJobStatus.failed),
      (TeamPhase.merged, TeamJobStatus.done),
    ]) {
      final h = await open(
        t,
        _project(
          features: features,
          jobs: [...jobs.take(2), _j('c', TeamStage.develop, status, 2)],
          roadmap: true,
          phase: phase,
          archivedAt: _now,
        ),
      );
      expect(find.text('Not ekleme'), findsOneWidget);
      expect(find.text('Not silme'), findsOneWidget);
      if (phase == TeamPhase.failed) {
        expect(find.text(l.roadmapStatusStuck), findsOneWidget);
      }
      expect(find.text(l.roadmapDrop), findsNothing, reason: phase.name);
      expect(find.text(l.roadmapRequestFix), findsNothing, reason: phase.name);
      expect(find.byKey(const ValueKey('roadmap-add-request')), findsNothing);
      expect(h.team.dropCalls, isEmpty);
      expect(h.team.addRequestCalls, isEmpty);
      await h.dispose(t);
    }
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

  group('K5 yürütme sırası ve M7 sayımı', () {
    // T2 dizilimi: 1–3 birleşmiş, 5 istek, 6 düzeltme (4 çıkarılmış).
    final t2 = [
      _f(1, 'Bir', TeamFeatureState.merged),
      _f(2, 'İki', TeamFeatureState.merged),
      _f(3, 'Üç', TeamFeatureState.merged),
      _f(4, 'Dört', TeamFeatureState.dropped),
      _f(5, 'Beş', TeamFeatureState.pending, kind: TeamFeatureKind.request),
      _f(6, 'Altı', TeamFeatureState.pending, kind: TeamFeatureKind.fix),
    ];

    double top(WidgetTester t, int seq) =>
        t.getTopLeft(find.byKey(ValueKey('roadmap-row-$seq'))).dy;

    testWidgets('T2: düzeltme (6) isteğin (5) üstünde; seq rozeti aynı', (
      t,
    ) async {
      final h = await open(t, _project(features: t2));
      final order = [1, 2, 3, 6, 5];
      for (var i = 1; i < order.length; i++) {
        expect(top(t, order[i - 1]), lessThan(top(t, order[i])));
      }
      expect(find.text('6'), findsOneWidget);
      expect(find.text(l.roadmapCounts(5, 3, 0, 2)), findsOneWidget);
      await h.dispose(t);
    });

    testWidgets('örnek liste: 1, 2, 5 (düzeltme), 3, 4', (t) async {
      final h = await open(t, _project(features: features, jobs: jobs));
      final order = [1, 2, 5, 3, 4];
      for (var i = 1; i < order.length; i++) {
        expect(top(t, order[i - 1]), lessThan(top(t, order[i])));
      }
      await h.dispose(t);
    });

    final stuck = [
      _f(1, 'Bir', TeamFeatureState.merged),
      _f(2, 'İki', TeamFeatureState.active),
      _f(3, 'Üç', TeamFeatureState.active),
      _f(4, 'Dört', TeamFeatureState.pending),
    ];
    final stuckJobs = [
      _j('a', TeamStage.merge, TeamJobStatus.done, 1),
      _j('b', TeamStage.verify, TeamJobStatus.failed, 2),
      _j('c', TeamStage.develop, TeamJobStatus.running, 3),
    ];

    testWidgets('M7: takılan "sürüyor"a sayılmaz, sona eklenir', (t) async {
      final h = await open(t, _project(features: stuck, jobs: stuckJobs));
      expect(find.text(l.roadmapCountsStuck(4, 1, 1, 1, 1)), findsOneWidget);
      expect(
        l.roadmapCountsStuck(4, 1, 1, 1, 1),
        '4 iş · 1 birleşti, 1 sürüyor, 1 sırada, 1 takıldı',
      );
      await h.dispose(t);
    });

    testWidgets('M7 metin ölçeği 2.0 taşmaz', (t) async {
      t.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
      final h = await open(t, _project(features: stuck, jobs: stuckJobs));
      expect(find.text(l.roadmapCountsStuck(4, 1, 1, 1, 1)), findsOneWidget);
      expect(t.takeException(), isNull);
      await h.dispose(t);
    });
  });

  testWidgets('metin ölçeği 2.0 taşmaz', (t) async {
    t.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    final h = await open(t, _project(features: features, jobs: jobs));
    expect(t.takeException(), isNull);
    await h.dispose(t);
  });

  group('S2 düzeltme ve istek', () {
    final field = find.byKey(const ValueKey('note-sheet-field'));
    final submit = find.byKey(const ValueKey('note-sheet-submit'));
    final add = find.byKey(const ValueKey('roadmap-add-request'));

    TeamProject approved({TeamPhase phase = TeamPhase.working}) => TeamProject(
      id: 'not-defteri',
      name: 'Not Defteri',
      idea: 'Basit bir not defteri.',
      createdAt: _now,
      phase: phase,
      stage: TeamStage.develop,
      roadmap: _road(features),
      features: features,
      jobs: jobs,
    );

    Future<void> write(WidgetTester t, String text) async {
      await t.enterText(field, text);
      await t.pumpAndSettle();
    }

    testWidgets('"Düzeltme iste" yalnız birleşmiş satırda', (t) async {
      final h = await open(t, approved());
      expect(find.text(l.roadmapRequestFix), findsOneWidget);
      expect(find.byKey(const ValueKey('roadmap-fix-1')), findsOneWidget);
      expect(find.byKey(const ValueKey('roadmap-fix-2')), findsNothing);
      expect(find.byKey(const ValueKey('roadmap-fix-3')), findsNothing);
      expect(
        t.getSize(find.byKey(const ValueKey('roadmap-fix-1'))).height,
        greaterThanOrEqualTo(48),
      );
      expect(add, findsOneWidget);
      await h.dispose(t);
    });

    testWidgets('"Düzeltme iste": D15 sayfası, refSeq satırın sırası', (
      t,
    ) async {
      final h = await open(t, approved());
      await t.tap(find.byKey(const ValueKey('roadmap-fix-1')));
      await t.pumpAndSettle();
      expect(find.text(l.roadmapFixTitle), findsWidgets);
      expect(find.text(l.roadmapFixBody('Not ekleme')), findsOneWidget);
      expect(find.text(l.roadmapFixLabel), findsOneWidget);
      expect(find.text(l.roadmapFixHint), findsOneWidget);
      await write(t, 'Boş not kaydedilmesin');
      await t.tap(submit);
      await t.pumpAndSettle();
      expect(h.team.addRequestCalls, [
        ('not-defteri', 'Boş not kaydedilmesin', 1, null),
      ]);
      expect(field, findsNothing);
      await h.dispose(t);
    });

    testWidgets('"İstek ekle" refSeq\'siz; başarıda yeni satır görünür', (
      t,
    ) async {
      final p = approved();
      final h = await open(t, p);
      h.team.details[p.id] = TeamProject(
        id: p.id,
        name: p.name,
        idea: p.idea,
        createdAt: p.createdAt,
        phase: p.phase,
        stage: p.stage,
        roadmap: _road([
          ...features,
          _f(7, 'Karanlık tema', TeamFeatureState.pending),
        ]),
        features: [
          ...features,
          _f(
            7,
            'Karanlık tema',
            TeamFeatureState.pending,
            kind: TeamFeatureKind.request,
          ),
        ],
        jobs: jobs,
      );
      await t.tap(add);
      await t.pumpAndSettle();
      expect(find.text(l.roadmapRequestTitle), findsWidgets);
      expect(
        find.widgetWithText(FilledButton, l.roadmapRequestSubmit),
        findsOneWidget,
      );
      await write(t, 'Karanlık tema olsun');
      await t.tap(submit);
      await t.pumpAndSettle();
      expect(h.team.addRequestCalls, [
        ('not-defteri', 'Karanlık tema olsun', null, null),
      ]);
      await t.scrollUntilVisible(find.text('Karanlık tema'), 100);
      expect(find.text('Karanlık tema'), findsOneWidget);
      await h.dispose(t);
    });

    testWidgets('birleşmiş projede de görünür', (t) async {
      final h = await open(t, approved(phase: TeamPhase.merged));
      expect(add, findsOneWidget);
      expect(find.byKey(const ValueKey('roadmap-fix-1')), findsOneWidget);
      await h.dispose(t);
    });

    testWidgets('plan onaysız ya da durdurulmuş projede ikisi de yok', (
      t,
    ) async {
      for (final p in [
        _project(features: features, jobs: jobs),
        approved(phase: TeamPhase.stopped),
      ]) {
        final h = await open(t, p);
        expect(add, findsNothing);
        expect(find.text(l.roadmapRequestFix), findsNothing);
        await h.dispose(t);
      }
    });

    testWidgets('köprünün üç hata metni sayfada aynen', (t) async {
      final h = await open(t, approved());
      const texts = [
        'Bu proje durduruldu.',
        'Yol haritası henüz onaylanmadı.',
        'Düzeltme yalnız birleşmiş bir iş için istenebilir.',
      ];
      await t.tap(add);
      await t.pumpAndSettle();
      await write(t, 'x');
      for (final text in texts) {
        h.team.actionFailures.add(Rejected(text));
        await t.tap(submit);
        await t.pumpAndSettle();
        expect(find.text(text), findsOneWidget);
        expect(field, findsOneWidget);
      }
      expect(h.team.addRequestCalls, hasLength(3));
      await h.dispose(t);
    });

    testWidgets('sınır aşımı gerekçe sorar, bir kez yeniden gönderir', (
      t,
    ) async {
      final h = await open(t, approved(phase: TeamPhase.merged));
      h.team.actionFailures.add(
        const Rejected(
          'En çok 2 aktif proje olabilir.',
          rule: 'activeProjects',
          activeNames: ['Sayaç', 'Fatura Takibi'],
        ),
      );
      await t.tap(find.byKey(const ValueKey('roadmap-fix-1')));
      await t.pumpAndSettle();
      await write(t, 'Boş not');
      await t.tap(submit);
      await t.pumpAndSettle();
      expect(find.text('En çok 2 aktif proje olabilir.'), findsOneWidget);
      expect(find.text('Sayaç'), findsOneWidget);
      expect(h.team.addRequestCalls, hasLength(1));
      // Gerekçe boşken aşılmaz.
      final override = find.widgetWithText(FilledButton, l.ruleOverride);
      await t.tap(override);
      await t.pumpAndSettle();
      expect(h.team.addRequestCalls, hasLength(1));
      await t.enterText(find.byType(TextField).last, 'Müşteri bekliyor');
      await t.pumpAndSettle();
      await t.tap(find.widgetWithText(FilledButton, l.ruleOverride).last);
      await t.pumpAndSettle();
      expect(h.team.addRequestCalls, [
        ('not-defteri', 'Boş not', 1, null),
        ('not-defteri', 'Boş not', 1, 'Müşteri bekliyor'),
      ]);
      expect(field, findsNothing);
      await h.dispose(t);
    });

    testWidgets('sınır sayfasından vazgeçilirse ikinci istek yok', (t) async {
      final h = await open(t, approved(phase: TeamPhase.merged));
      h.team.actionFailures.add(
        const Rejected(
          'En çok 2 aktif proje olabilir.',
          rule: 'activeProjects',
          activeNames: ['A', 'B'],
        ),
      );
      await t.tap(add);
      await t.pumpAndSettle();
      await write(t, 'x');
      await t.tap(submit);
      await t.pumpAndSettle();
      await t.tap(find.text(l.cancel).last);
      await t.pumpAndSettle();
      expect(h.team.addRequestCalls, hasLength(1));
      expect(field, findsOneWidget);
      await h.dispose(t);
    });

    testWidgets('metin ölçeği 2.0: düğmeler taşmaz', (t) async {
      t.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
      final h = await open(t, approved());
      expect(t.takeException(), isNull);
      expect(add.hitTestable(), findsOneWidget);
      await t.tap(add);
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
      await h.dispose(t);
    });
  });

  testWidgets('R1: başka eylem sürerken istek gönderilmez; sayfa açık', (
    t,
  ) async {
    final p = TeamProject(
      id: 'not-defteri',
      name: 'Not Defteri',
      idea: 'Basit bir not defteri.',
      createdAt: _now,
      phase: TeamPhase.working,
      stage: TeamStage.develop,
      roadmap: _road(features),
      features: features,
      jobs: jobs,
    );
    final h = await open(t, p);
    await t.tap(find.byKey(const ValueKey('roadmap-add-request')));
    await t.pumpAndSettle();
    await t.enterText(find.byKey(const ValueKey('note-sheet-field')), 'x');
    await t.pumpAndSettle();
    // Sayfa açıkken başka bir eylem başladı (ör. menüden).
    final gate = h.team.actionGate = Completer<void>();
    final container = ProviderScope.containerOf(
      t.element(find.byType(RoadmapScreen)),
    );
    final other = container
        .read(projectDetailProvider('not-defteri').notifier)
        .dropFeature(3);
    await t.pump();
    await t.tap(find.byKey(const ValueKey('note-sheet-submit')));
    await t.pumpAndSettle();
    expect(h.team.addRequestCalls, isEmpty);
    expect(find.byKey(const ValueKey('note-sheet-field')), findsOneWidget);
    expect(find.text(l.actionNotSent), findsOneWidget);
    gate.complete();
    await other;
    await t.pumpAndSettle();
    await h.dispose(t);
  });
}
