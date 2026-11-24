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
import 'package:founder_os/presentation/brief/brief_summary_card.dart';
import 'package:founder_os/presentation/common/app_buttons.dart';
import 'package:founder_os/presentation/ideas/idea_detail_screen.dart';
import 'package:founder_os/presentation/ideas/ideas_screen.dart';

import '../../support/app_harness.dart';
import '../../support/brief_fixture.dart';

final _now = DateTime(2026, 11, 24, 12).toUtc();

/// Araştırmadaki bir fikir (bekleme süresi dolmuş).
Future<(AppHarness, Idea)> _researching() async {
  final h = AppHarness(_now.subtract(const Duration(hours: 26)));
  final idea = await h.repo.capture(
    title: 'Kalem SDK',
    pitch: 'PDF işaretleme paketi',
    importance: Importance.high,
  );
  h.clock.advance(const Duration(hours: 25));
  await h.repo.startResearch(idea.id);
  h.clock.advance(const Duration(hours: 1));
  return (h, idea);
}

Future<void> _openDetail(WidgetTester tester, String ideaId) async {
  unawaited(
    ProviderScope.containerOf(tester.element(find.byType(IdeasScreen)))
        .read(routerProvider)
        .push('/fikir/$ideaId'),
  );
  await tester.pumpAndSettle();
}

Finder _inCard(Finder f) =>
    find.descendant(of: find.byType(BriefStepsCard), matching: f);

Future<void> _tap(WidgetTester tester, Finder f) async {
  await tester.ensureVisible(f);
  await tester.tap(f);
  await tester.pumpAndSettle();
}

void main() {
  final l = lookupAppLocalizations(const Locale('tr'));

  testWidgets('A5: dosya yokken üç adım, Bekleniyor etiketi, not ve ikincil '
      'Karar ver', (tester) async {
    final (h, idea) = await _researching();
    await h.pump(tester);
    await _openDetail(tester, idea.id);

    expect(find.byType(BriefStepsCard), findsOneWidget);
    expect(_inCard(find.text(l.briefCardTitle)), findsOneWidget);
    expect(_inCard(find.text(l.briefTagWaiting)), findsOneWidget);
    expect(_inCard(find.text(l.briefStep1Title)), findsOneWidget);
    expect(_inCard(find.text(l.briefStep1Body)), findsOneWidget);
    expect(_inCard(find.text(l.briefStep2Title)), findsOneWidget);
    expect(_inCard(find.text(l.briefStep2Body)), findsOneWidget);
    expect(_inCard(find.text(l.briefStep3Title)), findsOneWidget);
    expect(_inCard(find.text(l.briefStep3Body)), findsOneWidget);
    expect(
      _inCard(find.widgetWithText(PrimaryButton, l.handToAgent)),
      findsOneWidget,
    );
    expect(
      _inCard(find.widgetWithText(SecondaryButton, l.importAction)),
      findsOneWidget,
    );
    expect(find.text(l.briefAgentNote), findsOneWidget);
    expect(find.widgetWithText(SecondaryButton, l.decide), findsOneWidget);
    expect(find.widgetWithText(PrimaryButton, l.decide), findsNothing);

    await h.dispose(tester);
  });

  testWidgets('Ajana ver: istem panoya kopyalanır ve paylaşılır', (
    tester,
  ) async {
    final (h, idea) = await _researching();
    await h.pump(tester);
    await _openDetail(tester, idea.id);

    await _tap(tester, _inCard(find.text(l.handToAgent)));

    expect(h.bridge.copied, hasLength(1));
    expect(h.bridge.shared, hasLength(1));
    final prompt = h.bridge.shared.single;
    expect(h.bridge.copied.single, prompt);
    expect(prompt, startsWith('Founder OS araştırma istemi'));
    expect(prompt, contains('Fikir kimliği: ${idea.id}'));
    expect(prompt, contains('Başlık: Kalem SDK'));
    expect(prompt, contains('Önem: 3'));
    expect(prompt, contains('"ideaId": "${idea.id}"'));
    expect(prompt, isNot(contains('Önceki dosya')));
    expect(find.text(l.copied), findsOneWidget);

    await h.dispose(tester);
  });

  testWidgets('reddedilen dosyadan sonra istem ret gerekçesini taşır', (
    tester,
  ) async {
    final (h, idea) = await _researching();
    final submitted = await h.briefs.submit(
      briefJson(idea.id),
      via: ImportVia.clipboard,
    ) as Submitted;
    await h.briefs.reject(submitted.suggestionId, reason: 'Rakipler eksik');
    await h.pump(tester);
    await _openDetail(tester, idea.id);

    expect(_inCard(find.text(l.briefTagRejected)), findsOneWidget);
    expect(_inCard(find.text(l.briefTagWaiting)), findsNothing);
    expect(find.text(l.briefRejectedWith('Rakipler eksik')), findsOneWidget);
    expect(_inCard(find.text(l.briefStep1Rejected)), findsOneWidget);
    expect(_inCard(find.text(l.briefStep1Body)), findsNothing);

    await _tap(tester, _inCard(find.text(l.handToAgent)));

    final prompt = h.bridge.shared.single;
    expect(h.bridge.copied.single, prompt);
    expect(
      prompt,
      contains('Önceki dosya: reddedildi, gerekçe: "Rakipler eksik"'),
    );

    await h.dispose(tester);
  });

  testWidgets('bekleyen ve kabul edilmiş dosyada adımlar kartı yerine '
      'A7 dosya kartı ve durum etiketi', (tester) async {
    final (h, idea) = await _researching();
    final submitted = await h.briefs.submit(
      briefJson(idea.id),
      via: ImportVia.clipboard,
    ) as Submitted;
    await h.pump(tester);
    await _openDetail(tester, idea.id);

    expect(find.byType(BriefStepsCard), findsNothing);
    expect(find.byType(BriefSummaryCard), findsOneWidget);
    expect(find.text(l.briefTagSuggested), findsOneWidget);

    await tester.runAsync(() => h.briefs.accept(submitted.suggestionId));
    await tester.pumpAndSettle();
    expect(find.text(l.briefTagAccepted), findsOneWidget);
    expect(find.text(l.briefTagSuggested), findsNothing);
    expect(
      find.descendant(
        of: find.byType(IdeaDetailScreen),
        matching: find.text(l.briefCardTitle),
      ),
      findsOneWidget,
    );

    await h.dispose(tester);
  });
}
