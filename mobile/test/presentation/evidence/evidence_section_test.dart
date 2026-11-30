import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:founder_os/app/router.dart';
import 'package:founder_os/domain/brief/research_brief.dart';
import 'package:founder_os/domain/evidence/evidence.dart';
import 'package:founder_os/domain/ideas/idea_errors.dart';
import 'package:founder_os/domain/ideas/idea.dart';
import 'package:founder_os/domain/ideas/idea_status.dart';
import 'package:founder_os/l10n/app_localizations.dart';
import 'package:founder_os/presentation/common/clock_provider.dart';
import 'package:founder_os/presentation/common/format.dart';
import 'package:founder_os/presentation/common/load_failure.dart';
import 'package:founder_os/presentation/evidence/evidence_providers.dart';
import 'package:founder_os/presentation/evidence/evidence_section.dart';
import 'package:founder_os/presentation/evidence/evidence_sheet.dart';
import 'package:founder_os/presentation/ideas/idea_detail_screen.dart';
import 'package:founder_os/presentation/ideas/ideas_screen.dart';
import 'package:founder_os/presentation/theme/app_theme.dart';
import 'package:go_router/go_router.dart';

import '../../support/app_harness.dart';
import '../../support/fake_evidence.dart';
import '../../support/fixed_clock.dart';

// Yerel öğle: gün her saat diliminde aynı.
final _now = DateTime(2026, 11, 30, 12).toUtc();

Future<void> _openDetail(WidgetTester tester, String ideaId) async {
  unawaited(
    ProviderScope.containerOf(tester.element(find.byType(IdeasScreen)))
        .read(routerProvider)
        .push('/fikir/$ideaId'),
  );
  await tester.pumpAndSettle();
}

Finder _inSection(Finder f) =>
    find.descendant(of: find.byType(EvidenceSection), matching: f);

Finder _inSheet(Finder f) =>
    find.descendant(of: find.byType(BottomSheet), matching: f);

Future<void> _tap(WidgetTester tester, Finder f) async {
  await tester.ensureVisible(f);
  await tester.tap(f);
  await tester.pumpAndSettle();
}

Future<Idea> _poolIdea(AppHarness h) =>
    h.repo.capture(title: 'Kalem SDK', importance: Importance.medium);

Future<void> _fill(
  WidgetTester tester, {
  required String claim,
  required String source,
}) async {
  await tester.enterText(find.byKey(const ValueKey('evidence-claim')), claim);
  await tester.enterText(find.byKey(const ValueKey('evidence-source')), source);
  await tester.pump();
}

