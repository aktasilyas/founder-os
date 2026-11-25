import 'package:flutter_test/flutter_test.dart';
import 'package:founder_os/domain/team/team_job.dart';
import 'package:founder_os/domain/team/team_project.dart';
import 'package:founder_os/presentation/common/status_tag.dart';
import 'package:founder_os/presentation/team/widgets/phase_tag.dart';

import '../../../support/pump_app.dart';

TeamProjectSummary _p(TeamPhase phase, TeamStage stage, {String? gate}) =>
    TeamProjectSummary(
      id: 'p',
      name: 'Proje',
      idea: 'fikir',
      createdAt: DateTime.utc(2026, 11, 25),
      phase: phase,
      stage: stage,
      gate: gate,
    );

void main() {
  Future<void> check(
    WidgetTester t,
    TeamProjectSummary p,
    String text,
    StatusTone tone, {
    required bool detailed,
  }) async {
    await pumpApp(t, PhaseTag(project: p, detailed: detailed));
    expect(find.text(text), findsOneWidget, reason: text);
    expect(t.widget<StatusTag>(find.byType(StatusTag)).tone, tone);
  }

  testWidgets('listede', (t) async {
    const d = false;
    await check(
      t,
      _p(TeamPhase.working, TeamStage.develop),
      'Geliştirme',
      StatusTone.research,
      detailed: d,
    );
    await check(
      t,
      _p(TeamPhase.awaitingDecision, TeamStage.scope, gate: 'kapsam'),
      'Kapsam kararı',
      StatusTone.hold,
      detailed: d,
    );
    await check(
      t,
      _p(TeamPhase.awaitingDecision, TeamStage.review, gate: 'birlestirme'),
      'Birleştirme kararı',
      StatusTone.hold,
      detailed: d,
    );
    await check(
      t,
      _p(TeamPhase.failed, TeamStage.verify),
      'Takıldı',
      StatusTone.noGo,
      detailed: d,
    );
    await check(
      t,
      _p(TeamPhase.stopped, TeamStage.scope),
      'Durduruldu',
      StatusTone.neutral,
      detailed: d,
    );
    await check(
      t,
      _p(TeamPhase.merged, TeamStage.merge),
      'Birleştirildi',
      StatusTone.go,
      detailed: d,
    );
  });

  testWidgets('detayda', (t) async {
    const d = true;
    await check(
      t,
      _p(TeamPhase.working, TeamStage.develop),
      'Geliştirme sürüyor',
      StatusTone.research,
      detailed: d,
    );
    await check(
      t,
      _p(TeamPhase.awaitingDecision, TeamStage.scope, gate: 'kapsam'),
      'Kararını bekliyor',
      StatusTone.hold,
      detailed: d,
    );
    await check(
      t,
      _p(TeamPhase.failed, TeamStage.verify),
      'Takıldı',
      StatusTone.noGo,
      detailed: d,
    );
    await check(
      t,
      _p(TeamPhase.stopped, TeamStage.scope),
      'Durduruldu',
      StatusTone.neutral,
      detailed: d,
    );
    await check(
      t,
      _p(TeamPhase.merged, TeamStage.merge),
      'Birleştirildi',
      StatusTone.go,
      detailed: d,
    );
  });

  testWidgets('kapı bilinmiyorsa listede de "Kararını bekliyor"', (t) async {
    await check(
      t,
      _p(TeamPhase.awaitingDecision, TeamStage.scope),
      'Kararını bekliyor',
      StatusTone.hold,
      detailed: false,
    );
  });
}
