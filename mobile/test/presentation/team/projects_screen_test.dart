import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:founder_os/domain/team/team_errors.dart';
import 'package:founder_os/domain/team/team_job.dart';
import 'package:founder_os/domain/team/team_project.dart';
import 'package:founder_os/l10n/app_localizations.dart';
import 'package:founder_os/presentation/common/status_tag.dart';

import '../../support/app_harness.dart';
import '../../support/router_location.dart';
import '../../support/team_projects.dart';

final _now = DateTime.utc(2026, 11, 25, 15, 6);

void main() {
  final l = lookupAppLocalizations(const Locale('tr'));

  Future<AppHarness> open(
    WidgetTester t, {
    List<TeamProjectSummary> projects = const [],
  }) async {
    final h = AppHarness(_now);
    h.team.projects = projects;
    await h.pump(t);
    await t.tap(find.text(l.navProjects));
    await t.pumpAndSettle();
    return h;
  }

  final location = routerLocation;

  StatusTone toneOf(WidgetTester t, String label) =>
      t.widget<StatusTag>(find.widgetWithText(StatusTag, label)).tone;

  testWidgets('liste P1 sırasıyla: karar, takılan, süren, durdurulan', (
    t,
  ) async {
    final h = await open(
      t,
      projects: [
        summary(
          'a-eski-sure',
          name: 'Süren eski',
          createdAt: DateTime.utc(2026, 11, 20),
        ),
        summary('b-bitti', name: 'Birleşen', phase: TeamPhase.merged),
        summary('c-takildi', name: 'Takılan', phase: TeamPhase.failed),
        summary(
          'd-sure-yeni',
          name: 'Süren yeni',
          createdAt: DateTime.utc(2026, 11, 24),
        ),
        summary(
          'e-karar',
          name: 'Karar bekleyen',
          phase: TeamPhase.awaitingDecision,
          stage: TeamStage.scope,
        ),
      ],
    );
    double y(String name) => t.getTopLeft(find.text(name)).dy;
    final order = [
      'Karar bekleyen',
      'Takılan',
      'Süren yeni',
      'Süren eski',
      'Birleşen',
    ];
    for (var i = 1; i < order.length; i++) {
      expect(y(order[i - 1]), lessThan(y(order[i])), reason: order[i]);
    }
    await h.dispose(t);
  });

  testWidgets('her evre için etiket metni ve tonu', (t) async {
    final h = await open(
      t,
      projects: [
        summary(
          'p1',
          phase: TeamPhase.awaitingDecision,
          stage: TeamStage.scope,
        ),
        summary('p2', phase: TeamPhase.failed),
        summary('p3', stage: TeamStage.develop),
        summary('p4', phase: TeamPhase.stopped),
        summary('p5', phase: TeamPhase.merged, stage: TeamStage.merge),
        summary('p6', phase: TeamPhase.unknown, stage: TeamStage.unknown),
      ],
    );
    expect(toneOf(t, l.teamPhaseAwaitingDecision), StatusTone.hold);
    expect(toneOf(t, l.teamPhaseFailed), StatusTone.noGo);
    expect(
      toneOf(t, l.teamPhaseWorking(l.teamStageDevelop)),
      StatusTone.research,
    );
    expect(toneOf(t, l.teamPhaseStopped), StatusTone.neutral);
    expect(toneOf(t, l.teamPhaseMerged), StatusTone.go);
    expect(toneOf(t, l.teamUnknown), StatusTone.neutral);
    expect(find.text('Geliştirme sürüyor'), findsOneWidget);
    await h.dispose(t);
  });

  testWidgets(
    'alt satır: son aşama ve göreli zaman; olay yoksa oluşturma anı',
    (t) async {
      final h = await open(
        t,
        projects: [
          summary(
            'a',
            name: 'A',
            stage: TeamStage.scope,
            lastEventAt: DateTime.utc(2026, 11, 25, 15, 3),
          ),
          summary(
            'b',
            name: 'B',
            stage: TeamStage.research,
            createdAt: DateTime.utc(2026, 11, 25, 12, 6),
          ),
        ],
      );
      expect(find.text('Kapsam · 3 dk önce'), findsOneWidget);
      expect(find.text('Araştırma · 3 sa önce'), findsOneWidget);
      await h.dispose(t);
    },
  );

  testWidgets('fikir en çok 2 satır', (t) async {
    final h = await open(t, projects: [summary('a', idea: 'uzun ' * 200)]);
    final text = t.widget<Text>(find.textContaining('uzun'));
    expect(text.maxLines, 2);
    await h.dispose(t);
  });

  testWidgets('boş: mesaj ve Yeni proje düğmesi sayfayı açar', (t) async {
    final h = await open(t);
    expect(find.text(l.projectsEmpty), findsOneWidget);
    await t.tap(find.widgetWithText(FilledButton, l.projectsNew));
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('new-project-name')), findsOneWidget);
    await h.dispose(t);
  });

  testWidgets('ayarsız: mesaj ve Ayarlara git', (t) async {
    final h = AppHarness(_now);
    h.team.listFailure = const NotConfigured();
    await h.pump(t);
    await t.tap(find.text(l.navProjects));
    await t.pumpAndSettle();
    expect(find.text(l.bridgeNotConfigured), findsOneWidget);
    await t.tap(find.text(l.goToSettings));
    await t.pumpAndSettle();
    expect(location(t), '/ayarlar');
    await h.dispose(t);
  });

  testWidgets('401: belirteç iletisi ve Ayarlara götüren düğme, çökmez', (
    t,
  ) async {
    final h = AppHarness(_now);
    h.team.listFailure = const Unauthorized();
    await h.pump(t);
    await t.tap(find.text(l.navProjects));
    await t.pumpAndSettle();
    expect(find.text(l.bridgeUnauthorized), findsOneWidget);
    await t.tap(find.text(l.goToSettings));
    await t.pumpAndSettle();
    expect(location(t), '/ayarlar');
    await h.dispose(t);
  });

  testWidgets('ulaşılamıyor: ipucu ve Yeniden dene listeyi yeniden ister', (
    t,
  ) async {
    final h = AppHarness(_now);
    h.team.listFailure = const Unreachable();
    await h.pump(t);
    await t.tap(find.text(l.navProjects));
    await t.pumpAndSettle();
    expect(find.text(l.bridgeUnreachableHint), findsOneWidget);
    expect(find.textContaining('ters gitti'), findsNothing);
    expect(find.text(l.refresh), findsNothing);
    final before = h.team.listCalls;
    h.team
      ..listFailure = null
      ..projects = [summary('a', name: 'Geldi')];
    await t.tap(find.text(l.retry));
    await t.pumpAndSettle();
    expect(h.team.listCalls, before + 1);
    expect(find.text('Geldi'), findsOneWidget);
    await h.dispose(t);
  });

  testWidgets('aşağı çekince listProjects yeniden çağrılır', (t) async {
    final h = await open(t, projects: [summary('a')]);
    final before = h.team.listCalls;
    await t.fling(find.text('a'), const Offset(0, 400), 1000);
    await t.pumpAndSettle();
    expect(h.team.listCalls, before + 1);
    await h.dispose(t);
  });

  testWidgets('karta dokununca /proje/<id>', (t) async {
    final h = await open(t, projects: [summary('not-defteri', name: 'Not')]);
    await t.tap(find.text('Not'));
    await t.pumpAndSettle();
    expect(location(t), '/proje/not-defteri');
    await h.dispose(t);
  });

  testWidgets('artı düğmesi yeni proje sayfasını açar', (t) async {
    final h = await open(t, projects: [summary('a')]);
    await t.tap(find.byTooltip(l.projectsNew));
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('new-project-name')), findsOneWidget);
    await h.dispose(t);
  });
}
