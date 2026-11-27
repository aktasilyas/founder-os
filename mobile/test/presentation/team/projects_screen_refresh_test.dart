import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:founder_os/domain/team/team_errors.dart';
import 'package:founder_os/domain/team/team_project.dart';
import 'package:founder_os/l10n/app_localizations.dart';
import 'package:founder_os/presentation/team/projects_screen.dart';

import '../../support/app_harness.dart';
import '../../support/router_location.dart';
import '../../support/team_details.dart';
import '../../support/team_projects.dart';

final _now = DateTime.utc(2026, 11, 25, 15, 6);

/// A38 madde 5: Projeler ekranı görünürken liste kendiliğinden yenilenir.
void main() {
  final l = lookupAppLocalizations(const Locale('tr'));

  Future<AppHarness> open(
    WidgetTester t, {
    List<TeamProjectSummary> projects = const [],
    TeamFailure? failure,
  }) async {
    final h = AppHarness(_now);
    h.team
      ..projects = projects
      ..listFailure = failure;
    await h.pump(t);
    await t.tap(find.text(l.navProjects));
    await t.pumpAndSettle();
    return h;
  }

  void lifecycle(WidgetTester t, List<AppLifecycleState> states) {
    for (final s in states) {
      t.binding.handleAppLifecycleStateChanged(s);
    }
  }

  testWidgets(
    'ilk açılışta tek okuma; görünürken 15 saniyede bir yeniden okur',
    (t) async {
      final h = await open(t, projects: [summary('a', name: 'Eski ad')]);
      expect(h.team.listCalls, 1);
      await t.pump(const Duration(seconds: 14));
      expect(h.team.listCalls, 1);

      h.team.projects = [summary('a', name: 'Yeni ad')];
      await t.pump(const Duration(seconds: 1));
      await t.pumpAndSettle();
      expect(h.team.listCalls, 2);
      expect(find.text('Yeni ad'), findsOneWidget);
      expect(find.text('Eski ad'), findsNothing);

      await t.pump(projectsRefreshInterval);
      await t.pumpAndSettle();
      expect(h.team.listCalls, 3);
      await h.dispose(t);
    },
  );

  testWidgets('başka sekmedeyken yoklamaz; sekmeye dönünce hemen okur', (
    t,
  ) async {
    final h = await open(t, projects: [summary('a', name: 'Eski ad')]);
    await t.tap(find.text(l.navSettings));
    await t.pumpAndSettle();
    final hidden = h.team.listCalls;
    await t.pump(const Duration(seconds: 45));
    await t.pumpAndSettle();
    expect(h.team.listCalls, hidden);

    h.team.projects = [summary('a', name: 'Yeni ad')];
    await t.tap(find.text(l.navProjects).last);
    await t.pumpAndSettle();
    expect(h.team.listCalls, hidden + 1);
    expect(find.text('Yeni ad'), findsOneWidget);

    // Dönüşte zamanlayıcı yeniden kurulur.
    await t.pump(projectsRefreshInterval);
    await t.pumpAndSettle();
    expect(h.team.listCalls, hidden + 2);
    await h.dispose(t);
  });

  testWidgets('proje ekranı açıkken yoklamaz; geri dönünce hemen okur', (
    t,
  ) async {
    final p = workingProject();
    final h = AppHarness(_now);
    h.team
      ..projects = [summary(p.id, name: p.name)]
      ..details[p.id] = p;
    await h.pump(t);
    await t.tap(find.text(l.navProjects));
    await t.pumpAndSettle();
    await t.tap(find.text(p.name));
    await t.pumpAndSettle();
    expect(routerLocation(t), '/proje/${p.id}');
    final covered = h.team.listCalls;
    await t.pump(const Duration(seconds: 45));
    await t.pump();
    expect(h.team.listCalls, covered);

    // Ör. proje ekranında onay verildi: evre değişti.
    h.team.projects = [summary(p.id, name: p.name, phase: TeamPhase.merged)];
    await t.tap(find.byTooltip(l.back));
    await t.pumpAndSettle();
    expect(routerLocation(t), '/projeler');
    expect(h.team.listCalls, covered + 1);
    expect(find.byKey(const ValueKey('group-done')), findsOneWidget);
    expect(find.byKey(const ValueKey('group-working')), findsNothing);
    await h.dispose(t);
  });

  testWidgets('uygulama arka plandayken yoklamaz; öne gelince hemen okur', (
    t,
  ) async {
    final h = await open(t, projects: [summary('a', name: 'Eski ad')]);
    addTearDown(
      () => t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed),
    );
    lifecycle(t, [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
    ]);
    await t.pump();
    final background = h.team.listCalls;
    await t.pump(const Duration(seconds: 45));
    await t.pump();
    expect(h.team.listCalls, background);

    h.team.projects = [summary('a', name: 'Yeni ad')];
    lifecycle(t, [
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]);
    await t.pumpAndSettle();
    expect(h.team.listCalls, background + 1);
    expect(find.text('Yeni ad'), findsOneWidget);
    await h.dispose(t);
  });

  testWidgets('ekran kapanınca çağrı durur', (t) async {
    final h = await open(t, projects: [summary('a')]);
    await h.dispose(t);
    final closed = h.team.listCalls;
    await t.pump(const Duration(seconds: 60));
    expect(h.team.listCalls, closed);
  });

  // Sağlayıcının kendi yeniden denemeleri bir dakikadan kısa sürer; sayım
  // ondan sonra başlar.
  for (final (name, failure) in <(String, TeamFailure)>[
    ('401', const Unauthorized()),
    ('ayarsız köprü', const NotConfigured()),
  ]) {
    testWidgets('$name: zamanlayıcı istek atmaz; sekmeye dönüş yeniden dener', (
      t,
    ) async {
      final h = await open(t, failure: failure);
      await t.pump(const Duration(seconds: 60));
      await t.pump();
      final settled = h.team.listCalls;
      await t.pump(const Duration(seconds: 60));
      await t.pump();
      expect(h.team.listCalls, settled);

      await t.tap(find.text(l.navSettings));
      await t.pumpAndSettle();
      await t.tap(find.text(l.navProjects).last);
      await t.pumpAndSettle();
      expect(h.team.listCalls, greaterThan(settled));
      await h.dispose(t);
    });
  }

  testWidgets(
    'ulaşılamıyorken yoklama sürer; köprü dönünce liste kendiliğinden '
    'gelir',
    (t) async {
      final h = await open(t, failure: const Unreachable());
      expect(find.text(l.bridgeUnreachableHint), findsOneWidget);
      // Sağlayıcının kendi yeniden denemeleri bitsin.
      await t.pump(const Duration(seconds: 60));
      await t.pump();

      h.team
        ..listFailure = null
        ..projects = [summary('a', name: 'Geldi')];
      await t.pump(const Duration(seconds: 60));
      await t.pumpAndSettle();
      expect(find.text('Geldi'), findsOneWidget);
      expect(find.text(l.bridgeUnreachableHint), findsNothing);
      await h.dispose(t);
    },
  );
}
