// MC-1a: Bugün ekranının görünürlük ölçümü (AUTONOMY-READY spec §4).
// Ürün kodu değişmez. Eksik çıkan vaka bugünkü davranışı sınayan yeşil
// "(bulgu)" testidir; düzeltme diliminde beklentisi çevrilecek satır
// "BULGU:" yorumuyla işaretlidir. Plan:
// docs/superpowers/plans/2026-12-01-mc-1a-bugun-gorunurluk-olcumu.md
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:founder_os/domain/team/team_errors.dart';
import 'package:founder_os/domain/team/team_event.dart';
import 'package:founder_os/domain/team/team_job.dart';
import 'package:founder_os/domain/team/team_project.dart';
import 'package:founder_os/domain/team/usage.dart';
import 'package:founder_os/l10n/app_localizations.dart';
import 'package:founder_os/presentation/common/load_failure.dart';
import 'package:founder_os/presentation/team/team_text.dart';
import 'package:founder_os/presentation/team/usage_screen.dart';
import 'package:founder_os/presentation/today/today_notifier.dart';
import 'package:founder_os/presentation/today/today_screen.dart';
import 'package:founder_os/presentation/today/widgets/office_status_row.dart';

import '../../support/app_harness.dart';
import '../../support/team_details.dart';
import '../../support/team_projects.dart';

final _now = DateTime.utc(2026, 11, 25, 15, 10);

