import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:founder_os/domain/ideas/idea_repository.dart';
import 'package:founder_os/domain/ideas/idea_status.dart';
import 'package:founder_os/l10n/app_localizations.dart';
import 'package:founder_os/presentation/common/format.dart';
import 'package:founder_os/presentation/ideas/decided_ideas_screen.dart';
import 'package:founder_os/presentation/ideas/idea_detail_screen.dart';

import '../../support/app_harness.dart';

final _now = DateTime.utc(2026, 12, 1, 12);

/// Go, No-go ve Park; her biri ayrı günde karara bağlanır.
Future<AppHarness> _decidedSample() async {
  final h = AppHarness(_now.subtract(const Duration(days: 4)));
  final go = await h.repo.capture(
    title: 'Kalem SDK',
    importance: Importance.high,
  );
  final noGo = await h.repo.capture(
    title: 'Dijital davetiye',
    importance: Importance.medium,
  );
  final park = await h.repo.capture(
    title: 'Pazaryeri asistanı',
    importance: Importance.low,
  );
  h.clock.advance(const Duration(days: 1));
  await h.repo.decide(
    park.id,
    verdict: Verdict.parked,
    rationale: 'Pazar netleşince bakılır.',
    revisitAt: DateTime.utc(2027, 1, 12),
  );
  h.clock.advance(const Duration(days: 1));
  await h.repo.decide(
    noGo.id,
    verdict: Verdict.noGo,
    rationale: 'Ücretsiz araçlar var.',
  );
  h.clock.advance(const Duration(days: 1));
  expect(await h.repo.startResearch(go.id), isA<Applied>());
  h.clock.advance(const Duration(days: 1));
  expect(
    await h.repo.decide(
      go.id,
      verdict: Verdict.go,
      rationale: 'Orta kesim boş.',
      rejectedAlternative: 'Önce web',
      overrideReason: 'Dosya M2de',
    ),
    isA<Applied>(),
  );
  return h;
}

Future<void> _openDecided(WidgetTester tester) async {
  await tester.tap(find.byKey(const ValueKey('counter-decided')));
  await tester.pumpAndSettle();
  expect(find.byType(DecidedIdeasScreen), findsOneWidget);
}

void main() {
  final l = lookupAppLocalizations(const Locale('tr'));

  testWidgets('kartlar: karar etiketi, tarih, gerekçe; Go sırada', (
    tester,
  ) async {
    final h = await _decidedSample();
    await h.pump(tester);
    await _openDecided(tester);

    expect(find.text(l.decidedTitle), findsOneWidget);
    expect(find.text(l.tagWithNote(l.statusGo, l.queued)), findsOneWidget);
    expect(find.text(l.statusNoGo), findsWidgets);
    // Park etiketi yalnız "Park"; yeniden bakma tarihi altında ayrı satır.
    expect(
      find.descendant(
        of: find
            .ancestor(
              of: find.text('Yeniden bak: 12 Ocak 2027'),
              matching: find.byType(InkWell),
            )
            .first,
        matching: find.text(l.statusParked),
      ),
      findsOneWidget,
    );
    expect(find.text('Yeniden bak: 12 Ocak 2027'), findsOneWidget);
    expect(find.textContaining('12 Ocak 2027'), findsOneWidget);
    expect(find.text(shortDate(_now)), findsOneWidget);
    expect(find.text('Orta kesim boş.'), findsOneWidget);
    expect(find.text('Ücretsiz araçlar var.'), findsOneWidget);

    // Sıra: en yeni karar üstte.
    final y = [
      'Kalem SDK',
      'Dijital davetiye',
      'Pazaryeri asistanı',
    ].map((t) => tester.getTopLeft(find.text(t)).dy).toList();
    expect(y, orderedEquals([...y]..sort()));

    await h.dispose(tester);
  });

  testWidgets('süzgeç: Park seçilince yalnız park edilenler görünür', (
    tester,
  ) async {
    final h = await _decidedSample();
    await h.pump(tester);
    await _openDecided(tester);

    expect(find.text('Kalem SDK'), findsOneWidget);
    expect(find.text('Dijital davetiye'), findsOneWidget);
    expect(find.text('Pazaryeri asistanı'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('filter-parked')));
    await tester.pumpAndSettle();
    expect(find.text('Pazaryeri asistanı'), findsOneWidget);
    expect(find.text('Kalem SDK'), findsNothing);
    expect(find.text('Dijital davetiye'), findsNothing);

    await tester.tap(find.byKey(const ValueKey('filter-go')));
    await tester.pumpAndSettle();
    expect(find.text('Kalem SDK'), findsOneWidget);
    expect(find.text('Pazaryeri asistanı'), findsNothing);

    await tester.tap(find.byKey(const ValueKey('filter-all')));
    await tester.pumpAndSettle();
    expect(find.text('Dijital davetiye'), findsOneWidget);

    await h.dispose(tester);
  });

  testWidgets('karta dokununca fikir detayı açılır', (tester) async {
    final h = await _decidedSample();
    await h.pump(tester);
    await _openDecided(tester);

    await tester.tap(find.text('Dijital davetiye'));
    await tester.pumpAndSettle();
    expect(find.byType(IdeaDetailScreen), findsOneWidget);

    await h.dispose(tester);
  });

  testWidgets('karar yoksa boş mesaj görünür', (tester) async {
    final h = AppHarness(_now);
    await h.repo.capture(title: 'Havuz fikri', importance: Importance.low);
    await h.pump(tester);
    await _openDecided(tester);

    expect(find.text(l.emptyDecided), findsOneWidget);

    await h.dispose(tester);
  });
}
