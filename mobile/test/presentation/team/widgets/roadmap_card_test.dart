import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:founder_os/domain/team/feature_progress.dart';
import 'package:founder_os/domain/team/roadmap.dart';
import 'package:founder_os/domain/team/team_job.dart';
import 'package:founder_os/domain/team/team_project.dart';
import 'package:founder_os/l10n/app_localizations.dart';
import 'package:founder_os/presentation/team/widgets/roadmap_card.dart';
import 'package:founder_os/presentation/theme/app_colors.dart';

import '../../../support/pump_app.dart';
import '../../../support/team_details.dart';

void main() {
  final l = lookupAppLocalizations(const Locale('tr'));
  const c = AppColors.light;

  /// 1 birleşmiş, 2 süren (son işi [status] durumunda [stage]), 3 sırada.
  TeamProject withActive(TeamStage stage, TeamJobStatus status) => project(
    features: [
      for (final (seq, state) in [
        (1, TeamFeatureState.merged),
        (2, TeamFeatureState.active),
        (3, TeamFeatureState.pending),
      ])
        TeamFeature(
          seq: seq,
          kind: TeamFeatureKind.feature,
          title: buildingTitles[seq - 1],
          state: state,
        ),
    ],
    jobs: [
      job('j-spec-2', TeamStage.spec, TeamJobStatus.done, featureSeq: 2),
      job('j-last-2', stage, status, featureSeq: 2),
    ],
  );

  Color? colorOf(WidgetTester t, String text) =>
      t.widget<Text>(find.text(text)).style?.color;

  Future<void> pumpCard(WidgetTester t, TeamProject p) =>
      pumpApp(t, RoadmapCard(project: p, onOpen: () {}));

  testWidgets('kapıda bekleyen süren iş: "Kararını bekliyor" statusHoldFg', (
    t,
  ) async {
    await pumpCard(t, withActive(TeamStage.review, TeamJobStatus.waitingGate));
    expect(find.text(l.roadmapStatusWaiting), findsOneWidget);
    expect(colorOf(t, l.roadmapStatusWaiting), c.statusHoldFg);
  });

  testWidgets('düşen süren iş: "Takıldı" statusNoGoFg', (t) async {
    await pumpCard(t, withActive(TeamStage.verify, TeamJobStatus.failed));
    expect(find.text(l.roadmapStatusStuck), findsOneWidget);
    expect(colorOf(t, l.roadmapStatusStuck), c.statusNoGoFg);
  });

  testWidgets('süren, birleşmiş (saatsiz) ve sıradaki satırın renkleri', (
    t,
  ) async {
    await pumpCard(t, withActive(TeamStage.develop, TeamJobStatus.running));
    final working = l.teamPhaseWorking(l.teamStageDevelop);
    expect(colorOf(t, working), c.statusResearchFg);
    // Birleştirme işi yoksa saat yazılmaz.
    expect(colorOf(t, l.roadmapStatusMerged), c.statusGoFg);
    expect(colorOf(t, l.roadmapStatusPending), c.textMuted);
  });

  testWidgets('"Tümü" ve satır D13 geri çağrısını çalıştırır', (t) async {
    var opened = 0;
    await pumpApp(
      t,
      RoadmapCard(
        project: withActive(TeamStage.develop, TeamJobStatus.running),
        onOpen: () => opened++,
      ),
    );
    await t.tap(find.text(l.roadmapAll(3)));
    await t.tap(find.byKey(const ValueKey('roadmap-card-row-3')));
    expect(opened, 2);
  });

  testWidgets('K5: kart köprünün yürütme sırasını gösterir, süren ortada', (
    t,
  ) async {
    const kinds = [
      TeamFeatureKind.feature,
      TeamFeatureKind.feature,
      TeamFeatureKind.feature,
      TeamFeatureKind.fix,
      TeamFeatureKind.request,
      TeamFeatureKind.fix,
    ];
    const states = [
      TeamFeatureState.merged,
      TeamFeatureState.merged,
      TeamFeatureState.merged,
      TeamFeatureState.active,
      TeamFeatureState.pending,
      TeamFeatureState.pending,
    ];
    await pumpCard(
      t,
      project(
        features: [
          for (var i = 0; i < kinds.length; i++)
            TeamFeature(
              seq: i + 1,
              kind: kinds[i],
              title: 'Madde ${i + 1}',
              state: states[i],
            ),
        ],
        jobs: [
          job(
            'j-dev-4',
            TeamStage.develop,
            TeamJobStatus.running,
            featureSeq: 4,
          ),
        ],
      ),
    );
    double top(int seq) =>
        t.getTopLeft(find.byKey(ValueKey('roadmap-card-row-$seq'))).dy;
    expect(find.byKey(const ValueKey('roadmap-card-row-5')), findsNothing);
    expect(top(3), lessThan(top(4)));
    expect(top(4), lessThan(top(6)));
    // Rozet numarası seq olarak kalır.
    expect(find.text('6'), findsOneWidget);
  });

  test('kart yalnız plan sonrası ve görünen madde varken', () {
    expect(showsRoadmapCard(buildingProject()), isTrue);
    expect(showsRoadmapCard(workingProject()), isFalse);
    expect(showsRoadmapCard(buildingProject(stage: TeamStage.plan)), isFalse);
    expect(showsRoadmapCard(buildingProject(stage: TeamStage.scope)), isFalse);
  });
}
