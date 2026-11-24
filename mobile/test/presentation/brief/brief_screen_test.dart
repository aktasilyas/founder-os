import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:founder_os/app/router.dart';
import 'package:founder_os/domain/brief/brief_repository.dart';
import 'package:founder_os/domain/ideas/idea.dart';
import 'package:founder_os/domain/ideas/idea_status.dart';
import 'package:founder_os/l10n/app_localizations.dart';
import 'package:founder_os/presentation/brief/agent_bridge.dart';
import 'package:founder_os/presentation/brief/brief_screen.dart';
import 'package:founder_os/presentation/brief/widgets/source_chip.dart';
import 'package:founder_os/presentation/common/app_buttons.dart';
import 'package:founder_os/presentation/ideas/ideas_screen.dart';

import '../../support/app_harness.dart';
import '../../support/brief_fixture.dart';
import '../../support/fake_agent_bridge.dart';
import '../../support/pump_app.dart';

final _now = DateTime(2026, 11, 24, 12).toUtc();

final l = lookupAppLocalizations(const Locale('tr'));

Future<(AppHarness, Idea)> _withBrief(Map<String, Object?> json) async {
  final h = AppHarness(_now.subtract(const Duration(hours: 26)));
  final idea = await h.repo.capture(
    title: 'Kalem SDK',
    importance: Importance.high,
  );
  h.clock.advance(const Duration(hours: 25));
  await h.repo.startResearch(idea.id);
  h.clock.advance(const Duration(hours: 1));
  final withId = {...json, 'ideaId': idea.id};
  expect(
    await h.briefs.submit(withId, via: ImportVia.clipboard),
    isA<Submitted>(),
  );
  return (h, idea);
}

/// A8'i açar; ekran bütün bölümler çizilsin diye uzun.
Future<void> _openBrief(WidgetTester tester, AppHarness h, String id) async {
  await h.pump(tester);
  tester.view.physicalSize = const Size(780, 9000);
  await tester.pumpAndSettle();
  unawaited(
    ProviderScope.containerOf(tester.element(find.byType(IdeasScreen)))
        .read(routerProvider)
        .push('/fikir/$id/dosya'),
  );
  await tester.pumpAndSettle();
}

Finder _inScreen(Finder f) =>
    find.descendant(of: find.byType(BriefScreen), matching: f);

