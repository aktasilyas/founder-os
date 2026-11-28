import 'dart:async' show unawaited;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:founder_os/domain/team/team_job.dart';
import 'package:founder_os/domain/team/team_project.dart';
import 'package:founder_os/domain/team/usage.dart';
import 'package:founder_os/l10n/app_localizations.dart';
import 'package:founder_os/presentation/team/usage_screen.dart';
import 'package:go_router/go_router.dart';

import '../../support/app_harness.dart';
import '../../support/router_location.dart';
import '../../support/team_details.dart';
import '../../support/team_projects.dart';
import '../../support/team_usage.dart';

final _now = DateTime.utc(2026, 11, 28, 15);

void main() {
  final l = lookupAppLocalizations(const Locale('tr'));

  Future<AppHarness> openDetail(WidgetTester t, TeamProject p) async {
    final h = AppHarness(_now);
    h.team
      ..projects = [summary(p.id, name: p.name)]
      ..details[p.id] = p;
    await h.pump(t);
    await t.tap(find.text(l.navProjects));
    await t.pumpAndSettle();
    await t.tap(find.text(p.name));
    await t.pumpAndSettle();
    return h;
  }

  Future<AppHarness> openUsage(WidgetTester t, TeamProject p) async {
    final h = await openDetail(t, p);
    unawaited(
      GoRouter.of(t.element(find.byType(Scaffold).first))
          .push('/proje/${p.id}/harcama'),
    );
    await t.pumpAndSettle();
    return h;
  }

  Future<void> openMenu(WidgetTester t) async {
    await t.tap(find.byTooltip(l.projectMenu));
    await t.pumpAndSettle();
  }

  testWidgets('menüde "Harcama" iş koşarken de var; D17 açılır', (t) async {
    final h = await openDetail(t, faturaUsageProject());
    await openMenu(t);
    expect(find.text(l.projectCancelJob), findsOneWidget);
    await t.tap(find.text(l.projectUsage));
    await t.pumpAndSettle();
    expect(routerLocation(t), '/proje/fatura-takibi/harcama');
    expect(find.byType(UsageScreen), findsOneWidget);
    await h.dispose(t);
  });

  testWidgets('usage yokken menüde "Harcama" yok; yol açılırsa boş durum', (
    t,
  ) async {
    final h = await openDetail(t, workingProject());
    await openMenu(t);
    expect(find.text(l.projectUsage), findsNothing);
    await t.tapAt(const Offset(10, 10));
    await t.pumpAndSettle();
    unawaited(
      GoRouter.of(t.element(find.byType(Scaffold).first))
          .push('/proje/not-defteri/harcama'),
    );
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('usage-empty')), findsOneWidget);
    await h.dispose(t);
  });

  testWidgets('usage var ama koşu yoksa tek cümle', (t) async {
    final p = workingProject();
    final h = await openUsage(
      t,
      TeamProject(
        id: p.id,
        name: p.name,
        idea: p.idea,
        createdAt: p.createdAt,
        phase: p.phase,
        stage: p.stage,
        jobs: p.jobs,
        usage: const TeamUsageReport(),
      ),
    );
    expect(find.text(l.usageEmpty), findsOneWidget);
    expect(find.text(l.usageByAgent), findsNothing);
    await h.dispose(t);
  });

  testWidgets('özet: başlık altı, token, süre, iş, API karşılığı', (t) async {
    final h = await openUsage(t, faturaUsageProject());
    expect(find.text(l.usageSubtitle(10)), findsOneWidget);
    expect(find.text('1,8 Mn'), findsOneWidget);
    expect(find.text('38 dk'), findsOneWidget);
    expect(find.text('1/5'), findsOneWidget);
    expect(
      t.widget<Text>(find.byKey(const ValueKey('usage-note'))).data,
      '${l.usageFree} ${l.usageApiCost('4,10')}',
    );
    await h.dispose(t);
  });

  testWidgets('tutar 0 ise ikinci cümle yok', (t) async {
    final h = await openUsage(t, faturaUsageProject(cost: 0));
    expect(
      t.widget<Text>(find.byKey(const ValueKey('usage-note'))).data,
      l.usageFree,
    );
    await h.dispose(t);
  });

  testWidgets('role göre: büyükten küçüğe, model ve token', (t) async {
    final h = await openUsage(t, faturaUsageProject());
    double y(String s) => t.getTopLeft(find.text(s).first).dy;
    expect(y(l.teamAgentDeveloper), lessThan(y(l.teamAgentArchitect)));
    expect(y(l.teamAgentArchitect), lessThan(y(l.teamAgentReviewer)));
    expect(y(l.teamAgentReviewer), lessThan(y(l.teamAgentResearcher)));
    expect(y(l.teamAgentResearcher), lessThan(y(l.teamAgentChief)));
    expect(find.text('980 bin'), findsOneWidget);
    expect(find.text('Opus'), findsNWidgets(2));
    expect(find.text('Sonnet'), findsNWidgets(3));
    final bars = t
        .widgetList<LinearProgressIndicator>(
          find.byType(LinearProgressIndicator),
        )
        .map((b) => b.value)
        .toList();
    expect(bars.first, 1);
    expect(bars.last, closeTo(80 / 980, 1e-9));
    await h.dispose(t);
  });

  testWidgets('işe göre: satırlar ve alt yazılar', (t) async {
    final h = await openUsage(t, faturaUsageProject());
    await t.scrollUntilVisible(find.text(l.usageSetup), 100);
    expect(find.text('Fatura ekleme ve listeleme'), findsOneWidget);
    expect(find.text('1,1 Mn token · 21 dk · 1 düzeltme turu'), findsOneWidget);
    expect(find.text('430 bin token · sürüyor'), findsOneWidget);
    expect(
      find.text('270 bin token · araştırma, kapsam, plan'),
      findsOneWidget,
    );
    expect(find.text(l.usageSetupBadge), findsOneWidget);
    await h.dispose(t);
  });

  testWidgets('işe göre: takılı projede süren madde "takıldı"', (t) async {
    final h = await openUsage(t, faturaUsageProject(phase: TeamPhase.failed));
    await t.scrollUntilVisible(find.text(l.usageSetup), 100);
    expect(find.text('430 bin token · takıldı'), findsOneWidget);
    expect(find.text('430 bin token · sürüyor'), findsNothing);
    await h.dispose(t);
  });

  testWidgets('metin ölçeği 2.0 ve 320 dp taşmaz', (t) async {
    final h = await openUsage(t, faturaUsageProject());
    t.view.physicalSize = const Size(640, 1688);
    t.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
    await t.scrollUntilVisible(find.text(l.usageSetup), 200);
    expect(t.takeException(), isNull);
    await h.dispose(t);
  });

  test('tokenText ve costText', () {
    expect(tokenText(l, 999), '999');
    expect(tokenText(l, 980000), '980 bin');
    expect(tokenText(l, 1800000), '1,8 Mn');
    expect(costText(4.1), '4,10');
    expect(costText(1234.5), '1.234,50');
  });

  testWidgets('R1: 0,00 \$ yazılmaz; 0,005 yuvarlanınca yazılır', (t) async {
    for (final (cost, second) in [(0.004, false), (0.005, true)]) {
      final h = await openUsage(t, faturaUsageProject(cost: cost));
      final note = t.widget<Text>(find.byKey(const ValueKey('usage-note')));
      expect(
        note.data,
        second ? '${l.usageFree} ${l.usageApiCost('0,01')}' : l.usageFree,
        reason: '$cost',
      );
      await h.dispose(t);
    }
  });

  testWidgets('R1: süre 0 iken özet "0 dk", işe göre süre yazılmaz', (t) async {
    final base = faturaUsageProject();
    final p = TeamProject(
      id: base.id,
      name: base.name,
      idea: base.idea,
      createdAt: base.createdAt,
      phase: base.phase,
      stage: base.stage,
      roadmap: base.roadmap,
      features: base.features,
      jobs: [
        TeamJob(
          id: 'd1',
          projectId: base.id,
          stage: TeamStage.develop,
          status: TeamJobStatus.done,
          createdAt: base.createdAt,
          updatedAt: base.createdAt,
          featureSeq: 1,
          usage: const TeamRunUsage(inputTokens: 5000),
        ),
      ],
      usage: const TeamUsageReport(
        total: TeamUsageTotals(inputTokens: 5000),
        byAgent: {'gelistirici': TeamUsageTotals(inputTokens: 5000)},
      ),
    );
    final h = await openUsage(t, p);
    expect(find.text(l.teamDurationMinutes(0)), findsOneWidget);
    expect(find.text('5 bin token'), findsOneWidget);
    expect(find.textContaining('1 dk'), findsNothing);
    await h.dispose(t);
  });
}
