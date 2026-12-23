import 'dart:async' show unawaited;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:founder_os/domain/brief/research_brief.dart';
import 'package:founder_os/domain/evidence/evidence.dart';
import 'package:founder_os/app/app.dart';
import 'package:founder_os/domain/brief/brief_repository.dart';
import 'package:founder_os/domain/ideas/idea_status.dart';
import 'package:founder_os/domain/ideas/violation.dart';
import 'package:founder_os/domain/team/roadmap.dart';
import 'package:founder_os/domain/team/team_errors.dart';
import 'package:founder_os/domain/team/team_event.dart';
import 'package:founder_os/domain/team/team_job.dart';
import 'package:founder_os/domain/team/team_project.dart';
import 'package:founder_os/domain/team/usage.dart';
import 'package:founder_os/l10n/app_localizations.dart';
import 'package:founder_os/presentation/brief/brief_screen.dart';
import 'package:founder_os/presentation/brief/widgets/brief_section.dart';
import 'package:founder_os/presentation/common/action_bar.dart';
import 'package:founder_os/presentation/common/rule_sheet.dart';
import 'package:founder_os/presentation/theme/app_metrics.dart';
import 'package:founder_os/presentation/theme/app_theme.dart';
import 'package:go_router/go_router.dart';

import '../support/app_harness.dart';
import '../support/brief_fixture.dart';
import '../support/evidence_fixture.dart';
import '../support/team_details.dart';
import '../support/team_projects.dart';
import '../support/team_usage.dart';

// Figma çerçevesindeki an: 24 Kasım, yerel 21:05 (A3'te havuza giriş 1 saat
// önce, 20:05). Yerel duvar saatinden kurulur; çizilen saat ve günler makinenin
// saat diliminden bağımsızdır.
final _now = DateTime(2026, 11, 24, 21, 5).toUtc();

// Figma'daki durum çubuğu payı (9:41 satırı).
const _statusBar = 44.0;

/// Figma örnek verisi: biri araştırmada, ikisi 1 saatlik havuzda.
Future<AppHarness> _figmaSample() async {
  final h = AppHarness(_now.subtract(const Duration(hours: 26)));
  final research = await h.repo.capture(
    title: "Flutter için kalem ve PDF işaretleme SDK'sı (ücretli paket)",
    importance: Importance.high,
  );
  h.clock.advance(const Duration(hours: 25));
  await h.repo.startResearch(research.id);
  await h.repo.capture(
    title: 'Microsoft Fabric kapasite ve maliyet bekçisi',
    pitch:
        'Fabric kapasitesi beklenmedik biçimde doluyor ya da boşa ödeniyor; '
        'ekipler faturayı ve kısıtlamayı olaydan sonra fark ediyor.',
    importance: Importance.medium,
  );
  await h.repo.capture(
    title:
        'Flutter uygulamaları için mağaza uyum kiti '
        '(gizlilik beyanı, rıza, hesap silme)',
    pitch:
        'Play Veri Güvenliği formu, gizlilik manifesti ve hesap silme akışı '
        'tek pakette.',
    importance: Importance.low,
  );
  h.clock.advance(const Duration(hours: 1));
  return h;
}

const _researchTitle =
    "Flutter için kalem ve PDF işaretleme SDK'sı (ücretli paket)";

Future<String> _researchId(AppHarness h) async =>
    (await h.repo.lists()).researching.single.id;

/// A10 örnek verisi: Go bugün (24 Kasım), No-go 22 Kasım, Park 20 Kasım (12 Ocak'ta
/// yeniden bak).
Future<AppHarness> _decidedSample() async {
  final h = AppHarness(DateTime(2026, 11, 19, 12).toUtc());
  final go = await h.repo.capture(
    title: "Flutter için kalem ve PDF işaretleme SDK'sı",
    importance: Importance.high,
  );
  final noGo = await h.repo.capture(
    title: 'Dijital davetiye ve LCV',
    importance: Importance.medium,
  );
  final park = await h.repo.capture(
    title: 'Pazaryeri soru asistanı',
    importance: Importance.low,
  );
  h.clock.advance(const Duration(days: 1));
  await h.repo.decide(
    park.id,
    verdict: Verdict.parked,
    rationale: 'Bankalar paket olarak dağıtıyor; pazar netleşince bakılır.',
    revisitAt: DateTime.utc(2027, 1, 12),
  );
  h.clock.advance(const Duration(days: 2));
  await h.repo.decide(
    noGo.id,
    verdict: Verdict.noGo,
    rationale: 'Ücretsiz Türkçe araçlar var; misafir verisi tutmak gerekir.',
  );
  await h.repo.startResearch(go.id);
  h.clock.advance(const Duration(days: 2));
  await h.repo.decide(
    go.id,
    verdict: Verdict.go,
    rationale: 'Orta kesim boş, çizim motoru hazır.',
    rejectedAlternative: 'Önce Fabric bekçisini araştırmak',
    overrideReason: "Araştırma dosyası M2'de geliyor",
  );
  return h;
}

/// A4 örnek verisi: yalnızca 1 saatlik havuz fikri (K4 tek başına).
Future<AppHarness> _coolingSample() async {
  final h = AppHarness(_now.subtract(const Duration(hours: 1)));
  await h.repo.capture(
    title: 'Microsoft Fabric kapasite ve maliyet bekçisi',
    pitch:
        'Fabric kapasitesi beklenmedik biçimde doluyor ya da boşa ödeniyor; '
        'ekipler faturayı ve kısıtlamayı olaydan sonra fark ediyor.',
    importance: Importance.medium,
  );
  h.clock.advance(const Duration(hours: 1));
  return h;
}

/// C2-K1 örnek verisi: araştırmadaki fikir ve bekleme süresi dolmuş havuz fikri
/// (K1 tek başına).
Future<AppHarness> _k1Sample() async {
  final h = AppHarness(_now.subtract(const Duration(hours: 30)));
  final research = await h.repo.capture(
    title: "Flutter için kalem ve PDF işaretleme SDK'sı",
    importance: Importance.high,
  );
  await h.repo.capture(
    title: 'Microsoft Fabric kapasite ve maliyet bekçisi',
    importance: Importance.medium,
  );
  h.clock.advance(const Duration(hours: 25));
  await h.repo.startResearch(research.id);
  h.clock.advance(const Duration(hours: 5));
  return h;
}

/// Araştırmadaki fikre Figma A8 örnek dosyası (bekleyen); kimliği döner.
Future<String> _pendingBrief(AppHarness h) async {
  final submitted = await h.briefs.submit(
    richBriefJson(await _researchId(h)),
    via: ImportVia.clipboard,
  ) as Submitted;
  return submitted.suggestionId;
}

/// Örnek dosya gelir ve kabul edilir.
Future<void> _acceptedBrief(AppHarness h) async {
  await h.briefs.accept(await _pendingBrief(h));
}