void main() {
  testWidgets('A8: bütün bölümler sırasıyla; boş bölüm Kayıt yok; hukuki not '
      've zayıf sinyal etiketi görünür', (tester) async {
    final (h, idea) = await _withBrief(
      richBriefJson('x', over: {'risks': <Object>[]}),
    );
    await _openBrief(tester, h, idea.id);

    expect(find.byType(BriefScreen), findsOneWidget);
    expect(_inScreen(find.text(l.briefCardTitle)), findsOneWidget);
    expect(_inScreen(find.text(l.briefTagSuggested)), findsOneWidget);
    expect(_inScreen(find.textContaining(l.briefViaClipboard)), findsOneWidget);

    final titles = [
      l.briefSummary,
      l.briefProblem,
      l.briefDemand,
      l.briefCompetitors,
      l.briefComplaints,
      l.briefRegulatory,
      l.briefTrends,
      l.briefPlatforms,
      l.briefRisks,
      l.briefOpenQuestions,
      l.briefAgentVerdict(l.statusGo),
      l.briefSearchLog,
    ];
    var last = double.negativeInfinity;
    for (final t in titles) {
      final f = _inScreen(find.text(t));
      expect(f, findsOneWidget, reason: t);
      final y = tester.getTopLeft(f).dy;
      expect(y, greaterThan(last), reason: t);
      last = y;
    }

    // Boş bölüm görünür: Riskler'in hemen altında "Kayıt yok."
    final empty = _inScreen(find.text(l.briefEmpty));
    expect(empty, findsOneWidget);
    final emptyY = tester.getTopLeft(empty).dy;
    expect(emptyY, greaterThan(tester.getTopLeft(find.text(l.briefRisks)).dy));
    expect(
      emptyY,
      lessThan(tester.getTopLeft(find.text(l.briefOpenQuestions)).dy),
    );

    expect(_inScreen(find.text(l.briefLegalNote)), findsOneWidget);
    expect(_inScreen(find.text(l.briefWeakSignal)), findsOneWidget);
    expect(_inScreen(find.text(l.briefDirection('flat'))), findsOneWidget);
    // Her kaynaklı kayıtta alan adı ve erişim tarihi (9 kayıt).
    expect(
      _inScreen(find.text(l.briefAccessed('2026-11-24'))),
      findsNWidgets(9),
    );
    expect(_inScreen(find.text(l.briefWho)), findsOneWidget);
    expect(_inScreen(find.text(l.briefPain)), findsOneWidget);
    expect(_inScreen(find.text(l.briefAlternatives)), findsOneWidget);
    expect(_inScreen(find.text(l.briefStrength('medium'))), findsOneWidget);
    expect(_inScreen(find.text(l.briefStrength('weak'))), findsOneWidget);
    expect(_inScreen(find.text(l.briefGap('kalem desteği sınırlı'))), findsOne);
    expect(
      _inScreen(
        find.text(
          l.briefRisk(
            'SDK kullanıcı verisi toplamazsa yük '
            'doğmaz',
          ),
        ),
      ),
      findsOneWidget,
    );
    expect(_inScreen(find.text(l.briefConfidence('medium'))), findsOneWidget);
    expect(_inScreen(find.textContaining('Aradaki boşluk')), findsOneWidget);
    expect(_inScreen(find.text('flutter handwriting package')), findsOne);

    // Alt çubuk A7 ile aynı.
    expect(find.widgetWithText(SecondaryButton, l.briefReject), findsOne);
    expect(find.widgetWithText(PrimaryButton, l.briefAccept), findsOne);

    await h.dispose(tester);
  });

  testWidgets('kaynak çipi: dokununca dış tarayıcı, uzun basınca adres '
      'kopyalanır', (tester) async {
    final (h, idea) = await _withBrief(richBriefJson('x'));
    await _openBrief(tester, h, idea.id);

    final chip = _inScreen(find.text('nutrient.io'));
    expect(chip, findsOneWidget);
    await tester.tap(chip);
    await tester.pumpAndSettle();
    expect(h.bridge.opened, [
      Uri.parse('https://www.nutrient.io/sdk/flutter/'),
    ]);

    await tester.longPress(chip);
    await tester.pumpAndSettle();
    expect(h.bridge.copied, ['https://www.nutrient.io/sdk/flutter/']);
    expect(find.text(l.sourceCopied), findsOneWidget);

    // Ekran okuyucu tam adresi okur.
    expect(
      find.bySemanticsLabel('https://www.nutrient.io/sdk/flutter/'),
      findsOneWidget,
    );

    h.bridge.openResult = false;
    await tester.tap(chip);
    await tester.pumpAndSettle();
    expect(find.text(l.sourceOpenFailed), findsOneWidget);

    await h.dispose(tester);
  });

  testWidgets('kaynak çipi: tam http(s) olmayan adres düz metindir, '
      'dokunulamaz', (tester) async {
    final bridge = FakeAgentBridge();
    await pumpApp(
      tester,
      const Column(
        children: [
          SourceChip('javascript:alert(1)'),
          SourceChip('https://ornek'),
        ],
      ),
      overrides: [agentBridgeProvider.overrideWithValue(bridge)],
    );

    expect(find.byType(InkWell), findsNothing);
    await tester.tap(find.text('javascript:alert(1)'));
    await tester.longPress(find.text('https://ornek'));
    await tester.pumpAndSettle();
    expect(bridge.opened, isEmpty);
    expect(bridge.copied, isEmpty);
    await bridge.dispose();
  });
}
