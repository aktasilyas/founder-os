import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:founder_os/domain/team/team_errors.dart';
import 'package:founder_os/domain/team/team_event.dart';
import 'package:founder_os/domain/team/team_job.dart';
import 'package:founder_os/domain/team/team_project.dart';
import 'package:founder_os/l10n/app_localizations.dart';
import 'package:founder_os/presentation/common/status_tag.dart';
import 'package:founder_os/presentation/team/widgets/agent_avatar.dart';
import 'package:founder_os/presentation/team/widgets/stage_segments.dart';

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

  TeamLastActivity activity(
    String agent,
    TeamEventType type,
    String text,
    TeamStage stage,
  ) => TeamLastActivity(
    agent: agent,
    type: type,
    text: text,
    ts: _now,
    stage: stage,
  );

  Finder newProjectButton() => find.widgetWithText(FilledButton, l.projectsNew);

  testWidgets('dört grup D2 sırasıyla; sayı etiketleri', (t) async {
    final h = await open(
      t,
      projects: [
        summary(
          'a-eski-sure',
          name: 'Süren eski',
          createdAt: DateTime.utc(2026, 11, 20),
        ),
        summary('b-bitti', name: 'Birleşen', phase: TeamPhase.merged),
        summary('b2-durdu', name: 'Durdurulan', phase: TeamPhase.stopped),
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
      'Durdurulan',
    ];
    for (var i = 1; i < order.length; i++) {
      expect(y(order[i - 1]), lessThan(y(order[i])), reason: order[i]);
    }
    for (final (key, title, count) in [
      ('awaiting', l.projectsGroupAwaiting, '1'),
      ('failed', l.projectsGroupFailed, '1'),
      ('working', l.projectsGroupWorking, '2'),
      ('done', l.projectsGroupDone, '2'),
    ]) {
      final group = find.byKey(ValueKey('group-$key'));
      expect(group, findsOneWidget, reason: key);
      expect(
        find.descendant(of: group, matching: find.text(title)),
        findsWidgets,
      );
      expect(
        find.descendant(of: group, matching: find.text(count)),
        findsOneWidget,
        reason: key,
      );
    }
    final awaitingTag = find.descendant(
      of: find.byKey(const ValueKey('group-awaiting')),
      matching: find.byType(StatusTag),
    );
    expect(t.widget<StatusTag>(awaitingTag.first).tone, StatusTone.hold);
    await h.dispose(t);
  });

  testWidgets('boş grup gösterilmez', (t) async {
    final h = await open(t, projects: [summary('a')]);
    expect(find.byKey(const ValueKey('group-working')), findsOneWidget);
    expect(find.byKey(const ValueKey('group-awaiting')), findsNothing);
    expect(find.byKey(const ValueKey('group-failed')), findsNothing);
    expect(find.byKey(const ValueKey('group-done')), findsNothing);
    await h.dispose(t);
  });

  testWidgets('"Aktif n/m": n çalışan, karar bekleyen ve takılan; m köprüden', (
    t,
  ) async {
    final h = AppHarness(_now);
    h.team
      ..activeLimit = 3
      ..projects = [
        summary('a'),
        summary('b', phase: TeamPhase.awaitingDecision),
        summary('c', phase: TeamPhase.merged),
        summary('d', phase: TeamPhase.stopped),
      ];
    await h.pump(t);
    await t.tap(find.text(l.navProjects));
    await t.pumpAndSettle();
    expect(find.text(l.projectsActive(2, 3)), findsOneWidget);
    await h.dispose(t);
  });

  testWidgets('eski köprü sınır göndermezse varsayılan sınır kullanılır', (
    t,
  ) async {
    final h = AppHarness(_now);
    h.team
      ..activeLimit = null
      ..projects = [summary('a')];
    await h.pump(t);
    await t.tap(find.text(l.navProjects));
    await t.pumpAndSettle();
    expect(
      find.text(l.projectsActive(1, defaultActiveProjectLimit)),
      findsOneWidget,
    );
    await h.dispose(t);
  });

  testWidgets('her evre için etiket metni ve tonu (listede kısa metin)', (
    t,
  ) async {
    final h = await open(
      t,
      projects: [
        summary(
          'p1',
          phase: TeamPhase.awaitingDecision,
          stage: TeamStage.scope,
          gate: 'kapsam',
        ),
        summary('p2', phase: TeamPhase.failed),
        summary('p3', stage: TeamStage.develop),
        summary('p4', phase: TeamPhase.stopped),
        summary('p5', phase: TeamPhase.merged, stage: TeamStage.merge),
      ],
    );
    expect(toneOf(t, l.teamPhaseGateScope), StatusTone.hold);
    final failed = find.descendant(
      of: find.byKey(const ValueKey('project-card-p2')),
      matching: find.byType(StatusTag),
    );
    expect(t.widget<StatusTag>(failed).tone, StatusTone.noGo);
    expect(toneOf(t, l.teamStageDevelop), StatusTone.research);
    expect(toneOf(t, l.teamPhaseStopped), StatusTone.neutral);
    expect(toneOf(t, l.teamPhaseMerged), StatusTone.go);
    expect(find.text('Geliştirme sürüyor'), findsNothing);
    await h.dispose(t);
  });

  testWidgets('son durum satırı: avatar 24 ve rolün adıyla insan dili', (
    t,
  ) async {
    final h = await open(
      t,
      projects: [
        summary(
          'dev',
          name: 'Geliştirilen',
          lastActivity: activity(
            'gelistirici',
            TeamEventType.tool,
            'Bash: flutter test',
            TeamStage.develop,
          ),
        ),
        summary(
          'kapsam',
          name: 'Kapsamı hazır',
          phase: TeamPhase.awaitingDecision,
          stage: TeamStage.scope,
          gate: 'kapsam',
          lastActivity: activity(
            'sef',
            TeamEventType.result,
            'Kapsam yazıldı',
            TeamStage.scope,
          ),
        ),
      ],
    );
    expect(find.text('Geliştirici testleri çalıştırıyor'), findsOneWidget);
    expect(find.text('Şef kapsamı yazdı'), findsOneWidget);
    final avatar = t.widget<AgentAvatar>(
      find.descendant(
        of: find.byKey(const ValueKey('project-card-dev')),
        matching: find.byType(AgentAvatar),
      ),
    );
    expect(avatar.agent, 'gelistirici');
    expect(avatar.size, 24);
    await h.dispose(t);
  });

  testWidgets('son etkinlik yoksa fikir tek satır, avatarsız', (t) async {
    final h = await open(t, projects: [summary('a', idea: 'uzun ' * 200)]);
    final text = t.widget<Text>(find.textContaining('uzun'));
    expect(text.maxLines, 1);
    expect(find.byType(AgentAvatar), findsNothing);
    await h.dispose(t);
  });

  testWidgets('aşama çubuğu ve alt satır: aşama yazısı solda, zaman sağda', (
    t,
  ) async {
    final h = await open(
      t,
      projects: [
        summary(
          'a',
          name: 'A',
          stage: TeamStage.scope,
          phase: TeamPhase.awaitingDecision,
          lastEventAt: DateTime.utc(2026, 11, 25, 15, 3),
        ),
        summary(
          'b',
          name: 'B',
          stage: TeamStage.research,
          phase: TeamPhase.stopped,
          createdAt: DateTime.utc(2026, 11, 25, 12, 6),
        ),
      ],
    );
    final bar = t.widget<StageSegments>(
      find.descendant(
        of: find.byKey(const ValueKey('project-card-a')),
        matching: find.byType(StageSegments),
      ),
    );
    expect(bar.progress.current, 1);
    expect(bar.showCaption, isFalse);
    expect(find.byKey(const ValueKey('stage-segment')), findsNWidgets(12));
    expect(find.text('2/6 · Kapsam'), findsOneWidget);
    expect(find.text('3\u00a0dk önce'), findsOneWidget);
    expect(find.text('1/6 · Araştırma'), findsOneWidget);
    expect(find.text('3\u00a0sa önce'), findsOneWidget);
    await h.dispose(t);
  });

  testWidgets('boş: mesaj ve Yeni proje düğmesi sayfayı açar', (t) async {
    final h = await open(t);
    expect(find.text(l.projectsEmpty), findsOneWidget);
    await t.tap(newProjectButton());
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

  testWidgets(
    'listenin sonundaki "Yeni proje" sayfayı açar; artı düğmesi yok',
    (t) async {
      final h = await open(t, projects: [summary('a')]);
      expect(find.byTooltip(l.projectsNew), findsNothing);
      await t.ensureVisible(newProjectButton());
      await t.tap(newProjectButton());
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('new-project-name')), findsOneWidget);
      await h.dispose(t);
    },
  );

  testWidgets(
    'proje oluşunca liste kendiliğinden yenilenir (sayfa kapalıyken)',
    (t) async {
      final h = await open(t, projects: [summary('a', name: 'Eski')]);
      await t.ensureVisible(newProjectButton());
      await t.tap(newProjectButton());
      await t.pumpAndSettle();
      h.team.createGate = Completer<void>();
      await t.enterText(find.byKey(const ValueKey('new-project-name')), 'Yeni');
      await t.enterText(
        find.byKey(const ValueKey('new-project-idea')),
        'Fikir',
      );
      await t.pumpAndSettle();
      await t.tap(find.byKey(const ValueKey('new-project-submit')));
      await t.pump();
      await t.tapAt(const Offset(195, 40));
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('new-project-name')), findsNothing);
      final before = h.team.listCalls;
      h.team.projects = [
        summary('a', name: 'Eski'),
        summary('yeni', name: 'Yeni'),
      ];
      h.team.createGate!.complete();
      await t.pumpAndSettle();
      expect(h.team.listCalls, before + 1);
      expect(find.text('Yeni'), findsOneWidget);
      await h.dispose(t);
    },
  );

  testWidgets('metin ölçeği 2.0: liste ve sayfa taşmaz', (t) async {
    t.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    final h = await open(
      t,
      projects: [
        summary(
          'a',
          name: 'Çok uzun bir proje adı ' * 3,
          phase: TeamPhase.awaitingDecision,
          stage: TeamStage.scope,
          gate: 'birlestirme',
          lastActivity: activity(
            'gelistirici',
            TeamEventType.tool,
            'Bash: flutter test --coverage ' * 4,
            TeamStage.develop,
          ),
        ),
      ],
    );
    expect(t.takeException(), isNull);
    await t.ensureVisible(newProjectButton());
    await t.tap(newProjectButton());
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
    await h.dispose(t);
  });

  testWidgets('süren kartta zaman "şimdi"; diğer evrelerde göreli zaman', (
    t,
  ) async {
    final h = await open(
      t,
      projects: [
        summary('a', lastEventAt: DateTime.utc(2026, 11, 25, 15, 5)),
        summary(
          'b',
          phase: TeamPhase.awaitingDecision,
          lastEventAt: DateTime.utc(2026, 11, 25, 15, 3),
        ),
      ],
    );
    expect(find.text(l.teamNow), findsOneWidget);
    expect(find.text('1\u00a0dk önce'), findsNothing);
    expect(find.text('3\u00a0dk önce'), findsOneWidget);
    await h.dispose(t);
  });
}