void main() {
  final l = lookupAppLocalizations(const Locale('tr'));

  testWidgets('boş durum: özet sıfır, tek satır metin', (tester) async {
    final h = AppHarness(_now);
    final idea = await _poolIdea(h);
    await h.pump(tester);
    await _openDetail(tester, idea.id);

    expect(find.byType(EvidenceSection), findsOneWidget);
    expect(_inSection(find.text(l.evidenceTitle)), findsOneWidget);
    expect(_inSection(find.text(l.evidenceSummary(0, 0, 0))), findsOneWidget);
    expect(_inSection(find.text(l.evidenceEmpty)), findsOneWidget);
    expect(_inSection(find.text(l.evidenceImport)), findsNothing);
    await h.dispose(tester);
  });

  testWidgets('bölüm araştırmada ve karara bağlanmış fikirde de görünür', (
    tester,
  ) async {
    final h = AppHarness(_now.subtract(const Duration(hours: 30)));
    final researching = await _poolIdea(h);
    final decided = await h.repo.capture(
      title: 'Park fikri',
      importance: Importance.low,
    );
    h.clock.advance(const Duration(hours: 30));
    await h.repo.startResearch(researching.id);
    await h.repo.decide(
      decided.id,
      verdict: Verdict.parked,
      rationale: 'Sonra bakarım',
    );
    await h.pump(tester);

    await _openDetail(tester, researching.id);
    expect(find.byType(EvidenceSection), findsOneWidget);
    expect(_inSection(find.text(l.evidenceEmpty)), findsOneWidget);
    GoRouter.of(tester.element(find.byType(IdeaDetailScreen))).pop();
    await tester.pumpAndSettle();

    await _openDetail(tester, decided.id);
    expect(find.byType(EvidenceSection), findsOneWidget);
    expect(_inSection(find.text(l.evidenceEmpty)), findsOneWidget);
    await h.dispose(tester);
  });

  testWidgets(
    'liste ve özet: en yeni üstte, yön etiketi metinli, adreste yalnız alan '
    'adı',
    (tester) async {
      final h = AppHarness(_now);
      final idea = await _poolIdea(h);
      await h.evidence.addManual(
        ideaId: idea.id,
        polarity: Polarity.supports,
        strength: Strength.strong,
        claim: 'Ekipler açık fiyat istiyor',
        sourceRef: 'https://www.forum.example.com/t/1?x=1',
        observedAt: DateTime.utc(2026, 11, 24),
      );
      h.clock.advance(const Duration(minutes: 5));
      await h.evidence.addManual(
        ideaId: idea.id,
        polarity: Polarity.contradicts,
        strength: Strength.weak,
        claim: 'Görüşmede fiyat sorulmadı',
        sourceRef: 'Görüşme 3',
        observedAt: DateTime.utc(2026, 11, 28),
      );
      await h.pump(tester);
      await _openDetail(tester, idea.id);

      expect(_inSection(find.text(l.evidenceSummary(1, 1, 2))), findsOneWidget);
      expect(_inSection(find.text(l.evidenceEmpty)), findsNothing);
      expect(_inSection(find.text(l.evidenceSupports)), findsOneWidget);
      expect(_inSection(find.text(l.evidenceContradicts)), findsOneWidget);
      expect(
        _inSection(find.textContaining(l.evidenceStrength('strong'))),
        findsOneWidget,
      );
      expect(
        _inSection(find.textContaining(l.evidenceStrength('weak'))),
        findsOneWidget,
      );
      expect(_inSection(find.textContaining('forum.example.com')), findsOne);
      expect(_inSection(find.textContaining('https://')), findsNothing);
      expect(_inSection(find.textContaining('Görüşme 3')), findsOneWidget);
      expect(
        _inSection(find.textContaining(utcDate(DateTime.utc(2026, 11, 28)))),
        findsOneWidget,
      );

      final newer = tester.getTopLeft(find.text('Görüşmede fiyat sorulmadı'));
      final older = tester.getTopLeft(find.text('Ekipler açık fiyat istiyor'));
      expect(newer.dy, lessThan(older.dy));
      await h.dispose(tester);
    },
  );

  testWidgets(
    'elle ekleme: destekleyen kanıt, tarih bugün, sayfa kapanır, özet '
    'güncellenir',
    (tester) async {
      final h = AppHarness(_now);
      final idea = await _poolIdea(h);
      await h.pump(tester);
      await _openDetail(tester, idea.id);

      await _tap(tester, _inSection(find.text(l.evidenceAdd)));
      expect(_inSheet(find.text(l.evidenceSheetTitle)), findsOneWidget);
      expect(_inSheet(find.text(shortDate(_now))), findsOneWidget);

      await _fill(tester, claim: 'Fiyat soruldu', source: 'Görüşme 1');
      await _tap(tester, _inSheet(find.text(l.evidenceSubmit)));

      expect(find.byType(BottomSheet), findsNothing);
      expect(_inSection(find.text(l.evidenceSummary(1, 0, 2))), findsOneWidget);
      expect(_inSection(find.text('Fiyat soruldu')), findsOneWidget);

      final saved = await tester.runAsync(
        () => h.evidence.watchForIdea(idea.id).first,
      );
      expect(saved, hasLength(1));
      final local = _now.toLocal();
      expect(
        saved!.single.observedAt,
        DateTime.utc(local.year, local.month, local.day),
      );
      expect(saved.single.polarity, Polarity.supports);
      expect(saved.single.strength, Strength.medium);
      await h.dispose(tester);
    },
  );

  testWidgets('elle ekleme: çelişen güçlü kanıt eksi puan verir', (
    tester,
  ) async {
    final h = AppHarness(_now);
    final idea = await _poolIdea(h);
    await h.pump(tester);
    await _openDetail(tester, idea.id);

    await _tap(tester, _inSection(find.text(l.evidenceAdd)));
    await _tap(tester, _inSheet(find.text(l.evidenceContradicts)));
    await _tap(tester, _inSheet(find.text(l.evidenceStrength('strong'))));
    await _fill(tester, claim: 'Kimse ödemez', source: 'Anket 2');
    await _tap(tester, _inSheet(find.text(l.evidenceSubmit)));

    expect(find.byType(BottomSheet), findsNothing);
    expect(_inSection(find.text(l.evidenceSummary(0, 1, -3))), findsOneWidget);
    expect(_inSection(find.text(l.evidenceContradicts)), findsOneWidget);
    await h.dispose(tester);
  });

  testWidgets(
    'tekrar hatası: sayfa açık kalır, var olan kaydın türü ve gücü yazar',
    (tester) async {
      final h = AppHarness(_now);
      final idea = await _poolIdea(h);
      await h.evidence.addManual(
        ideaId: idea.id,
        polarity: Polarity.supports,
        strength: Strength.strong,
        claim: 'Fiyat soruldu',
        sourceRef: 'Görüşme 1',
        observedAt: DateTime.utc(2026, 11, 24),
      );
      await h.pump(tester);
      await _openDetail(tester, idea.id);

      await _tap(tester, _inSection(find.text(l.evidenceAdd)));
      await _fill(tester, claim: '  fiyat   SORULDU ', source: 'Görüşme 1');
      await _tap(tester, _inSheet(find.text(l.evidenceSubmit)));

      expect(find.byType(BottomSheet), findsOneWidget);
      expect(
        _inSheet(find.text(l.evidenceDuplicate('manual', 'strong'))),
        findsOneWidget,
      );
      final saved = await tester.runAsync(
        () => h.evidence.watchForIdea(idea.id).first,
      );
      expect(saved, hasLength(1));
      await h.dispose(tester);
    },
  );

  testWidgets(
    'geçersiz alan: denetim karakteri alan hatası verir, sayfa kapanmaz',
    (tester) async {
      final h = AppHarness(_now);
      final idea = await _poolIdea(h);
      await h.pump(tester);
      await _openDetail(tester, idea.id);

      await _tap(tester, _inSection(find.text(l.evidenceAdd)));
      await _fill(tester, claim: 'Fiyat\u0001 soruldu', source: 'Görüşme 1');
      await _tap(tester, _inSheet(find.text(l.evidenceSubmit)));
      expect(find.byType(BottomSheet), findsOneWidget);
      expect(_inSheet(find.text(l.evidenceClaimInvalid)), findsOneWidget);
      expect(_inSheet(find.text(l.evidenceSourceInvalid)), findsNothing);

      await _fill(tester, claim: 'Fiyat soruldu', source: 'Not\u0000');
      await _tap(tester, _inSheet(find.text(l.evidenceSubmit)));
      expect(find.byType(BottomSheet), findsOneWidget);
      expect(_inSheet(find.text(l.evidenceClaimInvalid)), findsNothing);
      expect(_inSheet(find.text(l.evidenceSourceInvalid)), findsOneWidget);

      final saved = await tester.runAsync(
        () => h.evidence.watchForIdea(idea.id).first,
      );
      expect(saved, isEmpty);
      await h.dispose(tester);
    },
  );

  testWidgets('390 px: uzun iddia ve kaynakla taşma yok, sayfa da taşmaz', (
    tester,
  ) async {
    final h = AppHarness(_now);
    final idea = await _poolIdea(h);
    await h.evidence.addManual(
      ideaId: idea.id,
      polarity: Polarity.contradicts,
      strength: Strength.strong,
      claim: 'Uzun ' * 55,
      sourceRef: 'Kaynak${'x' * 400}',
      observedAt: DateTime.utc(2026, 11, 24),
    );
    await h.evidence.addManual(
      ideaId: idea.id,
      polarity: Polarity.supports,
      strength: Strength.medium,
      claim: 'Adres',
      sourceRef:
          'https://${'cok-uzun-bir-alt-alan-adi.' * 6}example.com/yol?a=1',
      observedAt: DateTime.utc(2026, 11, 24),
    );
    await h.pump(tester);
    await _openDetail(tester, idea.id);
    expect(tester.takeException(), isNull);

    await _tap(tester, _inSection(find.text(l.evidenceAdd)));
    expect(tester.takeException(), isNull);
    await h.dispose(tester);
  });

  group('kayıt beklerken sayfa kapanırsa', () {
    Evidence saved(String ideaId) => Evidence(
      id: 'e1',
      ideaId: ideaId,
      kind: EvidenceKind.manual,
      polarity: Polarity.supports,
      strength: Strength.medium,
      claim: 'Fiyat soruldu',
      sourceRef: 'Görüşme 1',
      observedAt: DateTime.utc(2026, 11, 30),
      briefSuggestionId: null,
      createdAt: _now,
    );

    Future<void> run(
      WidgetTester tester,
      void Function(Completer<Evidence> gate, String ideaId) finish,
    ) async {
      final h = AppHarness(_now);
      final idea = await _poolIdea(h);
      final gate = Completer<Evidence>();
      await h.pump(
        tester,
        evidenceRepo: FakeEvidenceRepository(add: () => gate.future),
      );
      await _openDetail(tester, idea.id);
      await _tap(tester, _inSection(find.text(l.evidenceAdd)));
      await _fill(tester, claim: 'Fiyat soruldu', source: 'Görüşme 1');
      await tester.ensureVisible(_inSheet(find.text(l.evidenceSubmit)));
      await tester.tap(_inSheet(find.text(l.evidenceSubmit)));
      await tester.pump();

      // Geri tuşu ya da sürükleme: sayfa kapanış animasyonuna girer.
      Navigator.of(tester.element(find.byType(EvidenceSheet))).pop();
      await tester.pump(const Duration(milliseconds: 50));
      expect(find.byType(EvidenceSheet), findsOneWidget);

      finish(gate, idea.id);
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.byType(BottomSheet), findsNothing);
      expect(find.byType(IdeaDetailScreen), findsOneWidget);
      await h.dispose(tester);
    }

    testWidgets('başarı: fikir ayrıntısı kapanmaz', (tester) async {
      await run(tester, (gate, id) => gate.complete(saved(id)));
    });

    testWidgets('bulunamadı: fikir ayrıntısı kapanmaz, yönlendirme yok', (
      tester,
    ) async {
      await run(tester, (gate, id) => gate.completeError(NotFoundError(id)));
    });

    testWidgets('İptal kayıt beklerken pasif', (tester) async {
      final h = AppHarness(_now);
      final idea = await _poolIdea(h);
      final gate = Completer<Evidence>();
      await h.pump(
        tester,
        evidenceRepo: FakeEvidenceRepository(add: () => gate.future),
      );
      await _openDetail(tester, idea.id);
      await _tap(tester, _inSection(find.text(l.evidenceAdd)));
      final cancel = find.ancestor(
        of: _inSheet(find.text(l.cancel)),
        matching: find.byType(TextButton),
      );
      expect(tester.widget<TextButton>(cancel).onPressed, isNotNull);

      await _fill(tester, claim: 'Fiyat soruldu', source: 'Görüşme 1');
      await tester.ensureVisible(_inSheet(find.text(l.evidenceSubmit)));
      await tester.tap(_inSheet(find.text(l.evidenceSubmit)));
      await tester.pump();
      expect(tester.widget<TextButton>(cancel).onPressed, isNull);

      gate.complete(saved(idea.id));
      await tester.pumpAndSettle();
      expect(find.byType(BottomSheet), findsNothing);
      expect(find.byType(IdeaDetailScreen), findsOneWidget);
      await h.dispose(tester);
    });
  });

  group('yükleniyor ve hata', () {
    Future<void> pumpSection(
      WidgetTester tester,
      FakeEvidenceRepository repo,
    ) => tester.pumpWidget(
      ProviderScope(
        retry: (_, _) => null,
        overrides: [
          evidenceRepositoryProvider.overrideWithValue(repo),
          clockProvider.overrideWithValue(FixedClock(_now)),
        ],
        child: MaterialApp(
          locale: const Locale('tr'),
          supportedLocales: const [Locale('tr')],
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          theme: buildAppTheme(),
          home: const Scaffold(body: EvidenceSection(ideaId: 'x')),
        ),
      ),
    );

    testWidgets('yüklenirken gösterge var, boş metin yok', (tester) async {
      final pending = StreamController<List<Evidence>>();
      addTearDown(pending.close);
      await pumpSection(
        tester,
        FakeEvidenceRepository(forIdea: () => pending.stream),
      );
      await tester.pump();
      expect(_inSection(find.byType(CircularProgressIndicator)), findsOne);
      expect(find.text(l.evidenceEmpty), findsNothing);
      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets('hata: LoadFailure, boş metin yok; Yenile yeniden okur', (
      tester,
    ) async {
      var calls = 0;
      await pumpSection(
        tester,
        FakeEvidenceRepository(
          forIdea: () {
            calls++;
            return calls == 1
                ? Stream.error(StateError('disk'))
                : Stream.value(const []);
          },
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(LoadFailure), findsOneWidget);
      expect(find.text(l.unexpectedError('evidence-load')), findsOneWidget);
      expect(find.text(l.evidenceEmpty), findsNothing);

      await _tap(tester, find.text(l.refresh));
      expect(find.byType(LoadFailure), findsNothing);
      expect(find.text(l.evidenceEmpty), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  });
}
