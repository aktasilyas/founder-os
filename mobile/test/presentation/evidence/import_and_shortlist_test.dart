import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:founder_os/app/router.dart';
import 'package:founder_os/domain/brief/brief_repository.dart';
import 'package:founder_os/domain/brief/research_brief.dart';
import 'package:founder_os/domain/evidence/evidence.dart';
import 'package:founder_os/domain/ideas/idea_status.dart';
import 'package:founder_os/l10n/app_localizations.dart';
import 'package:founder_os/presentation/common/load_failure.dart';
import 'package:founder_os/presentation/evidence/evidence_section.dart';
import 'package:founder_os/presentation/ideas/idea_detail_screen.dart';
import 'package:founder_os/presentation/ideas/ideas_screen.dart';
import 'package:founder_os/presentation/ideas/widgets/idea_card.dart';
import 'package:go_router/go_router.dart';

import '../../support/app_harness.dart';
import '../../support/brief_fixture.dart';
import '../../support/fake_evidence.dart';

final _now = DateTime(2026, 11, 30, 12).toUtc();
const _day = Duration(hours: 24);

Map<String, Object?> _signal(String claim, {String n = '1'}) => {
  'sourceUrl': 'https://forum.example.com/t/$n',
  'accessedAt': '2026-11-24',
  'claim': claim,
  'strength': 'strong',
};

/// İki talep sinyali ve bir şikâyet: aktarımda üç kanıt.
Map<String, Object?> _briefWithEvidence(
  String ideaId, {
  List<Map<String, Object?>>? signals,
}) => briefJson(
  ideaId,
  over: {
    'demandSignals':
        signals ??
        [
          _signal('Ekipler açık fiyat istiyor'),
          _signal('Forumda haftada on soru', n: '2'),
        ],
    'complaints': [
      {
        'sourceUrl': 'https://reviews.example.com/r',
        'accessedAt': '2026-11-25',
        'theme': 'Fiyat',
        'paraphrase': 'Teklif almak zor',
      },
    ],
  },
);

Future<String> _researching(AppHarness h) async {
  final id = (await h.repo.capture(
    title: 'Kalem SDK',
    importance: Importance.high,
  )).id;
  h.clock.advance(_day);
  await h.repo.startResearch(id);
  return id;
}

Future<String> _submit(AppHarness h, Map<String, Object?> json) async {
  final r = await h.briefs.submit(json, via: ImportVia.clipboard);
  return (r as Submitted).suggestionId;
}

Future<void> _openDetail(WidgetTester tester, String ideaId) async {
  unawaited(
    ProviderScope.containerOf(tester.element(find.byType(IdeasScreen)))
        .read(routerProvider)
        .push('/fikir/$ideaId'),
  );
  await tester.pumpAndSettle();
}

Future<void> _back(WidgetTester tester) async {
  GoRouter.of(tester.element(find.byType(IdeaDetailScreen))).pop();
  await tester.pumpAndSettle();
}

Finder _inSection(Finder f) =>
    find.descendant(of: find.byType(EvidenceSection), matching: f);

Future<void> _tap(WidgetTester tester, Finder f) async {
  await tester.ensureVisible(f);
  await tester.tap(f);
  await tester.pumpAndSettle();
}

Future<void> _evidence(
  AppHarness h,
  String ideaId,
  Polarity polarity,
  Strength strength, {
  String claim = 'Gözlem',
}) => h.evidence.addManual(
  ideaId: ideaId,
  polarity: polarity,
  strength: strength,
  claim: claim,
  sourceRef: 'Not $claim',
  observedAt: DateTime.utc(2026, 11, 24),
);

/// Havuz kartlarının ekrandaki sırası (yukarıdan aşağı).
List<String> _poolOrder(WidgetTester tester) {
  final cards = tester.widgetList<IdeaCard>(find.byType(IdeaCard)).toList()
    ..sort(
      (a, b) => tester
          .getTopLeft(find.byWidget(a))
          .dy
          .compareTo(tester.getTopLeft(find.byWidget(b)).dy),
    );
  return [for (final c in cards) c.idea.title];
}