void main() {
  final l = lookupAppLocalizations(const Locale('tr'));

  Future<AppHarness> open(
    WidgetTester t, {
    List<TeamProjectSummary> projects = const [],
    List<TeamProject> details = const [],
    List<TeamEvent> history = const [],
  }) async {
    t.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(t.platformDispatcher.clearAccessibilityFeaturesTestValue);
    final h = AppHarness(_now);
    h.team
      ..projects = projects
      ..history.addAll(history);
    for (final p in details) {
      h.team.details[p.id] = p;
    }
    await h.pump(t);
    await t.tap(find.text(l.navToday).last);
    await t.pumpAndSettle();
    return h;
  }

  /// Durum satırının (başlık, alt yazı) ikilisi; ekranda tek satır olmalı.
  (String, String) statusRow(WidgetTester t) {
    final row = t.widget<OfficeStatusRow>(find.byType(OfficeStatusRow));
    return (row.title, row.subtitle);
  }

  /// Bugün ekranındaki bütün metinler, çizim sırasıyla.
  List<String> screenTexts(WidgetTester t) => [
    for (final w in t.widgetList<Text>(
      find.descendant(
        of: find.byType(TodayScreen),
        matching: find.byType(Text),
      ),
    ))
      w.data ?? w.textSpan?.toPlainText() ?? '',
  ];

  final developing = event(
    11,
    jobId: 'j-develop',
    agent: 'gelistirici',
    stage: TeamStage.develop,
    text: 'Bash: flutter test',
  );

  group('G1 gerçek durum', () {
    // Odak yalnız working, awaitingDecision ve failed projeyi seçer
    // (`focusProjectId`); bu üç faz için odak fikstürü kurulur.
    final focusCases =
        <(String, TeamProjectSummary, TeamProject, String Function())>[
          (
            'working',
            summary('not-defteri', name: 'Not Defteri'),
            workingProject(),
            () => l.nowWorking(l.teamAgentDeveloper),
          ),
          (
            'awaitingDecision',
            summary(
              'not-defteri',
              name: 'Not Defteri',
              phase: TeamPhase.awaitingDecision,
              stage: TeamStage.scope,
              gate: 'kapsam',
            ),
            scopeGateProject(),
            () => l.officeAwaiting(l.teamAgentChief),
          ),
          (
            'failed',
            summary(
              'not-defteri',
              name: 'Not Defteri',
              phase: TeamPhase.failed,
              stage: TeamStage.verify,
            ),
            failedProject(),
            () => l.officeStuck,
          ),
        ];

    testWidgets('working, awaitingDecision ve failed: her faz kendi durum '
        'metnini gösterir, üçü ayrı', (t) async {
      final titles = <String>[];
      for (final (name, s, p, expected) in focusCases) {
        final h = await open(t, projects: [s], details: [p]);
        final (title, subtitle) = statusRow(t);
        expect(title, expected(), reason: name);
        expect(find.text(title), findsOneWidget, reason: name);
        expect(subtitle, startsWith('Not Defteri'), reason: name);
        titles.add(title);
        await h.dispose(t);
      }
      expect(titles.toSet(), hasLength(3));
    });

    testWidgets('stopped ve merged (bulgu): odak yok, ikisi de boşta metnine '
        'düşer ve projesiz ekrandan ayırt edilmez', (t) async {
      // Terminal fazda odak seçilmez (denetçi notu G1): yalnız özet verilir.
      final seen = <String, (String, String)>{};
      for (final phase in [TeamPhase.stopped, TeamPhase.merged]) {
        final h = await open(
          t,
          projects: [summary('not-defteri', name: 'Not Defteri', phase: phase)],
        );
        seen[phase.name] = statusRow(t);
        // Proje adı ekranda hiç geçmez: aktif kart da çizilmez.
        expect(find.text('Not Defteri'), findsNothing);
        await h.dispose(t);
      }
      final h = await open(t);
      final empty = statusRow(t);
      await h.dispose(t);

      // BULGU: düzeltmede stopped ve merged kendi durum metnini taşımalı.
      expect(seen['stopped'], (l.officeIdle, l.officeIdleHint));
      expect(seen['merged'], seen['stopped']);
      expect(seen['merged'], empty);
    });
  });

  group('G2 son olay', () {
    testWidgets('son olayın metni durum satırında görünür (var); zamanı '
        'görünmez (bulgu)', (t) async {
      final lastAt = _now.subtract(const Duration(minutes: 7));
      final h = await open(
        t,
        projects: [
          summary(
            'not-defteri',
            name: 'Not Defteri',
            lastEventAt: lastAt,
            lastActivity: TeamLastActivity(
              agent: 'gelistirici',
              type: TeamEventType.tool,
              text: 'Bash: flutter test',
              ts: lastAt,
              stage: TeamStage.develop,
            ),
          ),
        ],
        details: [workingProject()],
        history: [developing],
      );
      // Son olayın metni: alt yazı odak projenin son araç olayından gelir.
      expect(
        statusRow(t).$2,
        l.teamDotPair('Not Defteri', 'testleri çalıştırıyor'),
      );
      expect(
        find.text(l.teamDotPair('Not Defteri', 'testleri çalıştırıyor')),
        findsOneWidget,
      );

      // BULGU: düzeltmede son olayın zamanı ("7 dk önce") görünmeli.
      final ago = agoText(l, lastAt, _now);
      expect(ago, l.teamAgoMinutes(7));
      expect(find.textContaining(ago), findsNothing);
      expect(
        screenTexts(t).where((s) => s.contains(l.teamAgoMinutes(7))),
        isEmpty,
      );
      await h.dispose(t);
    });
  });

  group('G3 duruş', () {
    testWidgets('aynı aşamada köprünün iptal olayı: yoklamayı beklemeden '
        'yeniden okunur ve takıldı görünür (MC-1b); iptal yalnız kartta ayırt '
        'edilir (#374), durum satırında edilmez (bulgu)', (t) async {
      final h = await open(
        t,
        projects: [summary('not-defteri', name: 'Not Defteri')],
        details: [workingProject()],
        // Önce aynı aşamada geçmiş olay (denetçi notu G3).
        history: [developing],
      );
      expect(h.team.openStreams, 1);
      expect(statusRow(t).$1, l.nowWorking(l.teamAgentDeveloper));

      // İptal isteğinden sonra köprünün döneceği durum (üretici tablosu:
      // iş `cancelled`, proje fazı `failed`, aşama aynı).
      h.team.projects = [
        summary(
          'not-defteri',
          name: 'Not Defteri',
          phase: TeamPhase.failed,
          lastEventAt: _now,
        ),
      ];
      h.team.details['not-defteri'] = project(
        phase: TeamPhase.failed,
        jobs: [
          job('j-research', TeamStage.research, TeamJobStatus.done),
          job('j-scope', TeamStage.scope, TeamJobStatus.approved),
          job('j-develop', TeamStage.develop, TeamJobStatus.cancelled),
        ],
      );
      final lists = h.team.listCalls;
      final gets = h.team.getCalls.length;
      h.team.emit(
        event(
          12,
          jobId: 'j-develop',
          agent: 'kopru',
          type: TeamEventType.status,
          text: 'Koşu iptal edildi.',
          stage: TeamStage.develop,
        ),
      );
      await t.pump();
      await t.pump(const Duration(seconds: 1));
      await t.pumpAndSettle();

      // MC-1b: iptal olayı yoklamayı (`todayRefreshInterval`) beklemeden
      // 1 sn içinde yeniden okutur.
      expect(h.team.listCalls, greaterThan(lists));
      expect(h.team.getCalls.length, greaterThan(gets));
      expect(statusRow(t), (l.officeStuck, 'Not Defteri'));
      expect(find.text(l.officeStuck), findsOneWidget);
      // #374: "Senden beklenen" kartı durdurulan işi düşenden ayırır.
      expect(
        find.text(
          'İşi durdurdun. Yeniden başlatabilir ya da arşivleyebilirsin.',
        ),
        findsOneWidget,
      );
      // BULGU: durum satırı iptali düşen koşudan ayırmaz.
      expect(
        find.textContaining(RegExp('iptal', caseSensitive: false)),
        findsNothing,
      );
      await h.dispose(t);
    });
  });

  group('G4 bayatlık', () {
    testWidgets('yüklü ekranda arka plan okuması Unreachable: ofis korunur '
        '(var); bayat veri göstergesi yok, ekran değişmez (bulgu)', (t) async {
      final h = await open(
        t,
        projects: [summary('not-defteri', name: 'Not Defteri')],
        details: [workingProject()],
        history: [developing],
      );
      final before = screenTexts(t);
      final row = statusRow(t);
      final lists = h.team.listCalls;

      // Geçici hata (kimlik hatası değil; denetçi notu G4).
      h.team.listFailure = const Unreachable();
      await t.pump(todayRefreshInterval);
      await t.pumpAndSettle();
      expect(h.team.listCalls, greaterThan(lists));

      // Yüklü ofis ve akış korunur.
      expect(find.byKey(const ValueKey('office-card')), findsOneWidget);
      expect(statusRow(t), row);
      expect(h.team.openStreams, 1);
      expect(find.text(l.bridgeUnreachableHint), findsNothing);

      // BULGU: düzeltmede verinin güncel olmayabileceğini söyleyen bir
      // gösterge çıkmalı; bugün ekrandaki metinler birebir aynı kalır.
      expect(screenTexts(t), before);
      await h.dispose(t);
    });
  });

  group('G5 kullanım', () {
    testWidgets('odak projenin usage değeri dolu: Bugün ekranında kullanım ya '
        'da harcama bağlantısı yok (bulgu)', (t) async {
      final plain = workingProject();
      final withUsage = TeamProject(
        id: plain.id,
        name: plain.name,
        idea: plain.idea,
        createdAt: plain.createdAt,
        phase: plain.phase,
        stage: plain.stage,
        jobs: plain.jobs,
        usage: const TeamUsageReport(
          total: TeamUsageTotals(
            inputTokens: 1250000,
            outputTokens: 48000,
            costUsd: 4.1,
            turns: 12,
          ),
          byAgent: {
            'gelistirici': TeamUsageTotals(
              inputTokens: 1250000,
              outputTokens: 48000,
              costUsd: 4.1,
              turns: 12,
            ),
          },
        ),
      );
      final s = summary('not-defteri', name: 'Not Defteri');

      var h = await open(t, projects: [s], details: [plain]);
      final without = screenTexts(t);
      await h.dispose(t);

      h = await open(t, projects: [s], details: [withUsage]);
      // Odak ayrıntısı usage ile okundu (gerçek DTO alanı; yeni uç yok).
      expect(h.team.getCalls, contains('not-defteri'));

      // BULGU: düzeltmede jeton ya da maliyet, ya da harcama ekranına giden
      // bir bağlantı görünmeli.
      expect(screenTexts(t), without);
      expect(find.textContaining(costText(4.1)), findsNothing);
      expect(find.textContaining(tokenText(l, 1250000)), findsNothing);
      expect(find.text(l.usageTitle), findsNothing);
      expect(find.text(l.projectUsage), findsNothing);
      await h.dispose(t);
    });
  });

  group('P1 pozitif kontrol', () {
    testWidgets('sağlıklı köprü, koşan iş: durum satırı ve plan kartı '
        'görünür, uyarı yok', (t) async {
      final h = await open(
        t,
        projects: [summary('not-defteri', name: 'Not Defteri')],
        details: [workingProject()],
        history: [developing],
      );
      expect(find.byType(OfficeStatusRow), findsOneWidget);
      expect(find.text(l.nowWorking(l.teamAgentDeveloper)), findsOneWidget);
      expect(
        find.byKey(const ValueKey('active-project-not-defteri')),
        findsOneWidget,
      );
      expect(find.text(l.todayPlanTitle), findsOneWidget);
      expect(find.text(l.planRunning(l.teamAgentDeveloper)), findsOneWidget);
      expect(find.text(l.bridgeUnreachableHint), findsNothing);
      expect(find.text(l.bridgeUnauthorized), findsNothing);
      expect(find.text(l.bridgeNotConfigured), findsNothing);
      expect(find.byType(LoadFailure), findsNothing);
      expect(h.team.openStreams, 1);
      await h.dispose(t);
    });
  });
}
