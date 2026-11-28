import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:founder_os/domain/team/team_job.dart';
import 'package:founder_os/domain/team/team_project.dart';
import 'package:founder_os/l10n/app_localizations.dart';
import 'package:founder_os/presentation/common/status_tag.dart';
import 'package:founder_os/presentation/team/team_text.dart';

void main() {
  final l = lookupAppLocalizations(const Locale('tr'));
  final now = DateTime.utc(2026, 11, 25, 15);

  test('göreli zamanda sayı ile birim arasında bölünmez boşluk', () {
    expect(
      agoText(l, now.subtract(const Duration(minutes: 3)), now),
      '3 dk önce',
    );
    expect(
      agoText(l, now.subtract(const Duration(hours: 2)), now),
      '2 sa önce',
    );
    expect(
      agoText(l, now.subtract(const Duration(days: 4)), now),
      '4 gün önce',
    );
    expect(agoText(l, now, now), l.teamAgoNow);
  });

  test("süre: bir dakikadan kısa \"1 dk'dan az\", 60 saniye \"1 dk\"", () {
    expect(durationText(l, const Duration(seconds: 59)), "1 dk'dan az");
    expect(durationText(l, Duration.zero), "1 dk'dan az");
    expect(durationText(l, const Duration(seconds: 60)), '1 dk');
    expect(durationText(l, const Duration(minutes: 59)), '59 dk');
    expect(durationText(l, const Duration(minutes: 61)), '1 sa');
  });

  test('listede kapı etiketi: kapsam, plan, birleştirme', () {
    TeamProjectSummary at(String gate, TeamStage stage) => TeamProjectSummary(
      id: 'p',
      name: 'P',
      idea: 'i',
      createdAt: now,
      phase: TeamPhase.awaitingDecision,
      stage: stage,
      gate: gate,
    );
    expect(phaseTagFor(l, at('kapsam', TeamStage.scope), detailed: false), (
      l.teamPhaseGateScope,
      StatusTone.hold,
    ));
    expect(phaseTagFor(l, at('plan', TeamStage.plan), detailed: false), (
      l.teamPhaseGatePlan,
      StatusTone.hold,
    ));
    expect(l.teamPhaseGatePlan, 'Plan kararı');
    expect(
      phaseTagFor(l, at('birlestirme', TeamStage.review), detailed: false),
      (l.teamPhaseGateMerge, StatusTone.hold),
    );
    expect(phaseTagFor(l, at('plan', TeamStage.plan), detailed: true), (
      l.teamPhaseAwaitingDecision,
      StatusTone.hold,
    ));
  });

  test('D7 başlığı: plan "Mimari", görev tanımı, diğerleri aşamanın adı', () {
    expect(documentTitle(l, TeamStage.plan), l.documentTitlePlan);
    expect(documentTitle(l, TeamStage.spec), l.teamStageSpec);
    expect(documentTitle(l, TeamStage.scope), l.teamStageScope);
  });
}