Future<void> _tapText(WidgetTester tester, String text) async {
  final f = find.text(text).last;
  await tester.ensureVisible(f);
  await tester.tap(f);
  await tester.pumpAndSettle();
}

/// Golden'da imleç yanıp sönmesin; gölgeler Figma'daki gibi bulanık çizilsin
/// (test ortamı gölgeleri varsayılan olarak keskin çizer). Bayraklar test
/// gövdesi bitmeden geri alınır; çerçeve bunu denetler.
/// Avatar görselleri gerçek zamanda çözülür; golden'dan önce beklenir.
Future<void> _decodeImages(WidgetTester tester) async {
  await tester.runAsync(() async {
    for (final e in find.byType(Image).evaluate()) {
      await precacheImage((e.widget as Image).image, e);
    }
  });
  await tester.pumpAndSettle();
}

void _golden(String name, Future<void> Function(WidgetTester) body) {
  testWidgets(name, (tester) async {
    EditableText.debugDeterministicCursor = true;
    debugDisableShadows = false;
    try {
      await body(tester);
    } finally {
      EditableText.debugDeterministicCursor = false;
      debugDisableShadows = true;
    }
  });
}

void main() {
  final l = lookupAppLocalizations(const Locale('tr'));

  _golden('A1 · Fikirler', (tester) async {
    final h = await _figmaSample();
    await h.pump(tester, topInset: _statusBar);
    await expectLater(find.byType(FounderOsApp), matchesGoldenFile('A1.png'));
    await h.dispose(tester);
  });

  _golden('A2 · Fikir yakala', (tester) async {
    final h = await _figmaSample();
    await h.pump(tester, topInset: _statusBar);
    await tester.tap(find.byTooltip(l.navCapture));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('capture-title')),
      'Not uygulamasına sesli özet',
    );
    await tester.pumpAndSettle();
    await expectLater(find.byType(FounderOsApp), matchesGoldenFile('A2.png'));
    await h.dispose(tester);
  });

  _golden('C1 · İlk açılış', (tester) async {
    final h = AppHarness(_now);
    await h.pump(tester, topInset: _statusBar);
    await expectLater(find.byType(FounderOsApp), matchesGoldenFile('C1.png'));
    await h.dispose(tester);
  });

  _golden('A9 · Karar ver', (tester) async {
    final h = await _figmaSample();
    await _acceptedBrief(h);
    // ALPHA-A4: kanıt özeti kartı ve çelişen kanıt notu.
    final id = (await h.repo.lists()).researching.single.id;
    await addEvidence(
      h.db,
      h.clock,
      id,
      strength: Strength.strong,
      claim: 'Üç Flutter ekibi imza ve işaretleme için paket arıyor',
    );
    await addEvidence(
      h.db,
      h.clock,
      id,
      polarity: Polarity.contradicts,
      claim: 'Ücretsiz paketler temel işaretlemeyi karşılıyor',
    );
    await h.pump(tester, topInset: _statusBar);
    await tester.tap(find.text(l.decide));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('verdict-go')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('decision-rationale')),
      'Orta kesim boş, çizim motoru hazır. İlk iş fiyatı açık yazan tek '
      'sayfalık tanıtım.',
    );
    await tester.enterText(
      find.byKey(const ValueKey('decision-rejected')),
      'Önce Fabric bekçisini araştırmak',
    );
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    await expectLater(find.byType(FounderOsApp), matchesGoldenFile('A9.png'));
    await h.dispose(tester);
  });

  _golden('A10 · Karara bağlanan', (tester) async {
    final h = await _decidedSample();
    await h.pump(tester, topInset: _statusBar);
    await tester.tap(find.byKey(const ValueKey('counter-decided')));
    await tester.pumpAndSettle();
    await expectLater(find.byType(FounderOsApp), matchesGoldenFile('A10.png'));
    await h.dispose(tester);
  });

  _golden('A3 · Fikir detayı (havuzda)', (tester) async {
    final h = await _figmaSample();
    await h.pump(tester, topInset: _statusBar);
    await _tapText(tester, 'Microsoft Fabric kapasite ve maliyet bekçisi');
    await expectLater(find.byType(FounderOsApp), matchesGoldenFile('A3.png'));
    await h.dispose(tester);
  });

  _golden('A4 · Kural anı (24 saat)', (tester) async {
    final h = await _coolingSample();
    await h.pump(tester, topInset: _statusBar);
    await _tapText(tester, 'Microsoft Fabric kapasite ve maliyet bekçisi');
    await _tapText(tester, l.startResearch);
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    await expectLater(find.byType(FounderOsApp), matchesGoldenFile('A4.png'));
    await h.dispose(tester);
  });

  _golden('C2 · K1', (tester) async {
    final h = await _k1Sample();
    await h.pump(tester, topInset: _statusBar);
    await _tapText(tester, 'Microsoft Fabric kapasite ve maliyet bekçisi');
    await _tapText(tester, l.startResearch);
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(FounderOsApp),
      matchesGoldenFile('C2-K1.png'),
    );
    await h.dispose(tester);
  });

  _golden('C2 · K3', (tester) async {
    final h = await _figmaSample();
    // ALPHA-A4: destekleyen kanıt; sayfada yalnız K3 durur.
    await addEvidence(
      h.db,
      h.clock,
      (await h.repo.lists()).researching.single.id,
    );
    await h.pump(tester, topInset: _statusBar);
    await _tapText(tester, l.decide);
    await tester.tap(find.byKey(const ValueKey('verdict-go')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('decision-rationale')),
      'Orta kesim boş, çizim motoru hazır.',
    );
    await tester.enterText(
      find.byKey(const ValueKey('decision-rejected')),
      'Önce Fabric bekçisini araştırmak',
    );
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    await _tapText(tester, l.decisionSubmit);
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(FounderOsApp),
      matchesGoldenFile('C2-K3.png'),
    );
    await h.dispose(tester);
  });

  _golden('C2 · K5 (bileşen)', (tester) async {
    tester.view.physicalSize = const Size(780, 1688);
    tester.view.devicePixelRatio = 2;
    tester.view.padding = const FakeViewPadding(top: _statusBar * 2);
    tester.view.viewPadding = const FakeViewPadding(top: _statusBar * 2);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        locale: const Locale('tr'),
        supportedLocales: const [Locale('tr')],
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        theme: buildAppTheme(),
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () => showRuleSheet(
                  context,
                  violations: const [K5Violation('p1', 8)],
                ),
                child: const Text('K5'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('K5'));
    await tester.pumpAndSettle();
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('C2-K5.png'));
  });

  _golden('A3 · Fikir detayı (araştırmada)', (tester) async {
    final h = await _figmaSample();
    await _acceptedBrief(h);
    await h.pump(tester, topInset: _statusBar);
    await _tapText(
      tester,
      "Flutter için kalem ve PDF işaretleme SDK'sı (ücretli paket)",
    );
    await expectLater(
      find.byType(FounderOsApp),
      matchesGoldenFile('A3-arastirmada.png'),
    );
    await h.dispose(tester);
  });

  _golden('A3 · Fikir detayı (karara bağlanan)', (tester) async {
    final h = await _decidedSample();
    await h.pump(tester, topInset: _statusBar);
    await tester.tap(find.byKey(const ValueKey('counter-decided')));
    await tester.pumpAndSettle();
    await _tapText(tester, 'Pazaryeri soru asistanı');
    await expectLater(
      find.byType(FounderOsApp),
      matchesGoldenFile('A3-karar.png'),
    );
    await h.dispose(tester);
  });

  _golden('A5 · Fikir detayı (araştırmada)', (tester) async {
    final h = await _figmaSample();
    await h.pump(tester, topInset: _statusBar);
    await _tapText(tester, _researchTitle);
    await expectLater(find.byType(FounderOsApp), matchesGoldenFile('A5.png'));
    await h.dispose(tester);
  });

  _golden('A5 · Fikir detayı (dosya reddedildi)', (tester) async {
    final h = await _figmaSample();
    final id = await _researchId(h);
    final submitted = await h.briefs.submit(
      briefJson(id),
      via: ImportVia.clipboard,
    ) as Submitted;
    await h.briefs.reject(
      submitted.suggestionId,
      reason: 'Rakip fiyatları kaynaksız; resmi sayfalardan al.',
    );
    await h.pump(tester, topInset: _statusBar);
    await _tapText(tester, _researchTitle);
    await expectLater(
      find.byType(FounderOsApp),
      matchesGoldenFile('A5-reddedildi.png'),
    );
    await h.dispose(tester);
  });

  _golden('A6 · Araştırma dosyasını içe aktar (iki şema hatası)', (
    tester,
  ) async {
    final h = await _figmaSample();
    h.bridge.clipboard = agentReply(
      briefJsonWithTwoIssues(await _researchId(h)),
    );
    await h.pump(tester, topInset: _statusBar);
    await _tapText(tester, _researchTitle);
    await _tapText(tester, l.importAction);
    await _tapText(tester, l.importFromClipboard);
    await expectLater(find.byType(FounderOsApp), matchesGoldenFile('A6.png'));
    await h.dispose(tester);
  });

  _golden('A7 · Fikir detayı (dosya geldi)', (tester) async {
    final h = await _figmaSample();
    await _pendingBrief(h);
    await h.pump(tester, topInset: _statusBar);
    await _tapText(tester, _researchTitle);
    await expectLater(find.byType(FounderOsApp), matchesGoldenFile('A7.png'));
    await h.dispose(tester);
  });

  _golden('A8 · Araştırma dosyası (içerik boyu)', (tester) async {
    final h = await _figmaSample();
    await _pendingBrief(h);
    await h.pump(tester, topInset: _statusBar);
    await _tapText(tester, _researchTitle);
    await _tapText(tester, l.briefSearchLogRow(4));
    expect(find.byType(BriefScreen), findsOneWidget);
    // Ekran içerik boyuna uzatılır: önce bütün bölümler çizilsin diye uzun
    // ekran, sonra son bölümün altı + liste alt boşluğu + eylem çubuğu.
    tester.view.physicalSize = const Size(780, 12000);
    await tester.pumpAndSettle();
    final last = tester.getRect(find.byType(BriefSection).last).bottom;
    final bar = tester.getSize(find.byType(IssueActionBar)).height;
    tester.view.physicalSize = Size(780, (last + AppSpacing.l + bar) * 2);
    await tester.pumpAndSettle();
    await expectLater(find.byType(FounderOsApp), matchesGoldenFile('A8.png'));
    await h.dispose(tester);
  });
  Future<AppHarness> settingsOpen(
    WidgetTester tester, {
    String? token,
    bool healthy = true,
    bool tryLink = false,
  }) async {
    final h = AppHarness(_now);
    h.settings
      ..address = 'http://100.64.0.7:5080'
      ..token = token;
    h.team.healthy = healthy;
    await h.pump(tester, topInset: _statusBar);
    await tester.tap(find.text(l.navSettings));
    await tester.pumpAndSettle();
    if (tryLink) {
      await tester.tap(find.text(l.settingsTest));
      await tester.pumpAndSettle();
    }
    return h;
  }

  _golden('D9 · Ayarlar', (tester) async {
    final h = await settingsOpen(tester, token: 'belirtec', tryLink: true);
    await expectLater(find.byType(FounderOsApp), matchesGoldenFile('D9.png'));
    await h.dispose(tester);
  });

  _golden('D9 · Köprüye ulaşılamadı', (tester) async {
    final h = await settingsOpen(
      tester,
      token: 'belirtec',
      healthy: false,
      tryLink: true,
    );
    await expectLater(
      find.byType(FounderOsApp),
      matchesGoldenFile('D9-ulasilamadi.png'),
    );
    await h.dispose(tester);
  });

  _golden('D9 · Eşleştirilmedi', (tester) async {
    final h = await settingsOpen(tester);
    await expectLater(
      find.byType(FounderOsApp),
      matchesGoldenFile('D9-eslesmemis.png'),
    );
    await h.dispose(tester);
  });

  Future<AppHarness> projectsOpen(
    WidgetTester tester, {
    List<TeamProjectSummary> projects = const [],
    TeamFailure? failure,
  }) async {
    final h = AppHarness(_now);
    h.team
      ..projects = projects
      ..listFailure = failure;
    await h.pump(tester, topInset: _statusBar);
    await tester.tap(find.text(l.navProjects));
    await tester.pumpAndSettle();
    return h;
  }

  /// D2 örnek verisi (Figma): karar bekleyen, çalışan ve birleştirilmiş proje.
  List<TeamProjectSummary> d2Projects() => [
    summary(
      'fatura-takibi',
      name: 'Fatura Takibi',
      phase: TeamPhase.awaitingDecision,
      stage: TeamStage.scope,
      gate: 'kapsam',
      createdAt: _now.subtract(const Duration(hours: 5)),
      lastEventAt: _now.subtract(const Duration(minutes: 3)),
      lastActivity: TeamLastActivity(
        agent: 'sef',
        type: TeamEventType.result,
        text: 'Kapsam yazıldı',
        ts: _now.subtract(const Duration(minutes: 3)),
        stage: TeamStage.scope,
      ),
    ),
    summary(
      'not-defteri',
      name: 'Not Defteri',
      stage: TeamStage.develop,
      createdAt: _now.subtract(const Duration(hours: 3)),
      lastEventAt: _now.subtract(const Duration(seconds: 20)),
      lastActivity: TeamLastActivity(
        agent: 'gelistirici',
        type: TeamEventType.tool,
        text: 'Write: test/ilk_ekran_test.dart',
        ts: _now.subtract(const Duration(seconds: 20)),
        stage: TeamStage.develop,
      ),
    ),
    summary(
      'hesap-makinesi',
      name: 'Hesap Makinesi',
      phase: TeamPhase.merged,
      stage: TeamStage.merge,
      createdAt: _now.subtract(const Duration(days: 4)),
      lastEventAt: _now.subtract(const Duration(days: 2)),
      lastActivity: TeamLastActivity(
        agent: 'kopru',
        type: TeamEventType.status,
        text: 'İlk özellik ana dala birleştirildi',
        ts: _now.subtract(const Duration(days: 2)),
        stage: TeamStage.merge,
      ),
    ),
  ];

  _golden('D2 · Projeler', (tester) async {
    final h = await projectsOpen(tester, projects: d2Projects());
    await _decodeImages(tester);
    await expectLater(find.byType(FounderOsApp), matchesGoldenFile('D2.png'));
    await h.dispose(tester);
  });

  _golden('D2 · Boş', (tester) async {
    final h = await projectsOpen(tester);
    await expectLater(
      find.byType(FounderOsApp),
      matchesGoldenFile('D2-bos.png'),
    );
    await h.dispose(tester);
  });

  _golden('D2 · Köprüye ulaşılamadı', (tester) async {
    final h = await projectsOpen(tester, failure: const Unreachable());
    await expectLater(
      find.byType(FounderOsApp),
      matchesGoldenFile('D2-ulasilamadi.png'),
    );
    await h.dispose(tester);
  });

  Future<void> openNewProject(WidgetTester tester) async {
    final button = find.widgetWithText(FilledButton, l.projectsNew);
    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.pumpAndSettle();
  }

  _golden('D8 · Yeni proje', (tester) async {
    final h = await projectsOpen(tester, projects: d2Projects());
    await openNewProject(tester);
    await tester.enterText(
      find.byKey(const ValueKey('new-project-name')),
      'Fatura Takibi',
    );
    await tester.enterText(
      find.byKey(const ValueKey('new-project-idea')),
      'Serbest çalışanlar için fatura ve tahsilat takibi: fatura ekle, '
      'vadesi geçeni hatırlat, aylık özet göster.',
    );
    await tester.pumpAndSettle();
    await _decodeImages(tester);
    await expectLater(find.byType(FounderOsApp), matchesGoldenFile('D8.png'));
    await h.dispose(tester);
  });

  _golden('D8 · Sınır', (tester) async {
    final h = await projectsOpen(tester, projects: d2Projects());
    h.team.createFailures.add(
      const Rejected(
        'En çok 2 aktif proje olabilir.',
        rule: 'activeProjects',
        activeNames: ['Fatura Takibi', 'Not Defteri'],
      ),
    );
    await openNewProject(tester);
    await tester.enterText(
      find.byKey(const ValueKey('new-project-name')),
      'Sayaç',
    );
    await tester.enterText(
      find.byKey(const ValueKey('new-project-idea')),
      'Tek ekranlı bir sayaç: artır, azalt, sıfırla.',
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('new-project-submit')));
    await tester.pumpAndSettle();
    await _decodeImages(tester);
    await expectLater(
      find.byType(FounderOsApp),
      matchesGoldenFile('D8-sinir.png'),
    );
    await h.dispose(tester);
  });

  // D3-D10, D13, D15: saatler yerel duvar saatinden kurulur (makinenin saat
  // diliminden bağımsız). Olaylar yerel 14:58'den başlar; an 15:10. Yol
  // haritalı örnekler (D6, D13, D15) birleşmeyi yerel 17:58'de çizer.
  DateTime local(int hour, int minute) =>
      DateTime(2026, 11, 25, hour, minute).toUtc();
  final detailNow = local(15, 10);
  TeamEvent at(
    int id,
    DateTime ts,
    String agent,
    TeamStage stage,
    String text, {
    String jobId = 'j-research',
    TeamEventType type = TeamEventType.tool,
  }) => event(
    id,
    agent: agent,
    stage: stage,
    text: text,
    jobId: jobId,
    type: type,
    ts: ts,
  );

  final researchSteps = [
    at(
      1,
      local(14, 58),
      'arastirmaci',
      TeamStage.research,
      'WebSearch: not defteri uygulamaları',
    ),
    at(
      2,
      local(14, 59),
      'arastirmaci',
      TeamStage.research,
      'WebFetch: https://play.google.com/store/apps',
    ),
    at(
      3,
      local(15, 0),
      'arastirmaci',
      TeamStage.research,
      'Araştırma bitti',
      type: TeamEventType.result,
    ),
  ];
  final scopeSteps = [
    at(
      4,
      local(15, 0),
      'sef',
      TeamStage.scope,
      'Read: cikti/arastirma.md',
      jobId: 'j-scope',
    ),
    at(
      5,
      local(15, 2),
      'sef',
      TeamStage.scope,
      'Kapsam yazıldı',
      jobId: 'j-scope',
      type: TeamEventType.result,
    ),
  ];
  final approvedScope = at(
    6,
    local(15, 3),
    'kullanici',
    TeamStage.scope,
    'Onaylandı',
    jobId: 'j-scope',
    type: TeamEventType.status,
  );
  final developSteps = [
    at(
      7,
      local(15, 4),
      'gelistirici',
      TeamStage.develop,
      'Bash: flutter create .',
      jobId: 'j-develop',
    ),
    at(
      8,
      local(15, 6),
      'gelistirici',
      TeamStage.develop,
      'Edit: lib/main.dart',
      jobId: 'j-develop',
    ),
    at(
      9,
      local(15, 7),
      'gelistirici',
      TeamStage.develop,
      'Reddedildi: git status',
      jobId: 'j-develop',
    ),
    at(
      10,
      local(15, 8),
      'gelistirici',
      TeamStage.develop,
      'Write: test/note_list_test.dart',
      jobId: 'j-develop',
    ),
    at(
      11,
      local(15, 9),
      'gelistirici',
      TeamStage.develop,
      'Bash: flutter test',
      jobId: 'j-develop',
    ),
  ];

  const researchDoc = '# Araştırma\n\n4 rakip, 6 kaynak.\n';
  const faturaIdea =
      'Serbest çalışanlar için fatura ve tahsilat takibi yapan mobil uygulama.';

  TeamProject notDefteri() => project(
    jobs: [
      job(
        'j-research',
        TeamStage.research,
        TeamJobStatus.done,
        result: researchDoc,
        at: local(15, 0),
      ),
      job(
        'j-scope',
        TeamStage.scope,
        TeamJobStatus.approved,
        result: scopeDoc,
        at: local(15, 2),
      ),
      job(
        'j-develop',
        TeamStage.develop,
        TeamJobStatus.running,
        at: local(15, 6),
      ),
    ],
  );

  TeamProject faturaScope({String doc = scopeDoc}) => project(
    id: 'fatura-takibi',
    name: 'Fatura Takibi',
    idea: faturaIdea,
    phase: TeamPhase.awaitingDecision,
    stage: TeamStage.scope,
    gate: 'kapsam',
    jobs: [
      job(
        'j-research',
        TeamStage.research,
        TeamJobStatus.done,
        result: researchDoc,
        at: local(15, 0),
      ),
      job(
        'j-scope',
        TeamStage.scope,
        TeamJobStatus.waitingGate,
        result: doc,
        at: local(15, 2),
      ),
    ],
  );

  Future<AppHarness> detailOpen(
    WidgetTester tester,
    TeamProject p,
    List<TeamEvent> history,
  ) async {
    final h = AppHarness(detailNow);
    h.team
      ..projects = [summary(p.id, name: p.name)]
      ..details[p.id] = p
      ..history.addAll(history);
    await h.pump(tester, topInset: _statusBar);
    await tester.tap(find.text(l.navProjects));
    await tester.pumpAndSettle();
    await tester.tap(find.text(p.name));
    await tester.pumpAndSettle();
    await _decodeImages(tester);
    return h;
  }

  Future<void> shoot(WidgetTester tester, String file) =>
      expectLater(find.byType(FounderOsApp), matchesGoldenFile(file));

  _golden('D3 · Proje, çalışıyor', (tester) async {
    final h = await detailOpen(tester, notDefteri(), [
      ...researchSteps,
      ...scopeSteps,
      approvedScope,
      ...developSteps,
    ]);
    await shoot(tester, 'D3.png');
    await h.dispose(tester);
  });

  _golden('D3 · Birleştirildi', (tester) async {
    final merged = project(
      phase: TeamPhase.merged,
      stage: TeamStage.merge,
      jobs: [
        job(
          'j-research',
          TeamStage.research,
          TeamJobStatus.done,
          result: researchDoc,
          at: local(15, 0),
        ),
        job(
          'j-scope',
          TeamStage.scope,
          TeamJobStatus.approved,
          result: scopeDoc,
          at: local(15, 2),
        ),
        job(
          'j-develop',
          TeamStage.develop,
          TeamJobStatus.done,
          result: developDoc,
          at: local(15, 6),
        ),
        job(
          'j-verify',
          TeamStage.verify,
          TeamJobStatus.done,
          result: '# Doğrulama',
          at: local(15, 7),
        ),
        job(
          'j-review',
          TeamStage.review,
          TeamJobStatus.approved,
          result: reviewDoc,
          at: local(15, 8),
        ),
        job('j-merge', TeamStage.merge, TeamJobStatus.done, at: local(15, 9)),
      ],
    );
    final h = await detailOpen(tester, merged, [
      at(
        20,
        local(15, 8),
        'inceleyici',
        TeamStage.review,
        'İnceleme bitti',
        jobId: 'j-review',
        type: TeamEventType.result,
      ),
      at(
        21,
        local(15, 9),
        'kullanici',
        TeamStage.review,
        'Onaylandı',
        jobId: 'j-review',
        type: TeamEventType.status,
      ),
      at(
        22,
        local(15, 9),
        'kopru',
        TeamStage.merge,
        "main'e birleştirildi",
        jobId: 'j-merge',
        type: TeamEventType.result,
      ),
    ]);
    await shoot(tester, 'D3-birlestirildi.png');
    await h.dispose(tester);
  });

  _golden('D3 · Durduruldu', (tester) async {
    final stopped = project(
      phase: TeamPhase.stopped,
      stage: TeamStage.scope,
      jobs: [
        job(
          'j-research',
          TeamStage.research,
          TeamJobStatus.done,
          result: researchDoc,
          at: local(15, 0),
        ),
        job(
          'j-scope',
          TeamStage.scope,
          TeamJobStatus.rejected,
          result: scopeDoc,
          at: local(15, 3),
        ),
      ],
    );
    final h = await detailOpen(tester, stopped, [
      ...researchSteps,
      ...scopeSteps,
      at(
        6,
        local(15, 3),
        'kullanici',
        TeamStage.scope,
        'Reddedildi: Kapsam çok geniş',
        jobId: 'j-scope',
        type: TeamEventType.status,
      ),
    ]);
    await shoot(tester, 'D3-durduruldu.png');
    await h.dispose(tester);
  });

  _golden('D4 · Kapsam kararı', (tester) async {
    final h = await detailOpen(tester, faturaScope(), [
      ...researchSteps,
      ...scopeSteps,
    ]);
    await shoot(tester, 'D4.png');
    await h.dispose(tester);
  });

  _golden('D4 · Özetsiz belge', (tester) async {
    final h = await detailOpen(
      tester,
      faturaScope(doc: 'Kapsam taslağı: başlıklar henüz yazılmadı.'),
      [...researchSteps, ...scopeSteps],
    );
    await shoot(tester, 'D4-ozetsiz.png');
    await h.dispose(tester);
  });

  _golden('D5 · Birleştirme kararı', (tester) async {
    final merge = project(
      phase: TeamPhase.awaitingDecision,
      stage: TeamStage.review,
      gate: 'birlestirme',
      jobs: [
        job(
          'j-research',
          TeamStage.research,
          TeamJobStatus.done,
          result: researchDoc,
          at: local(15, 0),
        ),
        job(
          'j-scope',
          TeamStage.scope,
          TeamJobStatus.approved,
          result: scopeDoc,
          at: local(15, 2),
        ),
        job(
          'j-develop',
          TeamStage.develop,
          TeamJobStatus.done,
          result: developDoc,
          at: local(15, 6),
        ),
        job(
          'j-verify',
          TeamStage.verify,
          TeamJobStatus.done,
          result: '# Doğrulama',
          at: local(15, 7),
        ),
        job(
          'j-review',
          TeamStage.review,
          TeamJobStatus.waitingGate,
          result: reviewDoc,
          at: local(15, 8),
        ),
      ],
    );
    final h = await detailOpen(tester, merge, const []);
    await shoot(tester, 'D5.png');
    await h.dispose(tester);
  });

  _golden('D14 · Planı düzelt', (tester) async {
    final gate = planGateProject();
    final p = project(
      id: 'fatura-takibi',
      name: 'Fatura Takibi',
      idea: faturaIdea,
      phase: gate.phase,
      stage: gate.stage,
      gate: gate.gate,
      features: [
        for (final (i, title) in buildingTitles.take(4).indexed)
          TeamFeature(
            seq: i + 1,
            kind: TeamFeatureKind.feature,
            title: title,
            state: TeamFeatureState.pending,
          ),
      ],
      roadmap: const TeamRoadmap(total: 4, merged: 0),
      jobs: gate.jobs,
    );
    final h = await detailOpen(tester, p, const []);
    await _tapText(tester, l.gateRevise);
    await tester.enterText(
      find.byKey(const ValueKey('note-sheet-field')),
      'CSV dışa aktarmayı çıkar. Vade hatırlatmasını ikinci sıraya al.',
    );
    await tester.pumpAndSettle();
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    await _decodeImages(tester);
    await shoot(tester, 'D14.png');
    await h.dispose(tester);
  });

  _golden('D17 · Harcama', (tester) async {
    final p = faturaUsageProject();
    final h = AppHarness(detailNow);
    h.team
      ..projects = [summary(p.id, name: p.name)]
      ..details[p.id] = p;
    await h.pump(tester, topInset: _statusBar);
    await tester.tap(find.text(l.navProjects));
    await tester.pumpAndSettle();
    await tester.tap(find.text(p.name));
    await tester.pumpAndSettle();
    unawaited(
      GoRouter.of(tester.element(find.byType(Scaffold).first))
          .push('/proje/${p.id}/harcama'),
    );
    await tester.pumpAndSettle();
    await _decodeImages(tester);
    await shoot(tester, 'D17.png');
    await h.dispose(tester);
  });

  _golden('D6 · Takıldı', (tester) async {
    final failed = project(
      id: 'fatura-takibi',
      name: 'Fatura Takibi',
      idea: faturaIdea,
      phase: TeamPhase.failed,
      stage: TeamStage.verify,
      jobs: [
        job('j-research', TeamStage.research, TeamJobStatus.done),
        job('j-scope', TeamStage.scope, TeamJobStatus.approved),
        job(
          'j-develop',
          TeamStage.develop,
          TeamJobStatus.done,
          result: developDoc,
          at: local(15, 19),
        ),
        job(
          'j-verify',
          TeamStage.verify,
          TeamJobStatus.failed,
          at: local(15, 21),
          error:
              'Doğrulama başarısız\n'
              'flutter test 2 testte kaldı. Geliştirme dalı olduğu gibi '
              'duruyor, ana dal temiz.',
        ),
      ],
    );
    final h = await detailOpen(tester, failed, [
      at(
        30,
        local(15, 19),
        'gelistirici',
        TeamStage.develop,
        'Geliştirme bitti',
        jobId: 'j-develop',
        type: TeamEventType.result,
      ),
      at(
        31,
        local(15, 20),
        'kopru',
        TeamStage.verify,
        'flutter analyze: geçti',
        jobId: 'j-verify',
      ),
      at(
        32,
        local(15, 21),
        'kopru',
        TeamStage.verify,
        'flutter test: başarısız',
        jobId: 'j-verify',
      ),
    ]);
    await shoot(tester, 'D6.png');
    await h.dispose(tester);
  });

  // S6: takılı ve yol haritalı proje; hata kartının altında yol haritası.
  _golden('D6 · Takıldı, yol haritası', (tester) async {
    final h = await detailOpen(
      tester,
      buildingProject(phase: TeamPhase.failed, at: local(17, 58)),
      const [],
    );
    await shoot(tester, 'D6-yol-haritasi.png');
    await h.dispose(tester);
  });

  _golden('D7 · Belge', (tester) async {
    final h = await detailOpen(tester, faturaScope(), [
      ...researchSteps,
      ...scopeSteps,
    ]);
    await _tapText(tester, l.scopeReadAll);
    await _decodeImages(tester);
    await shoot(tester, 'D7.png');
    await h.dispose(tester);
  });

  _golden('D10 · Tüm adımlar', (tester) async {
    final history = [
      ...researchSteps,
      ...scopeSteps,
      approvedScope,
      ...developSteps,
    ];
    final h = await detailOpen(tester, notDefteri(), history);
    await _tapText(tester, l.feedAllSteps(history.length));
    await _decodeImages(tester);
    await shoot(tester, 'D10.png');
    await h.dispose(tester);
  });

  /// D13 ve D15 örnek verisi: Fatura Takibi yol haritası açık.
  Future<AppHarness> faturaRoadmap(WidgetTester tester) async {
    TeamFeature f(
      int seq,
      String title,
      String summary,
      TeamFeatureState state, [
      TeamFeatureKind kind = TeamFeatureKind.feature,
    ]) => TeamFeature(
      seq: seq,
      kind: kind,
      title: title,
      summary: summary,
      state: state,
    );
    TeamJob featureJob(String id, TeamStage stage, TeamJobStatus s, int seq) =>
        TeamJob(
          id: id,
          projectId: 'fatura-takibi',
          stage: stage,
          status: s,
          createdAt: local(17, 58),
          updatedAt: local(17, 58),
          featureSeq: seq,
        );
    final p = TeamProject(
      id: 'fatura-takibi',
      name: 'Fatura Takibi',
      idea: faturaIdea,
      createdAt: local(17, 58),
      phase: TeamPhase.working,
      stage: TeamStage.develop,
      roadmap: const TeamRoadmap(total: 6, merged: 1),
      features: [
        f(
          1,
          'Fatura ekleme ve listeleme',
          'Fatura eklenir, listede tutar ve vadeyle görünür.',
          TeamFeatureState.merged,
        ),
        f(
          2,
          'Ödendi işaretleme',
          'Fatura ödendi olarak işaretlenir ve ayrı listelenir.',
          TeamFeatureState.active,
        ),
        f(
          3,
          'Vade hatırlatması',
          'Vadesi geçen faturalar için bildirim.',
          TeamFeatureState.pending,
        ),
        f(
          4,
          'Aylık tahsilat özeti',
          'Ay bazında tahsil edilen ve bekleyen toplam.',
          TeamFeatureState.pending,
        ),
        f(
          5,
          'CSV dışa aktarma',
          'Fatura listesi dosya olarak paylaşılır.',
          TeamFeatureState.pending,
        ),
        f(
          6,
          'Listeyi müşteriye göre süz',
          'Müşteri adına göre filtre.',
          TeamFeatureState.pending,
          TeamFeatureKind.request,
        ),
      ],
      jobs: [
        featureJob('a', TeamStage.merge, TeamJobStatus.done, 1),
        featureJob('b', TeamStage.develop, TeamJobStatus.running, 2),
      ],
    );
    final h = AppHarness(detailNow);
    h.team
      ..projects = [summary(p.id, name: p.name)]
      ..details[p.id] = p;
    await h.pump(tester, topInset: _statusBar);
    await tester.tap(find.text(l.navProjects));
    await tester.pumpAndSettle();
    await tester.tap(find.text(p.name));
    await tester.pumpAndSettle();
    unawaited(
      GoRouter.of(tester.element(find.byType(Scaffold).first))
          .push('/proje/${p.id}/yol-haritasi'),
    );
    await tester.pumpAndSettle();
    await _decodeImages(tester);
    return h;
  }

  _golden('D13 · Yol haritası', (tester) async {
    final h = await faturaRoadmap(tester);
    await shoot(tester, 'D13.png');
    await h.dispose(tester);
  });

  _golden('D15 · Düzeltme iste', (tester) async {
    final h = await faturaRoadmap(tester);
    await tester.tap(find.byKey(const ValueKey('roadmap-fix-1')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('note-sheet-field')),
      'Tutar alanı virgüllü sayıyı kabul etmiyor. 1.250,50 yazılabilmeli.',
    );
    await tester.pumpAndSettle();
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    await _decodeImages(tester);
    await shoot(tester, 'D15.png');
    await h.dispose(tester);
  });

  // D12: an yerel 15:50. Beş işten ilki tam zinciriyle (görev tanımı,
  // geliştirme, doğrulama, inceleme) 15:42'de birleşti; ikincisinin görev
  // tanımı 15:44'te yazıldı, geliştirme 15:46'dan beri sürüyor. Şerit süren
  // maddeye bakar: inceleyici "Sırada".
  _golden('D12 · Proje, yapım', (tester) async {
    TeamJob featureJob(
      String id,
      TeamStage stage,
      TeamJobStatus status,
      int seq,
      DateTime at,
    ) => job(id, stage, status, featureSeq: seq, at: at);
    final p = project(
      id: 'fatura-takibi',
      name: 'Fatura Takibi',
      idea: faturaIdea,
      roadmap: const TeamRoadmap(
        total: 5,
        merged: 1,
        current: TeamRoadmapCurrent(
          seq: 2,
          title: 'Ödendi işaretleme',
          kind: TeamFeatureKind.feature,
        ),
      ),
      features: [
        for (final (seq, title, state) in [
          (1, 'Fatura ekleme ve listeleme', TeamFeatureState.merged),
          (2, 'Ödendi işaretleme', TeamFeatureState.active),
          (3, 'Vade hatırlatması', TeamFeatureState.pending),
          (4, 'Aylık tahsilat özeti', TeamFeatureState.pending),
          (5, 'CSV dışa aktarma', TeamFeatureState.pending),
        ])
          TeamFeature(
            seq: seq,
            kind: TeamFeatureKind.feature,
            title: title,
            state: state,
          ),
      ],
      jobs: [
        job(
          'j-research',
          TeamStage.research,
          TeamJobStatus.done,
          result: researchDoc,
          at: local(15, 0),
        ),
        job(
          'j-scope',
          TeamStage.scope,
          TeamJobStatus.approved,
          result: scopeDoc,
          at: local(15, 2),
        ),
        job(
          'j-plan',
          TeamStage.plan,
          TeamJobStatus.approved,
          result: planDoc,
          at: local(15, 10),
        ),
        featureJob(
          'j-spec-1',
          TeamStage.spec,
          TeamJobStatus.done,
          1,
          local(15, 12),
        ),
        featureJob(
          'j-develop-1',
          TeamStage.develop,
          TeamJobStatus.done,
          1,
          local(15, 30),
        ),
        featureJob(
          'j-verify-1',
          TeamStage.verify,
          TeamJobStatus.done,
          1,
          local(15, 35),
        ),
        featureJob(
          'j-review-1',
          TeamStage.review,
          TeamJobStatus.done,
          1,
          local(15, 40),
        ),
        featureJob(
          'j-merge-1',
          TeamStage.merge,
          TeamJobStatus.done,
          1,
          local(15, 42),
        ),
        featureJob(
          'j-spec-2',
          TeamStage.spec,
          TeamJobStatus.done,
          2,
          local(15, 44),
        ),
        featureJob(
          'j-develop-2',
          TeamStage.develop,
          TeamJobStatus.running,
          2,
          local(15, 46),
        ),
      ],
    );
    TeamEvent step(
      int id,
      int minute,
      String agent,
      TeamStage stage,
      String text, {
      required String jobId,
      TeamEventType type = TeamEventType.tool,
    }) => event(
      id,
      agent: agent,
      stage: stage,
      text: text,
      jobId: jobId,
      type: type,
      ts: local(15, minute),
      featureSeq: 2,
    );
    final history = [
      step(
        1,
        42,
        'mimar',
        TeamStage.spec,
        'Read: cikti/mimari.md',
        jobId: 'j-spec-2',
      ),
      step(
        2,
        43,
        'mimar',
        TeamStage.spec,
        'Read: lib/main.dart',
        jobId: 'j-spec-2',
      ),
      step(
        3,
        44,
        'mimar',
        TeamStage.spec,
        '# Görev tanımı',
        jobId: 'j-spec-2',
        type: TeamEventType.result,
      ),
      step(
        4,
        46,
        'gelistirici',
        TeamStage.develop,
        'Read: cikti/gorev-2.md',
        jobId: 'j-develop-2',
      ),
      step(
        5,
        47,
        'gelistirici',
        TeamStage.develop,
        'Edit: lib/invoice_list.dart',
        jobId: 'j-develop-2',
      ),
      step(
        6,
        48,
        'gelistirici',
        TeamStage.develop,
        'Bash: flutter test',
        jobId: 'j-develop-2',
      ),
      step(
        7,
        49,
        'gelistirici',
        TeamStage.develop,
        'Write: test/odendi_test.dart',
        jobId: 'j-develop-2',
      ),
    ];
    final h = AppHarness(local(15, 50));
    h.team
      ..projects = [summary(p.id, name: p.name)]
      ..details[p.id] = p
      ..history.addAll(history);
    await h.pump(tester, topInset: _statusBar);
    await tester.tap(find.text(l.navProjects));
    await tester.pumpAndSettle();
    await tester.tap(find.text(p.name));
    await tester.pumpAndSettle();
    await _decodeImages(tester);
    await shoot(tester, 'D12.png');
    await h.dispose(tester);
  });

  // D1: an yerel 15:10; Not Defteri'nde geliştirici testleri çalıştırıyor,
  // Fatura Takibi'nde şefin kapsamı 3 dakikadır kararını bekliyor.
  TeamProject faturaGate() => project(
    id: 'fatura-takibi',
    name: 'Fatura Takibi',
    idea: faturaIdea,
    phase: TeamPhase.awaitingDecision,
    stage: TeamStage.scope,
    gate: 'kapsam',
    jobs: [
      job(
        'f-research',
        TeamStage.research,
        TeamJobStatus.done,
        projectId: 'fatura-takibi',
        at: local(14, 50),
      ),
      job(
        'f-scope',
        TeamStage.scope,
        TeamJobStatus.waitingGate,
        result: scopeDoc,
        projectId: 'fatura-takibi',
        at: local(15, 7),
      ),
    ],
  );

  TeamProjectSummary faturaSummary() => summary(
    'fatura-takibi',
    name: 'Fatura Takibi',
    phase: TeamPhase.awaitingDecision,
    stage: TeamStage.scope,
    gate: 'kapsam',
    createdAt: local(14, 40),
    lastEventAt: local(15, 7),
  );

  TeamProjectSummary notSummary() => summary(
    'not-defteri',
    name: 'Not Defteri',
    createdAt: local(14, 57),
    lastEventAt: local(15, 9),
  );

  Future<AppHarness> todayOpen(
    WidgetTester tester, {
    List<TeamProjectSummary> projects = const [],
    List<TeamProject> details = const [],
    List<TeamEvent> history = const [],
    TeamFailure? failure,
    double width = 390,
    double height = 844,
    int limit = 2,
  }) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    final h = AppHarness(detailNow);
    h.team
      ..projects = projects
      ..activeLimit = limit
      ..listFailure = failure
      ..history.addAll(history);
    for (final p in details) {
      h.team.details[p.id] = p;
    }
    await h.pump(tester, topInset: _statusBar);
    if (width != 390 || height != 844) {
      tester.view.physicalSize = Size(width * 2, height * 2);
      await tester.pumpAndSettle();
    }
    await tester.tap(find.text(l.navToday));
    await tester.pumpAndSettle();
    await _decodeImages(tester);
    return h;
  }

  _golden('D1 · Bugün', (tester) async {
    final h = await todayOpen(
      tester,
      projects: [faturaSummary(), notSummary()],
      details: [faturaGate(), notDefteri()],
      history: developSteps,
    );
    await shoot(tester, 'D1.png');
    await h.dispose(tester);
  });

  _golden('D1 · Karar bekliyor', (tester) async {
    final h = await todayOpen(
      tester,
      projects: [faturaSummary()],
      details: [faturaGate()],
    );
    await shoot(tester, 'D1-karar-bekliyor.png');
    await h.dispose(tester);
  });

  _golden('D1 · Takıldı', (tester) async {
    final failed = project(
      phase: TeamPhase.failed,
      stage: TeamStage.verify,
      jobs: [
        job('j-research', TeamStage.research, TeamJobStatus.done),
        job('j-scope', TeamStage.scope, TeamJobStatus.approved),
        job('j-develop', TeamStage.develop, TeamJobStatus.done),
        job(
          'j-verify',
          TeamStage.verify,
          TeamJobStatus.failed,
          at: local(15, 8),
          error:
              'Doğrulama başarısız\n'
              'flutter test 2 testte kaldı.',
        ),
      ],
    );
    final h = await todayOpen(
      tester,
      projects: [
        summary(
          'not-defteri',
          name: 'Not Defteri',
          phase: TeamPhase.failed,
          stage: TeamStage.verify,
          lastEventAt: local(15, 8),
        ),
      ],
      details: [failed],
    );
    await shoot(tester, 'D1-takildi.png');
    await h.dispose(tester);
  });

  // Kapsam 3, kalite eşiği 5, düşen 9 dakikadır bekliyor: kapılar önde, düşen
  // en uzun beklese de sonda. Üç kart 844 dp'ye sığmaz; ekran 1300 dp'dir.
  _golden('D1 · Karar kuyruğu', (tester) async {
    final quality = project(
      id: 'kasa-defteri',
      name: 'Kasa Defteri',
      phase: TeamPhase.awaitingDecision,
      stage: TeamStage.review,
      gate: 'birlestirme',
      jobs: [
        job(
          'k-review',
          TeamStage.review,
          TeamJobStatus.waitingGate,
          projectId: 'kasa-defteri',
          result: reviewDoc,
          featureSeq: 1,
          quality: const TeamQuality(passed: false, issues: ['test eksik']),
          at: local(15, 5),
        ),
      ],
    );
    final failed = project(
      phase: TeamPhase.failed,
      stage: TeamStage.develop,
      jobs: [
        job(
          'j-develop',
          TeamStage.develop,
          TeamJobStatus.failed,
          at: local(15, 1),
          error: 'Derleme düştü.',
        ),
      ],
    );
    final h = await todayOpen(
      tester,
      projects: [
        summary(
          'not-defteri',
          name: 'Not Defteri',
          phase: TeamPhase.failed,
          lastEventAt: local(15, 1),
        ),
        faturaSummary(),
        summary(
          'kasa-defteri',
          name: 'Kasa Defteri',
          phase: TeamPhase.awaitingDecision,
          stage: TeamStage.review,
          gate: 'birlestirme',
          lastEventAt: local(15, 5),
        ),
      ],
      details: [failed, faturaGate(), quality],
      height: 1300,
      limit: 3,
    );
    await shoot(tester, 'D1-kuyruk.png');
    await h.dispose(tester);
  });

  // Koşan proje önde: süren maddesi ve yol haritası var; sıradaki projede
  // inceleme önceki işi bekliyor. İki kart 844 dp'ye sığmaz; ekran 1100 dp'dir.
  _golden('D1 · Bugünün planı', (tester) async {
    final building = buildingProject();
    final queued = project(
      id: 'kasa-defteri',
      name: 'Kasa Defteri',
      stage: TeamStage.review,
      jobs: [
        job(
          'k-review',
          TeamStage.review,
          TeamJobStatus.queued,
          projectId: 'kasa-defteri',
          at: local(15, 6),
        ),
      ],
    );
    final h = await todayOpen(
      tester,
      projects: [
        summary(
          'kasa-defteri',
          name: 'Kasa Defteri',
          stage: TeamStage.review,
          createdAt: local(14, 40),
          lastEventAt: local(15, 6),
        ),
        TeamProjectSummary(
          id: building.id,
          name: building.name,
          idea: building.idea,
          createdAt: local(14, 57),
          phase: building.phase,
          stage: building.stage,
          lastEventAt: local(15, 9),
          roadmap: building.roadmap,
        ),
      ],
      details: [building, queued],
      height: 1100,
    );
    await shoot(tester, 'D1-plan.png');
    await h.dispose(tester);
  });

  _golden('D1 · Boşta', (tester) async {
    final h = await todayOpen(tester);
    await shoot(tester, 'D1-bosta.png');
    await h.dispose(tester);
  });

  _golden('D1 · Köprü yok', (tester) async {
    final h = await todayOpen(tester, failure: const NotConfigured());
    await shoot(tester, 'D1-kopru-yok.png');
    await h.dispose(tester);
  });

  _golden('D1 · 320 dp', (tester) async {
    final h = await todayOpen(
      tester,
      projects: [faturaSummary(), notSummary()],
      details: [faturaGate(), notDefteri()],
      history: developSteps,
      width: 320,
    );
    await shoot(tester, 'D1-320dp.png');
    await h.dispose(tester);
  });
}