Finder _tagOn(String title, String tag) => find.descendant(
  of: find.ancestor(of: find.text(title), matching: find.byType(IdeaCard)),
  matching: find.text(tag),
);

void main() {
  final l = lookupAppLocalizations(const Locale('tr'));

  group('aktarım düğmesi', () {
    testWidgets('kabul edilmiş dosya: düğme görünür; aktarım bildirimi, ikinci '
        'aktarımda 0 eklendi', (tester) async {
      final h = AppHarness(_now.subtract(_day));
      final id = await _researching(h);
      await h.briefs.accept(await _submit(h, _briefWithEvidence(id)));
      await h.pump(tester);
      await _openDetail(tester, id);

      final button = _inSection(find.text(l.evidenceImport));
      expect(button, findsOneWidget);
      await _tap(tester, button);
      expect(find.text(l.evidenceImported(3, 0)), findsOneWidget);
      expect(_inSection(find.text(l.evidenceSummary(3, 0, 7))), findsOneWidget);

      ScaffoldMessenger.of(tester.element(find.byType(EvidenceSection)))
          .removeCurrentSnackBar();
      await tester.pumpAndSettle();
      await _tap(tester, button);
      expect(find.text(l.evidenceImported(0, 3)), findsOneWidget);
      expect(_inSection(find.text(l.evidenceSummary(3, 0, 7))), findsOneWidget);
      await h.dispose(tester);
    });

    testWidgets('bekleyen dosyada ve dosya yokken düğme görünmez', (
      tester,
    ) async {
      final h = AppHarness(_now.subtract(_day));
      final withPending = await _researching(h);
      await _submit(h, _briefWithEvidence(withPending));
      final pool = await h.repo.capture(
        title: 'Dosyasız',
        importance: Importance.low,
      );
      h.clock.advance(const Duration(hours: 1));
      await h.pump(tester);

      await _openDetail(tester, withPending);
      expect(find.byType(EvidenceSection), findsOneWidget);
      expect(_inSection(find.text(l.evidenceImport)), findsNothing);
      await _back(tester);

      await _openDetail(tester, pool.id);
      expect(find.byType(EvidenceSection), findsOneWidget);
      expect(_inSection(find.text(l.evidenceImport)), findsNothing);
      await h.dispose(tester);
    });

    testWidgets(
      'eski kabul edilmiş ve yeni bekleyen dosya: düğme ve aktarım A2 '
      'seçimiyle aynı',
      (tester) async {
        final h = AppHarness(_now.subtract(_day));
        final id = await _researching(h);
        final accepted = await _submit(h, _briefWithEvidence(id));
        await h.briefs.accept(accepted);
        h.clock.advance(const Duration(hours: 1));
        final pending = await _submit(
          h,
          _briefWithEvidence(id, signals: [_signal('Yeni turdan iddia')]),
        );
        expect((await h.briefs.current(id))!.id, pending);
        expect(
          await tester.runAsync(() => h.evidence.watchImportable(id).first),
          isTrue,
        );
        await h.pump(tester);
        await _openDetail(tester, id);

        await _tap(tester, _inSection(find.text(l.evidenceImport)));
        expect(find.text(l.evidenceImported(3, 0)), findsOneWidget);
        final saved = await tester.runAsync(
          () => h.evidence.watchForIdea(id).first,
        );
        expect(saved!.map((e) => e.briefSuggestionId).toSet(), {accepted});
        expect(_inSection(find.text('Yeni turdan iddia')), findsNothing);
        await h.dispose(tester);
      },
    );
  });

  group('havuz sırası ve kısa liste', () {
    testWidgets('puana göre sıralanır; kartta etiket ve puan', (tester) async {
      final h = AppHarness(_now.subtract(const Duration(hours: 3)));
      final a = await h.repo.capture(title: 'A', importance: Importance.high);
      h.clock.advance(const Duration(hours: 1));
      final b = await h.repo.capture(title: 'B', importance: Importance.low);
      h.clock.advance(const Duration(hours: 1));
      final c = await h.repo.capture(title: 'C', importance: Importance.low);
      h.clock.advance(const Duration(hours: 1));
      await _evidence(h, b.id, Polarity.supports, Strength.medium);
      await _evidence(h, c.id, Polarity.supports, Strength.strong);
      expect(a.id, isNotEmpty);
      await h.pump(tester);

      expect(_poolOrder(tester), ['C', 'B', 'A']);
      expect(_tagOn('C', l.evidenceShortlist), findsOneWidget);
      expect(_tagOn('C', l.evidenceScore(3)), findsOneWidget);
      expect(_tagOn('B', l.evidenceScore(2)), findsOneWidget);
      expect(_tagOn('A', l.evidenceShortlist), findsNothing);
      await h.dispose(tester);
    });

    testWidgets(
      'puanlar eşit: önem ve pooledAt; tam eşitlikte depodaki z, a ekranda '
      'a, z',
      (tester) async {
        final ids = ['z', 'a', 'm'].iterator;
        final h = AppHarness(
          _now,
          newId: () => ids.moveNext() ? ids.current : 'x${ids.hashCode}',
        );
        await h.repo.capture(title: 'Zeta', importance: Importance.medium);
        await h.repo.capture(title: 'Alfa', importance: Importance.medium);
        await h.repo.capture(title: 'Yüksek', importance: Importance.high);
        final lists = await tester.runAsync(() => h.repo.watchLists().first);
        final repoOrder = lists!.pool.map((i) => i.id).toList();
        expect(repoOrder, ['m', 'z', 'a'], reason: 'fikstür: depo sırası');
        await h.pump(tester);

        expect(_poolOrder(tester), ['Yüksek', 'Alfa', 'Zeta']);
        expect(find.text(l.evidenceShortlist), findsNothing);
        await h.dispose(tester);
      },
    );

    testWidgets('negatif puanlı fikir kanıtsız fikrin altında kalır', (
      tester,
    ) async {
      final h = AppHarness(_now.subtract(const Duration(hours: 1)));
      final neg = await h.repo.capture(
        title: 'Eksi',
        importance: Importance.high,
      );
      h.clock.advance(const Duration(hours: 1));
      await h.repo.capture(title: 'Kanıtsız', importance: Importance.low);
      await _evidence(h, neg.id, Polarity.contradicts, Strength.weak);
      await h.pump(tester);

      expect(_poolOrder(tester), ['Kanıtsız', 'Eksi']);
      expect(find.text(l.evidenceShortlist), findsNothing);
      await h.dispose(tester);
    });

    testWidgets('puanı pozitif dört fikirden üçü etiket alır', (tester) async {
      final h = AppHarness(_now);
      for (final (i, title) in ['P1', 'P2', 'P3', 'P4'].indexed) {
        final idea = await h.repo.capture(
          title: title,
          importance: Importance.medium,
        );
        await _evidence(
          h,
          idea.id,
          Polarity.supports,
          Strength.values[i % 3],
          claim: title,
        );
      }
      await h.pump(tester);

      final order = _poolOrder(tester);
      expect(order.first, 'P3', reason: 'güçlü: puan 3');
      expect(find.text(l.evidenceShortlist), findsNWidgets(3));
      expect(_tagOn(order.last, l.evidenceShortlist), findsNothing);
      for (final t in order.take(3)) {
        expect(_tagOn(t, l.evidenceShortlist), findsOneWidget);
      }
      await h.dispose(tester);
    });

    testWidgets('pozitif puanlı fikir yoksa hiçbiri etiket almaz', (
      tester,
    ) async {
      final h = AppHarness(_now);
      final zero = await h.repo.capture(
        title: 'Sıfır',
        importance: Importance.medium,
      );
      final neg = await h.repo.capture(
        title: 'Eksi',
        importance: Importance.medium,
      );
      await h.repo.capture(title: 'Boş', importance: Importance.medium);
      await _evidence(h, zero.id, Polarity.supports, Strength.medium);
      await _evidence(
        h,
        zero.id,
        Polarity.contradicts,
        Strength.medium,
        claim: 'Karşı',
      );
      await _evidence(h, neg.id, Polarity.contradicts, Strength.strong);
      await h.pump(tester);

      expect(find.byType(IdeaCard), findsNWidgets(3));
      expect(find.text(l.evidenceShortlist), findsNothing);
      await h.dispose(tester);
    });

    testWidgets(
      'kendiliğinden güncelleme: ayrıntıda kanıt eklenip dönülünce sıra ve '
      'etiket değişir',
      (tester) async {
        final h = AppHarness(_now.subtract(const Duration(hours: 1)));
        await h.repo.capture(title: 'Önce', importance: Importance.medium);
        h.clock.advance(const Duration(hours: 1));
        final later = await h.repo.capture(
          title: 'Sonra',
          importance: Importance.medium,
        );
        await h.pump(tester);
        expect(_poolOrder(tester), ['Önce', 'Sonra']);
        expect(find.text(l.evidenceShortlist), findsNothing);

        await _openDetail(tester, later.id);
        await _tap(tester, _inSection(find.text(l.evidenceAdd)));
        await tester.enterText(
          find.byKey(const ValueKey('evidence-claim')),
          'Fiyat soruldu',
        );
        await tester.enterText(
          find.byKey(const ValueKey('evidence-source')),
          'Görüşme 1',
        );
        await tester.pump();
        await _tap(tester, find.text(l.evidenceSubmit));
        await _back(tester);

        expect(_poolOrder(tester), ['Sonra', 'Önce']);
        expect(_tagOn('Sonra', l.evidenceShortlist), findsOneWidget);
        expect(_tagOn('Sonra', l.evidenceScore(2)), findsOneWidget);
        await h.dispose(tester);
      },
    );

    testWidgets('özetler yüklenirken etiket yok, bugünkü sıra', (tester) async {
      // Değer vermeden biten akış: sağlayıcı yükleniyor hâlinde kalır.
      const pending = Stream<Map<String, EvidenceSummary>>.empty();
      final h = AppHarness(_now.subtract(const Duration(hours: 1)));
      await h.repo.capture(title: 'Önce', importance: Importance.medium);
      h.clock.advance(const Duration(hours: 1));
      await h.repo.capture(title: 'Sonra', importance: Importance.high);
      await h.pump(
        tester,
        evidenceRepo: FakeEvidenceRepository(summaries: () => pending),
      );

      expect(_poolOrder(tester), ['Sonra', 'Önce']);
      expect(find.text(l.evidenceShortlist), findsNothing);
      expect(find.byType(LoadFailure), findsNothing);
      await h.dispose(tester);
    });

    testWidgets('özetler hata verince etiket yok, hata satırı görünür', (
      tester,
    ) async {
      final h = AppHarness(_now);
      await h.repo.capture(title: 'Tek', importance: Importance.medium);
      final repo = FakeEvidenceRepository(
        summaries: () => Stream.error(StateError('disk')),
      );
      await h.pump(tester, evidenceRepo: repo);

      expect(find.text('Tek'), findsOneWidget);
      expect(find.text(l.evidenceShortlist), findsNothing);
      expect(
        find.text(l.unexpectedError('evidence-summaries')),
        findsOneWidget,
      );
      expect(find.text(l.emptyPool), findsNothing);
      await h.dispose(tester);
    });

    testWidgets('boş havuzda da özet hatası görünür; Yenile yeniden okur', (
      tester,
    ) async {
      final h = AppHarness(_now.subtract(_day));
      await _researching(h);
      var calls = 0;
      final repo = FakeEvidenceRepository(
        summaries: () {
          calls++;
          return calls == 1
              ? Stream.error(StateError('disk'))
              : Stream.value(const {});
        },
      );
      await h.pump(tester, evidenceRepo: repo);

      expect(
        find.text(l.unexpectedError('evidence-summaries')),
        findsOneWidget,
      );
      expect(find.text(l.emptyPool), findsOneWidget);
      final error = tester.getTopLeft(find.byType(LoadFailure));
      final empty = tester.getTopLeft(find.text(l.emptyPool));
      expect(error.dy, lessThan(empty.dy));

      await tester.ensureVisible(find.text(l.refresh));
      await tester.tap(find.text(l.refresh));
      await tester.pumpAndSettle();
      expect(repo.summaryCalls, 2);
      expect(find.byType(LoadFailure), findsNothing);
      expect(find.text(l.emptyPool), findsOneWidget);
      await h.dispose(tester);
    });
  });
}
