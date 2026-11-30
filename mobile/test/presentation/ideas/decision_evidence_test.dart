import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:founder_os/app/router.dart';
import 'package:founder_os/domain/brief/brief_repository.dart';
import 'package:founder_os/domain/brief/research_brief.dart';
import 'package:founder_os/domain/evidence/evidence.dart';
import 'package:founder_os/domain/ideas/idea.dart';
import 'package:founder_os/domain/ideas/idea_repository.dart';
import 'package:founder_os/domain/ideas/idea_status.dart';
import 'package:founder_os/l10n/app_localizations.dart';
import 'package:founder_os/presentation/common/app_buttons.dart';
import 'package:founder_os/presentation/ideas/decision_screen.dart';
import 'package:founder_os/presentation/ideas/ideas_screen.dart';

import '../../support/app_harness.dart';
import '../../support/brief_fixture.dart';
import '../../support/evidence_fixture.dart';

// ALPHA-A4: karar ekranında kanıt özeti, çelişen kanıt notu, Go'nun anlamı ve
// KANIT kural sayfası.

final _now = DateTime.utc(2026, 12, 1, 12);

const _rationale = ValueKey('decision-rationale');
const _rejected = ValueKey('decision-rejected');
const _card = ValueKey('decision-evidence');
const _note = ValueKey('decision-contradict-note');

Future<(AppHarness, Idea)> _researching({bool acceptedBrief = false}) async {
  final h = AppHarness(_now.subtract(const Duration(hours: 26)));
  final idea = await h.repo.capture(
    title: 'Kalem SDK',
    importance: Importance.high,
  );
  h.clock.advance(const Duration(hours: 25));
  expect(await h.repo.startResearch(idea.id), isA<Applied>());
  h.clock.advance(const Duration(hours: 1));
  if (acceptedBrief) {
    final s = await h.briefs.submit(
      briefJson(idea.id),
      via: ImportVia.clipboard,
    ) as Submitted;
    await h.briefs.accept(s.suggestionId);
  }
  return (h, idea);
}

Future<void> _openDecision(WidgetTester tester, String ideaId) async {
  unawaited(
    ProviderScope.containerOf(tester.element(find.byType(IdeasScreen)))
        .read(routerProvider)
        .push('/fikir/$ideaId/karar'),
  );
  await tester.pumpAndSettle();
}

Finder _inCard(Finder f) => find.descendant(of: find.byKey(_card), matching: f);

