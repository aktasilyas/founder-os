import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:founder_os/app/router.dart';
import 'package:founder_os/domain/brief/brief_repository.dart';
import 'package:founder_os/domain/ideas/idea.dart';
import 'package:founder_os/domain/ideas/idea_status.dart';
import 'package:founder_os/l10n/app_localizations.dart';
import 'package:founder_os/presentation/brief/brief_card.dart';
import 'package:founder_os/presentation/brief/brief_screen.dart';
import 'package:founder_os/presentation/brief/brief_summary_card.dart';
import 'package:founder_os/presentation/common/app_buttons.dart';
import 'package:founder_os/presentation/common/stale_notice.dart';
import 'package:founder_os/presentation/ideas/decision_screen.dart';
import 'package:founder_os/presentation/ideas/ideas_screen.dart';

import '../../support/app_harness.dart';
import '../../support/brief_fixture.dart';
import '../../support/evidence_fixture.dart';

final _now = DateTime(2026, 11, 24, 12).toUtc();

final l = lookupAppLocalizations(const Locale('tr'));

/// Araştırmadaki bir fikir ve ona gelmiş bekleyen dosya.
Future<(AppHarness, Idea, String)> _withBrief(
  Map<String, Object?> Function(String id) json,
) async {
  final h = AppHarness(_now.subtract(const Duration(hours: 26)));
  final idea = await h.repo.capture(
    title: 'Kalem SDK',
    importance: Importance.high,
  );
  h.clock.advance(const Duration(hours: 25));
  await h.repo.startResearch(idea.id);
  h.clock.advance(const Duration(hours: 1));
  final submitted = await h.briefs.submit(
    json(idea.id),
    via: ImportVia.clipboard,
  ) as Submitted;
  return (h, idea, submitted.suggestionId);
}

Future<void> _openDetail(WidgetTester tester, String ideaId) async {
  unawaited(
    ProviderScope.containerOf(tester.element(find.byType(IdeasScreen)))
        .read(routerProvider)
        .push('/fikir/$ideaId'),
  );
  await tester.pumpAndSettle();
}

Future<void> _tap(WidgetTester tester, Finder f) async {
  await tester.ensureVisible(f);
  await tester.tap(f);
  await tester.pumpAndSettle();
}

Finder _inCard(Finder f) =>
    find.descendant(of: find.byType(BriefSummaryCard), matching: f);

Finder _inSheet(Finder f) =>
    find.descendant(of: find.byType(BottomSheet), matching: f);

/// Dört rakipli dosya; dördüncünün adresi ilk rakiple aynı.
Map<String, Object?> _fourCompetitors(String id) {
  final base = richBriefJson(id);
  final competitors = [...base['competitors']! as List<Object?>];
  competitors.add({
    'sourceUrl': 'https://www.nutrient.io/sdk/flutter/',
    'accessedAt': '2026-11-24',
    'name': 'Dördüncü rakip',
    'gaps': ['yok'],
  });
  return richBriefJson(id, over: {'competitors': competitors});
}

