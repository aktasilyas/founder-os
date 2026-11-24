import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:founder_os/domain/brief/brief_repository.dart';
import 'package:founder_os/domain/ideas/idea_repository.dart';
import 'package:founder_os/domain/ideas/idea_status.dart';
import 'package:founder_os/l10n/app_localizations.dart';
import 'package:founder_os/presentation/common/app_buttons.dart';
import 'package:founder_os/presentation/ideas/idea_detail_screen.dart';
import 'package:founder_os/presentation/ideas/idea_providers.dart';
import 'package:founder_os/presentation/ideas/ideas_screen.dart';
import 'package:founder_os/presentation/ideas/widgets/focus_card.dart';

import '../../support/app_harness.dart';
import '../../support/brief_fixture.dart';

// Yerel öğlen: 'Salı, 1 Aralık' her saat diliminde aynı güne düşer.
final _now = DateTime(2026, 12, 1, 12).toUtc();

Finder _counter(String key, String value) => find.descendant(
  of: find.byKey(ValueKey('counter-$key')),
  matching: find.text(value),
);

void main() {
  final l = lookupAppLocalizations(const Locale('tr'));

  testWidgets(
    'ilk açılış: fikir yokken tek eylem görünür ve yakalama sayfasını '
    'açar',
    (tester) async {
      final h = AppHarness(_now);
      await h.pump(tester);

      expect(find.text(l.firstRunAction), findsOneWidget);
      expect(find.text(l.captureTitle), findsNothing);

      await tester.tap(find.text(l.firstRunAction));
      await tester.pumpAndSettle();
      expect(find.text(l.captureTitle), findsOneWidget);

      await h.dispose(tester);
    },
  );

  testWidgets('Fikirler: sayaçlar, odak kartı ve bekleme çipi', (tester) async {
    final h = AppHarness(_now.subtract(const Duration(hours: 30)));
    final r = await h.repo.capture(
      title: 'Kalem SDK',
      importance: Importance.high,
    );
    await h.repo.capture(
      title: 'Fabric bekçisi',
      pitch: 'Kapasite doluyor\nikinci satır',
      importance: Importance.medium,
    );
    final parked = await h.repo.capture(
      title: 'Park fikri',
      importance: Importance.low,
    );
    h.clock.advance(const Duration(hours: 29));
    expect(await h.repo.startResearch(r.id), isA<Applied>());
    await h.repo.capture(title: 'Uyum kiti', importance: Importance.low);
    expect(
      await h.repo.decide(
        parked.id,
        verdict: Verdict.parked,
        rationale: 'Sonra bakarım',
      ),
      isA<Applied>(),
    );
    h.clock.advance(const Duration(hours: 1));

    await h.pump(tester);

    expect(find.text('Salı, 1 Aralık'), findsOneWidget);
    expect(_counter('researching', '1/1'), findsOneWidget);
    expect(_counter('pool', '2'), findsOneWidget);
    expect(_counter('decided', '1'), findsOneWidget);

    expect(find.byType(FocusCard), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(FocusCard),
        matching: find.text('Kalem SDK'),
      ),
      findsOneWidget,
    );
    expect(find.text('Fabric bekçisi'), findsOneWidget);
    expect(find.text('Kapasite doluyor'), findsOneWidget);
    expect(find.text('Uyum kiti'), findsOneWidget);
    expect(find.text('23 sa sonra'), findsOneWidget);
    expect(find.textContaining('sa sonra'), findsOneWidget);

    // Odak kartındaki "Karar ver" Figma'daki gibi SemiBold 14 (düğme stili).
    final decide = tester.renderObject<RenderParagraph>(
      find.descendant(
        of: find.byType(FocusCard),
        matching: find.text(l.decide),
      ),
    );
    expect(decide.text.style?.fontWeight, FontWeight.w600);
    expect(decide.text.style?.fontSize, 14);

    await h.dispose(tester);
  });

  testWidgets('bekleme çipi tam 24. saatte kaybolur', (tester) async {
    final h = AppHarness(_now.subtract(const Duration(hours: 23, minutes: 59)));
    await h.repo.capture(title: 'Yeni fikir', importance: Importance.medium);
    h.clock.advance(const Duration(hours: 23, minutes: 59));

    await h.pump(tester);
    expect(find.text('1 sa sonra'), findsOneWidget);

    h.clock.advance(const Duration(minutes: 1));
    ProviderScope.containerOf(tester.element(find.byType(IdeasScreen)))
        .invalidate(nowProvider);
    await tester.pumpAndSettle();
    expect(find.textContaining('sa sonra'), findsNothing);

    await h.dispose(tester);
  });

  testWidgets('bekleme çipi dakika tikiyle kaybolur', (tester) async {
    final h = AppHarness(_now.subtract(const Duration(hours: 23, minutes: 59)));
    await h.repo.capture(title: 'Yeni fikir', importance: Importance.medium);
    h.clock.advance(const Duration(hours: 23, minutes: 59));

    await h.pump(tester);
    expect(find.text('1 sa sonra'), findsOneWidget);

    // Saat ilerler; hiçbir şey geçersiz kılınmaz, yalnızca periyodik tik.
    h.clock.advance(const Duration(minutes: 1));
    await tester.pump(const Duration(minutes: 1));
    await tester.pump();
    expect(find.textContaining('sa sonra'), findsNothing);

    await h.dispose(tester);
  });

  testWidgets('K1 aşıldıktan sonra iki odak kartı ve 2/1 sayacı', (
    tester,
  ) async {
    final h = AppHarness(_now.subtract(const Duration(hours: 25)));
    final a = await h.repo.capture(
      title: 'Birinci',
      importance: Importance.low,
    );
    final b = await h.repo.capture(title: 'İkinci', importance: Importance.low);
    h.clock.advance(const Duration(hours: 25));
    expect(await h.repo.startResearch(a.id), isA<Applied>());
    expect(
      await h.repo.startResearch(b.id, overrideReason: 'Rakip dün çıktı'),
      isA<Applied>(),
    );

    await h.pump(tester);

    expect(find.byType(FocusCard), findsNWidgets(2));
    expect(find.text('Birinci'), findsOneWidget);
    expect(find.text('İkinci'), findsOneWidget);
    expect(_counter('researching', '2/1'), findsOneWidget);

    await h.dispose(tester);
  });

  testWidgets('havuz kartına dokununca fikir detayı açılır', (tester) async {
    final h = AppHarness(_now);
    await h.repo.capture(title: 'Detay fikri', importance: Importance.medium);
    await h.pump(tester);

    await tester.tap(find.text('Detay fikri'));
    await tester.pumpAndSettle();

    expect(find.byType(IdeaDetailScreen), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(IdeaDetailScreen),
        matching: find.text('Detay fikri'),
      ),
      findsOneWidget,
    );

    await h.dispose(tester);
  });

  testWidgets(
    'odak kartı dosya durumunu ve Ajana ver / Karar ver düğmelerini gösterir',
    (tester) async {
      final h = AppHarness(_now.subtract(const Duration(hours: 30)));
      final titles = ['Dosyasız', 'Bekleyen', 'Reddedilen', 'Kabul edilen'];
      final ids = <String, String>{};
      for (final t in titles) {
        ids[t] = (await h.repo.capture(
          title: t,
          importance: Importance.medium,
        )).id;
      }
      h.clock.advance(const Duration(hours: 25));
      for (final (i, t) in titles.indexed) {
        expect(
          await h.repo.startResearch(
            ids[t]!,
            overrideReason: i == 0 ? null : 'Paralel araştırma',
          ),
          isA<Applied>(),
        );
      }
      h.clock.advance(const Duration(minutes: 1));
      Future<String> submit(String t) async => ((await h.briefs.submit(
        briefJson(ids[t]!),
        via: ImportVia.file,
      )) as Submitted).suggestionId;
      await submit('Bekleyen');
      await h.briefs.reject(await submit('Reddedilen'), reason: 'Eksik');
      await h.briefs.accept(await submit('Kabul edilen'));

      await h.pump(tester);

      Finder card(String title) =>
          find.ancestor(of: find.text(title), matching: find.byType(FocusCard));
      void expectCard(String title, String line, String left) {
        final c = card(title);
        expect(c, findsOneWidget, reason: title);
        expect(
          find.descendant(of: c, matching: find.text(line)),
          findsOneWidget,
          reason: title,
        );
        expect(
          find.descendant(
            of: c,
            matching: find.widgetWithText(PrimaryButton, left),
          ),
          findsOneWidget,
          reason: title,
        );
        expect(
          find.descendant(
            of: c,
            matching: find.widgetWithText(SecondaryButton, l.decide),
          ),
          findsOneWidget,
          reason: title,
        );
      }

      expectCard('Dosyasız', l.briefWaiting, l.handToAgent);
      expectCard('Bekleyen', l.briefArrived, l.review);
      expectCard('Reddedilen', l.briefRejectedLine, l.handToAgent);
      expectCard('Kabul edilen', l.briefAcceptedLine, l.review);

      // Ajana ver: istem kopyalanır ve paylaşılır.
      final hand = find.descendant(
        of: card('Dosyasız'),
        matching: find.text(l.handToAgent),
      );
      await tester.ensureVisible(hand);
      await tester.tap(hand);
      await tester.pumpAndSettle();
      expect(h.bridge.shared.single, contains(ids['Dosyasız']!));
      expect(h.bridge.copied.single, h.bridge.shared.single);
      expect(find.text(l.copied), findsOneWidget);

      // İncele: detayı açar.
      final review = find.descendant(
        of: card('Bekleyen'),
        matching: find.text(l.review),
      );
      await tester.ensureVisible(review);
      await tester.tap(review);
      await tester.pumpAndSettle();
      final detail = tester.widget<IdeaDetailScreen>(
        find.byType(IdeaDetailScreen),
      );
      expect(detail.ideaId, ids['Bekleyen']);

      await h.dispose(tester);
    },
  );
}
