import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:founder_os/domain/team/digest.dart';
import 'package:founder_os/domain/team/team_errors.dart';
import 'package:founder_os/domain/team/team_job.dart';
import 'package:founder_os/domain/team/team_project.dart';
import 'package:founder_os/l10n/app_localizations.dart';
import 'package:founder_os/presentation/theme/app_colors.dart';
import 'package:founder_os/presentation/today/today_screen.dart';

import '../../support/app_harness.dart';
import '../../support/digest_fixture.dart';
import '../../support/team_details.dart';
import '../../support/team_projects.dart';

final _now = DateTime.utc(2026, 11, 30, 9);

void main() {
  final l = lookupAppLocalizations(const Locale('tr'));

  Digest digest({
    int done = 3,
    int waitingGate = 1,
    int failed = 0,
    int activeProjects = 2,
    List<String> lines = const ['3 iş bitti.', '1 iş kararını bekliyor.'],
  }) => decodeDigest(
    digestJson(
      done: done,
      waitingGate: waitingGate,
      failed: failed,
      activeProjects: activeProjects,
      lines: lines,
    ),
  );

  Future<AppHarness> open(
    WidgetTester t, {
    Digest? value,
    TeamFailure? failure,
    bool pending = false,
  }) async {
    t.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(t.platformDispatcher.clearAccessibilityFeaturesTestValue);
    final h = AppHarness(_now);
    h.team
      ..projects = [
        summary('not-defteri', name: 'Not Defteri'),
        if (pending)
          summary(
            'fatura-takibi',
            name: 'Fatura Takibi',
            phase: TeamPhase.awaitingDecision,
            stage: TeamStage.scope,
            gate: 'kapsam',
          ),
      ]
      ..digest = value
      ..digestFailure = failure;
    h.team.details['not-defteri'] = project();
    if (pending) {
      h.team.details['fatura-takibi'] = project(
        id: 'fatura-takibi',
        name: 'Fatura Takibi',
        phase: TeamPhase.awaitingDecision,
        stage: TeamStage.scope,
        gate: 'kapsam',
        jobs: [job('f-scope', TeamStage.scope, TeamJobStatus.waitingGate)],
      );
    }
    await h.pump(t);
    await t.tap(find.text(l.navToday).last);
    await t.pumpAndSettle();
    return h;
  }

  Finder card() => find.byKey(const ValueKey('digest-card'));
  Finder inCard(Finder f) => find.descendant(of: card(), matching: f);

  Color colorOf(WidgetTester t, String statId, String text) => t
      .widget<Text>(
        find.descendant(
          of: find.byKey(ValueKey('digest-stat-$statId')),
          matching: find.text(text),
        ),
      )
      .style!
      .color!;

  testWidgets('başlık, dört sayı ve etiketleri, köprünün satırları', (t) async {
    final h = await open(t, value: digest());
    expect(card(), findsOneWidget);
    expect(inCard(find.text(l.digestTitle)), findsOneWidget);
    for (final (id, label, count) in [
      ('done', l.digestDone, '3'),
      ('waiting', l.digestWaiting, '1'),
      ('failed', l.digestFailed, '0'),
      ('active', l.digestActiveProjects, '2'),
    ]) {
      final stat = find.byKey(ValueKey('digest-stat-$id'));
      expect(
        find.descendant(of: stat, matching: find.text(label)),
        findsOneWidget,
      );
      expect(
        find.descendant(of: stat, matching: find.text(count)),
        findsOneWidget,
      );
    }
    // Dört sayı tek satırda.
    final tops = {
      for (final id in ['done', 'waiting', 'failed', 'active'])
        t.getTopLeft(find.byKey(ValueKey('digest-stat-$id'))).dy,
    };
    expect(tops, hasLength(1));
    expect(inCard(find.text('3 iş bitti.')), findsOneWidget);
    expect(inCard(find.text('1 iş kararını bekliyor.')), findsOneWidget);
    expect(
      t.getTopLeft(find.byKey(const ValueKey('digest-line-0'))).dy,
      lessThan(t.getTopLeft(find.byKey(const ValueKey('digest-line-1'))).dy),
    );
    await h.dispose(t);
  });

  testWidgets('sıfır olan sayı soluk', (t) async {
    final h = await open(t, value: digest());
    final c = AppColors.of(t.element(card()));
    expect(colorOf(t, 'failed', '0'), c.textMuted);
    expect(colorOf(t, 'done', '3'), c.textPrimary);
    await h.dispose(t);
  });

  testWidgets('hepsi sıfır: dört sayı soluk, tek satır', (t) async {
    final h = await open(
      t,
      value: digest(
        done: 0,
        waitingGate: 0,
        activeProjects: 0,
        lines: const ['Son 24 saatte hareket yok.'],
      ),
    );
    final c = AppColors.of(t.element(card()));
    for (final id in ['done', 'waiting', 'failed', 'active']) {
      expect(colorOf(t, id, '0'), c.textMuted);
    }
    expect(inCard(find.text('Son 24 saatte hareket yok.')), findsOneWidget);
    expect(find.byKey(const ValueKey('digest-line-1')), findsNothing);
    await h.dispose(t);
  });

  testWidgets('ofis kartının altında, Senden beklenen bölümünün üstünde', (
    t,
  ) async {
    final h = await open(t, value: digest(), pending: true);
    final office = t.getRect(find.byKey(const ValueKey('office-card')));
    final digestRect = t.getRect(card());
    expect(digestRect.top, greaterThan(office.bottom));
    final pendingTitle = find.text(l.todayPendingTitle);
    await t.dragUntilVisible(
      pendingTitle,
      find.byType(TodayScreen),
      const Offset(0, -200),
    );
    await t.pumpAndSettle();
    expect(
      t.getTopLeft(pendingTitle).dy,
      greaterThan(t.getBottomLeft(card()).dy),
    );
    await h.dispose(t);
  });

  testWidgets('kart dokunulabilir değil', (t) async {
    final h = await open(t, value: digest());
    expect(inCard(find.byType(InkWell)), findsNothing);
    expect(inCard(find.byType(GestureDetector)), findsNothing);
    await h.dispose(t);
  });

  testWidgets('köprü desteklemiyor (404): kart yok, ekran çalışır', (t) async {
    final h = await open(t);
    expect(h.team.digestCalls, greaterThan(0));
    expect(card(), findsNothing);
    expect(find.byKey(const ValueKey('office-card')), findsOneWidget);
    expect(find.text(l.bridgeUnreachableHint), findsNothing);
    expect(t.takeException(), isNull);
    await h.dispose(t);
  });

  testWidgets('özet okunamadı: kart yok, ofis görünür', (t) async {
    final h = await open(t, failure: const Unreachable());
    expect(card(), findsNothing);
    expect(find.byKey(const ValueKey('office-card')), findsOneWidget);
    expect(find.text(l.bridgeUnreachableHint), findsNothing);
    await h.dispose(t);
  });

  testWidgets('390 dp’de 5 uzun satır ve büyük sayılarla taşma yok', (t) async {
    final h = await open(
      t,
      value: digest(
        done: 1234,
        waitingGate: 567,
        failed: 89,
        activeProjects: 12,
        lines: [
          for (var i = 0; i < 5; i++)
            '$i. Çok uzun bir özet satırı, köprünün yazdığı biçimiyle ' * 2,
        ],
      ),
    );
    expect(t.view.physicalSize.width / t.view.devicePixelRatio, 390);
    expect(card(), findsOneWidget);
    expect(find.byKey(const ValueKey('digest-line-4')), findsOneWidget);
    await t.drag(find.byType(TodayScreen), const Offset(0, -600));
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
    await h.dispose(t);
  });
}