Future<void> _fillGo(WidgetTester tester) async {
  await tester.scrollUntilVisible(
    find.byKey(const ValueKey('verdict-go')),
    100,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.tap(find.byKey(const ValueKey('verdict-go')));
  await tester.pumpAndSettle();
  await tester.ensureVisible(find.byKey(_rationale));
  await tester.enterText(find.byKey(_rationale), 'Orta kesim boş');
  await tester.ensureVisible(find.byKey(_rejected));
  await tester.enterText(find.byKey(_rejected), 'Önce web sürümü');
  await tester.pumpAndSettle();
}

Future<void> _tapSubmit(WidgetTester tester, AppLocalizations l) async {
  await tester.ensureVisible(find.text(l.decisionSubmit));
  await tester.tap(find.text(l.decisionSubmit));
  await tester.pumpAndSettle();
}

void main() {
  final l = lookupAppLocalizations(const Locale('tr'));

  testWidgets('özet kartı: sayılar ve en çok üç çelişen iddia', (tester) async {
    final (h, idea) = await _researching();
    await addEvidence(h.db, h.clock, idea.id, strength: Strength.strong);
    for (var i = 1; i <= 4; i++) {
      await addEvidence(
        h.db,
        h.clock,
        idea.id,
        polarity: Polarity.contradicts,
        strength: Strength.weak,
        claim: 'Çelişen iddia $i',
      );
    }
    await h.pump(tester);
    await _openDecision(tester, idea.id);

    expect(find.byKey(_card), findsOneWidget);
    expect(_inCard(find.text(l.decisionEvidenceTitle)), findsOneWidget);
    expect(_inCard(find.text(l.decisionEvidenceCounts(1, 4, -1))), findsOne);
    expect(
      _inCard(find.text(l.decisionEvidenceContradictsHeading)),
      findsOneWidget,
    );
    for (var i = 1; i <= 3; i++) {
      expect(_inCard(find.text('Çelişen iddia $i')), findsOneWidget);
    }
    expect(find.text('Çelişen iddia 4'), findsNothing);
    // Kart seçicinin üstünde durur.
    expect(
      tester.getTopLeft(find.byKey(_card)).dy,
      lessThan(tester.getTopLeft(find.byKey(const ValueKey('verdict-go'))).dy),
    );
    await h.dispose(tester);
  });

  testWidgets('özet kartı: kanıtsız fikirde "Henüz kanıt yok"', (tester) async {
    final (h, idea) = await _researching();
    await h.pump(tester);
    await _openDecision(tester, idea.id);

    expect(_inCard(find.text(l.decisionEvidenceNone)), findsOneWidget);
    expect(
      _inCard(find.text(l.decisionEvidenceContradictsHeading)),
      findsNothing,
    );
    await h.dispose(tester);
  });

  testWidgets(
    'çelişen kanıt notu: yalnız Go seçilince çıkar ve kaydı engellemez',
    (tester) async {
      final (h, idea) = await _researching(acceptedBrief: true);
      await addEvidence(h.db, h.clock, idea.id);
      await addEvidence(
        h.db,
        h.clock,
        idea.id,
        polarity: Polarity.contradicts,
        claim: 'Bir ekip ödemem dedi',
      );
      await addEvidence(
        h.db,
        h.clock,
        idea.id,
        polarity: Polarity.contradicts,
        claim: 'Ücretsiz paket yetiyor',
      );
      await h.pump(tester);
      await _openDecision(tester, idea.id);

      expect(find.byKey(_note), findsNothing);
      await tester.tap(find.byKey(const ValueKey('verdict-noGo')));
      await tester.pumpAndSettle();
      expect(find.byKey(_note), findsNothing);

      await _fillGo(tester);
      expect(find.text(l.decisionEvidenceContradictNote(2)), findsOneWidget);
      final submit = tester.widget<PrimaryButton>(
        find.widgetWithText(PrimaryButton, l.decisionSubmit),
      );
      expect(submit.onPressed, isNotNull);

      // Not denetim yapmaz: kanıt ve dosya varken kural sayfası açılmaz.
      await _tapSubmit(tester, l);
      expect(find.byType(BottomSheet), findsNothing);
      expect(find.byType(DecisionScreen), findsNothing);
      final shown = await tester.runAsync(
        () => h.repo.watchIdea(idea.id).first,
      );
      expect(shown!.status, IdeaStatus.go);
      await h.dispose(tester);
    },
  );

  testWidgets('çelişen kanıt yoksa Go seçilince not çıkmaz', (tester) async {
    final (h, idea) = await _researching();
    await addEvidence(h.db, h.clock, idea.id);
    await h.pump(tester);
    await _openDecision(tester, idea.id);
    await _fillGo(tester);
    expect(find.byKey(_note), findsNothing);
    await h.dispose(tester);
  });

  testWidgets("Go'nun anlamı araştırmadaki fikirde yazar", (tester) async {
    final (h, idea) = await _researching();
    await h.pump(tester);
    await _openDecision(tester, idea.id);
    expect(find.text(l.decisionEvidenceGoMeaning), findsOneWidget);
    expect(find.text(l.goOnlyFromResearch), findsNothing);
    await h.dispose(tester);
  });

  testWidgets(
    'KANIT kural sayfası: gerekçe boşken aşılamaz, gerekçeyle geçer',
    (tester) async {
      final (h, idea) = await _researching(acceptedBrief: true);
      await h.pump(tester);
      await _openDecision(tester, idea.id);
      await _fillGo(tester);
      await _tapSubmit(tester, l);

      final sheet = find.byType(BottomSheet);
      expect(
        find.descendant(of: sheet, matching: find.text(l.ruleKanitTitle)),
        findsOneWidget,
      );
      expect(
        find.descendant(of: sheet, matching: find.text(l.ruleKanitBody)),
        findsOneWidget,
      );
      expect(find.text(l.ruleK3Title), findsNothing);
      expect(find.text(l.ruleOverrideNote), findsOneWidget);
      final override = tester.widget<SecondaryButton>(
        find.widgetWithText(SecondaryButton, l.ruleOverride),
      );
      expect(override.onPressed, isNull);

      await tester.enterText(
        find.descendant(of: sheet, matching: find.byType(TextField)),
        'Görüşmeler yarın',
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text(l.ruleOverride));
      await tester.pumpAndSettle();

      expect(find.byType(DecisionScreen), findsNothing);
      final history = (await tester.runAsync(
        () => h.repo.watchHistory(idea.id).first,
      ))!;
      expect(history.last.type, 'limit.overridden');
      expect(history.last.payload, {
        'rule': 'KANIT',
        'reason': 'Görüşmeler yarın',
      });
      await h.dispose(tester);
    },
  );

  testWidgets('K3 ve KANIT birlikte: iki kart, tek gerekçe, iki olay', (
    tester,
  ) async {
    final (h, idea) = await _researching();
    await h.pump(tester);
    await _openDecision(tester, idea.id);
    await _fillGo(tester);
    await _tapSubmit(tester, l);

    expect(find.text(l.ruleK3Title), findsOneWidget);
    expect(find.text(l.ruleKanitTitle), findsOneWidget);
    await tester.enterText(
      find.descendant(
        of: find.byType(BottomSheet),
        matching: find.byType(TextField),
      ),
      'İkisini de biliyorum',
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text(l.ruleOverride));
    await tester.pumpAndSettle();

    final history = (await tester.runAsync(
      () => h.repo.watchHistory(idea.id).first,
    ))!;
    final overrides = history
        .where((e) => e.type == 'limit.overridden')
        .map((e) => e.payload['rule'])
        .toList();
    expect(overrides, ['K3', 'KANIT']);
    await h.dispose(tester);
  });

  testWidgets('390 px ve metin ölçeği 2.0: kart ve not taşmaz', (tester) async {
    final (h, idea) = await _researching();
    await addEvidence(
      h.db,
      h.clock,
      idea.id,
      claim: 'Uzun ${'destek ' * 39}'.trim(),
    );
    for (var i = 0; i < 3; i++) {
      await addEvidence(
        h.db,
        h.clock,
        idea.id,
        polarity: Polarity.contradicts,
        strength: Strength.strong,
        claim: '$i ${'çelişen ' * 30}'.trim(),
      );
    }
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await h.pump(tester);
    await _openDecision(tester, idea.id);
    expect(tester.takeException(), isNull);
    await _fillGo(tester);
    expect(tester.takeException(), isNull);
    expect(find.byKey(_note), findsOneWidget);
    await h.dispose(tester);
  });
}