void main() {
  testWidgets('A7: özet, ilk üç rakip, sayılar ve en sonda nötr öneri', (
    tester,
  ) async {
    final (h, idea, _) = await _withBrief(_fourCompetitors);
    await h.pump(tester);
    await _openDetail(tester, idea.id);

    expect(find.byType(BriefSummaryCard), findsOneWidget);
    expect(_inCard(find.text(l.briefCardTitle)), findsOneWidget);
    expect(_inCard(find.text(l.briefTagSuggested)), findsOneWidget);
    expect(_inCard(find.text(l.briefSummary)), findsOneWidget);
    expect(
      _inCard(find.textContaining('Orta kesimde açık fiyatlı')),
      findsOneWidget,
    );
    expect(_inCard(find.text(l.briefCompetitors)), findsOneWidget);
    expect(_inCard(find.text('4')), findsOneWidget);
    expect(_inCard(find.text('Nutrient')), findsOneWidget);
    expect(_inCard(find.text('Syncfusion')), findsOneWidget);
    expect(_inCard(find.text('ComPDF')), findsOneWidget);
    expect(_inCard(find.text('Dördüncü rakip')), findsNothing);
    expect(_inCard(find.text(l.briefPricing('yalnızca teklifle'))), findsOne);
    expect(_inCard(find.text('nutrient.io')), findsOneWidget);
    expect(_inCard(find.text(l.briefComplaintsRow(2))), findsOneWidget);
    expect(_inCard(find.text(l.briefSearchLogRow(4))), findsOneWidget);
    // Sekiz farklı adres: reddit ve nutrient ikişer kez geçiyor.
    final verdict = _inCard(find.text(l.briefAgentVerdict(l.statusGo)));
    final totals = _inCard(find.text(l.briefTotals(4, 2, 8)));
    expect(verdict, findsOneWidget);
    expect(totals, findsOneWidget);
    // Gerekçe A7'de yok; öneri kartın en sonunda.
    expect(_inCard(find.textContaining('Aradaki boşluk')), findsNothing);
    final searchRow = tester.getBottomLeft(
      _inCard(find.text(l.briefSearchLogRow(4))),
    );
    expect(tester.getTopLeft(verdict).dy, greaterThan(searchRow.dy));
    expect(
      tester.getTopLeft(verdict).dy,
      greaterThan(tester.getBottomLeft(_inCard(find.text('ComPDF'))).dy),
    );

    expect(find.widgetWithText(SecondaryButton, l.briefReject), findsOne);
    expect(find.widgetWithText(PrimaryButton, l.briefAccept), findsOne);
    expect(find.widgetWithText(SecondaryButton, l.decide), findsNothing);

    // Satır A8'i açar.
    await _tap(tester, _inCard(find.text(l.briefSearchLogRow(4))));
    expect(find.byType(BriefScreen), findsOneWidget);

    await h.dispose(tester);
  });

  testWidgets('kabul: dosya kabul edilir, alt çubuk Karar ver olur; Go kural '
      'sayfası açılmadan kaydedilir', (tester) async {
    final (h, idea, _) = await _withBrief(richBriefJson);
    // ALPHA-A4: destekleyen kanıt; Go kural sayfası açılmadan geçer.
    await addEvidence(h.db, h.clock, idea.id);
    await h.pump(tester);
    await _openDetail(tester, idea.id);

    await _tap(tester, find.widgetWithText(PrimaryButton, l.briefAccept));

    expect(find.text(l.briefAcceptedNotice), findsOneWidget);
    expect(_inCard(find.text(l.briefTagAccepted)), findsOneWidget);
    expect(find.widgetWithText(PrimaryButton, l.briefAccept), findsNothing);
    expect(find.widgetWithText(SecondaryButton, l.briefReject), findsNothing);
    final record = await tester.runAsync(() => h.briefs.current(idea.id));
    expect(record?.status, BriefStatus.accepted);

    await _tap(tester, find.widgetWithText(PrimaryButton, l.decide));
    expect(find.byType(DecisionScreen), findsOneWidget);
    expect(find.text(l.briefDecisionAccepted), findsOneWidget);
    // K7: öneri karar alanlarına taşınmaz.
    final rationale = tester.widget<TextField>(
      find.byKey(const ValueKey('decision-rationale')),
    );
    expect(rationale.controller!.text, isEmpty);

    await tester.tap(find.byKey(const ValueKey('verdict-go')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('decision-rationale')),
      'Kendi gerekçem',
    );
    await tester.enterText(
      find.byKey(const ValueKey('decision-rejected')),
      'Önce başka fikir',
    );
    await tester.pumpAndSettle();
    await _tap(tester, find.text(l.decisionSubmit));

    expect(find.text(l.ruleK3Title), findsNothing);
    expect(find.byType(DecisionScreen), findsNothing);
    final saved = await tester.runAsync(() => h.repo.lists());
    expect(saved!.researching, isEmpty);

    await h.dispose(tester);
  });

  testWidgets('ret: gerekçe boşken pasif; reddedince adımlar kartı ret '
      'gerekçesiyle döner', (tester) async {
    final (h, idea, _) = await _withBrief(richBriefJson);
    await h.pump(tester);
    await _openDetail(tester, idea.id);

    await _tap(tester, find.widgetWithText(SecondaryButton, l.briefReject));

    expect(_inSheet(find.text(l.briefRejectTitle)), findsOneWidget);
    expect(_inSheet(find.text(l.briefRejectBody)), findsOneWidget);
    expect(_inSheet(find.text(l.briefRejectReasonLabel)), findsOneWidget);
    final confirm = _inSheet(
      find.widgetWithText(SecondaryButton, l.briefReject),
    );
    expect(tester.widget<SecondaryButton>(confirm).onPressed, isNull);

    await tester.enterText(
      _inSheet(find.byType(TextField)),
      'Rakip fiyatları kaynaksız',
    );
    await tester.pumpAndSettle();
    expect(tester.widget<SecondaryButton>(confirm).onPressed, isNotNull);
    await _tap(tester, confirm);

    expect(find.byType(BottomSheet), findsNothing);
    expect(find.byType(BriefSummaryCard), findsNothing);
    expect(find.byType(BriefStepsCard), findsOneWidget);
    expect(
      find.text(l.briefRejectedWith('Rakip fiyatları kaynaksız')),
      findsOneWidget,
    );
    final record = await tester.runAsync(() => h.briefs.current(idea.id));
    expect(record?.status, BriefStatus.rejected);

    await h.dispose(tester);
  });

  testWidgets('bayat: başka yerde kabul edilmiş dosyada Kabul et bayat '
      'uyarısı verir', (tester) async {
    final (h, idea, suggestionId) = await _withBrief(richBriefJson);
    await h.pump(tester);
    await _openDetail(tester, idea.id);

    // Ekran henüz bekleyen dosyayı gösteriyor; dosya başka yerde kabul edildi.
    await tester.runAsync(() => h.briefs.accept(suggestionId));
    final accept = find.widgetWithText(PrimaryButton, l.briefAccept);
    expect(accept, findsOneWidget);
    await tester.tap(accept);
    await tester.pumpAndSettle();

    expect(find.byType(StaleNotice), findsOneWidget);
    expect(find.text(l.briefAcceptedNotice), findsNothing);

    await h.dispose(tester);
  });
}
