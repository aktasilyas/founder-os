import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:founder_os/app/router.dart';
import 'package:founder_os/domain/ideas/idea.dart';
import 'package:founder_os/domain/ideas/idea_errors.dart';
import 'package:founder_os/domain/ideas/idea_repository.dart';
import 'package:founder_os/domain/ideas/idea_status.dart';
import 'package:founder_os/l10n/app_localizations.dart';
import 'package:founder_os/presentation/common/app_buttons.dart';
import 'package:founder_os/presentation/common/clock_provider.dart';
import 'package:founder_os/presentation/common/format.dart';
import 'package:founder_os/presentation/common/load_failure.dart';
import 'package:founder_os/presentation/common/stale_notice.dart';
import 'package:founder_os/presentation/ideas/decided_ideas_screen.dart';
import 'package:founder_os/presentation/ideas/decision_screen.dart';
import 'package:founder_os/presentation/ideas/idea_detail_screen.dart';
import 'package:founder_os/presentation/ideas/idea_providers.dart';
import 'package:founder_os/presentation/ideas/ideas_screen.dart';
import 'package:founder_os/presentation/ideas/widgets/focus_card.dart';
import 'package:founder_os/presentation/ideas/widgets/verdict_selector.dart';
import 'package:founder_os/presentation/evidence/evidence_providers.dart';

import '../../support/app_harness.dart';
import '../../support/evidence_fixture.dart';
import '../../support/fake_evidence.dart';
import '../../support/fixed_clock.dart';
import '../../support/pump_app.dart';

final _now = DateTime.utc(2026, 12, 1, 12);

const _rationale = ValueKey('decision-rationale');
const _rejected = ValueKey('decision-rejected');

/// Araştırmadaki bir fikirle başlayan düzenek.
Future<(AppHarness, Idea)> _researching(String title) async {
  final h = AppHarness(_now.subtract(const Duration(hours: 25)));
  final idea = await h.repo.capture(title: title, importance: Importance.high);
  h.clock.advance(const Duration(hours: 25));
  expect(await h.repo.startResearch(idea.id), isA<Applied>());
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

VoidCallback? _submitPressed(WidgetTester tester, AppLocalizations l) => tester
    .widget<PrimaryButton>(find.widgetWithText(PrimaryButton, l.decisionSubmit))
    .onPressed;

Future<void> _tapSubmit(WidgetTester tester, AppLocalizations l) async {
  await tester.ensureVisible(find.text(l.decisionSubmit));
  await tester.tap(find.text(l.decisionSubmit));
  await tester.pumpAndSettle();
}

void main() {
  final l = lookupAppLocalizations(const Locale('tr'));

  testWidgets(
    'go: araştırmadaki fikirde K3 sayfası açılır; gerekçeyle karar kaydedilir '
    've karara bağlananlarda Go görünür',
    (tester) async {
      final (h, idea) = await _researching('Kalem SDK');
      // ALPHA-A4: destekleyen kanıt; engel yalnız K3 kalır.
      await addEvidence(h.db, h.clock, idea.id);
      await h.pump(tester);

      await tester.tap(
        find.descendant(
          of: find.byType(FocusCard),
          matching: find.text(l.decide),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(DecisionScreen), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('verdict-go')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(_rationale), 'Orta kesim boş');
      await tester.enterText(find.byKey(_rejected), 'Önce web sürümü');
      await tester.pumpAndSettle();
      await _tapSubmit(tester, l);

      expect(find.text(l.ruleK3Title), findsOneWidget);
      await tester.enterText(
        find.descendant(
          of: find.byType(BottomSheet),
          matching: find.byType(TextField),
        ),
        "Araştırma dosyası M2'de geliyor",
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text(l.ruleOverride));
      await tester.pumpAndSettle();

      expect(find.byType(DecisionScreen), findsNothing);
      expect(find.byType(IdeasScreen), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('counter-decided')));
      await tester.pumpAndSettle();
      expect(find.byType(DecidedIdeasScreen), findsOneWidget);
      expect(find.text('Kalem SDK'), findsOneWidget);
      expect(find.text(l.tagWithNote(l.statusGo, l.queued)), findsOneWidget);

      final history = (await tester.runAsync(
        () => h.repo.watchHistory(idea.id).first,
      ))!;
      final types = history.map((e) => e.type).toList();
      expect(types.sublist(types.length - 2), [
        'idea.decided',
        'limit.overridden',
      ]);
      expect(history.last.payload, {
        'rule': 'K3',
        'reason': "Araştırma dosyası M2'de geliyor",
      });

      await h.dispose(tester);
    },
  );

  testWidgets('K3 sayfası Araştırma dosyasına dön ile fikre götürür', (
    tester,
  ) async {
    final (h, idea) = await _researching('Kalem SDK');
    await h.pump(tester);
    await tester.tap(
      find.descendant(
        of: find.byType(FocusCard),
        matching: find.text(l.decide),
      ),
    );
    await tester.pumpAndSettle();
    // Kabul edilmiş dosya yok: kabul satırı görünmez.
    expect(find.text(l.briefDecisionAccepted), findsNothing);

    await tester.tap(find.byKey(const ValueKey('verdict-go')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(_rationale), 'Orta kesim boş');
    await tester.enterText(find.byKey(_rejected), 'Önce web sürümü');
    await tester.pumpAndSettle();
    await _tapSubmit(tester, l);

    expect(find.text(l.ruleK3Title), findsOneWidget);
    final back = find.widgetWithText(PrimaryButton, l.ruleBackToBrief);
    expect(back, findsOneWidget);
    // Altında Bekle / Gerekçeyle aş.
    expect(find.text(l.ruleWait), findsOneWidget);
    expect(find.text(l.ruleOverride), findsOneWidget);
    expect(
      tester.getTopLeft(back).dy,
      lessThan(tester.getTopLeft(find.text(l.ruleWait)).dy),
    );

    await tester.ensureVisible(back);
    await tester.tap(back);
    await tester.pumpAndSettle();

    expect(find.byType(BottomSheet), findsNothing);
    expect(find.byType(DecisionScreen), findsNothing);
    final detail = find.byType(IdeaDetailScreen);
    expect(detail, findsOneWidget);
    expect(tester.widget<IdeaDetailScreen>(detail).ideaId, idea.id);
    // Karar yazılmadı.
    final lists = await tester.runAsync(() => h.repo.lists());
    expect(lists!.researching.single.id, idea.id);

    // Geri, fikirler ekranına döner.
    await tester.tap(find.byTooltip(l.back));
    await tester.pumpAndSettle();
    expect(find.byType(IdeasScreen), findsOneWidget);

    await h.dispose(tester);
  });

  testWidgets('havuzdaki fikirde Go seçilemez; No-go kaydedilir', (
    tester,
  ) async {
    final h = AppHarness(_now);
    final idea = await h.repo.capture(
      title: 'Havuz fikri',
      importance: Importance.low,
    );
    await h.pump(tester);
    await _openDecision(tester, idea.id);

    expect(
      tester.widget<VerdictSelector>(find.byType(VerdictSelector)).goEnabled,
      isFalse,
    );
    expect(find.text(l.goOnlyFromResearch), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('verdict-go')));
    await tester.pumpAndSettle();
    expect(
      tester.widget<VerdictSelector>(find.byType(VerdictSelector)).value,
      isNull,
    );

    await tester.tap(find.byKey(const ValueKey('verdict-noGo')));
    await tester.enterText(find.byKey(_rationale), 'Pazar çok küçük');
    await tester.pumpAndSettle();
    await _tapSubmit(tester, l);

    expect(find.text(l.ruleK3Title), findsNothing);
    expect(find.byType(DecisionScreen), findsNothing);
    final lists = await h.repo.lists();
    expect(lists.decided.single.status, IdeaStatus.noGo);

    await h.dispose(tester);
  });

  testWidgets(
    'Kararı kaydet: gerekçe boşken pasif; Go seçilince reddedilen alternatif '
    'zorunlu',
    (tester) async {
      final (h, idea) = await _researching('Kalem SDK');
      await h.pump(tester);
      await _openDecision(tester, idea.id);

      // Başlangıçta seçim yok, gerekçe boş.
      expect(
        tester.widget<VerdictSelector>(find.byType(VerdictSelector)).value,
        isNull,
      );
      expect(
        tester.widget<TextField>(find.byKey(_rationale)).controller!.text,
        isEmpty,
      );
      expect(_submitPressed(tester, l), isNull);

      await tester.tap(find.byKey(const ValueKey('verdict-noGo')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(_rationale), '   ');
      await tester.pumpAndSettle();
      expect(_submitPressed(tester, l), isNull);

      await tester.enterText(find.byKey(_rationale), 'Pazar küçük');
      await tester.pumpAndSettle();
      expect(_submitPressed(tester, l), isNotNull);

      await tester.tap(find.byKey(const ValueKey('verdict-go')));
      await tester.pumpAndSettle();
      expect(find.byKey(_rejected), findsOneWidget);
      expect(_submitPressed(tester, l), isNull);

      await tester.enterText(find.byKey(_rejected), 'Önce web');
      await tester.pumpAndSettle();
      expect(_submitPressed(tester, l), isNotNull);

      await h.dispose(tester);
    },
  );

  testWidgets('Park: tarih seçici görünür; seçilen tarih kartta yazar', (
    tester,
  ) async {
    final (h, idea) = await _researching('Kalem SDK');
    final seeded = await h.repo.capture(
      title: 'Pazaryeri asistanı',
      importance: Importance.medium,
    );
    await h.repo.decide(
      seeded.id,
      verdict: Verdict.parked,
      rationale: 'Pazar netleşince',
      revisitAt: DateTime.utc(2027, 1, 12),
    );
    await h.pump(tester);
    await _openDecision(tester, idea.id);

    expect(find.text(l.decisionRevisitPick), findsNothing);
    await tester.tap(find.byKey(const ValueKey('verdict-parked')));
    await tester.pumpAndSettle();
    expect(find.text(l.decisionRevisitPick), findsOneWidget);

    // En erken yarın: seçici yarınla açılır, onaylanınca gün UTC saklanır.
    await tester.tap(find.text(l.decisionRevisitPick));
    await tester.pumpAndSettle();
    final dialog = find.byType(DatePickerDialog);
    expect(dialog, findsOneWidget);
    final picker = tester.widget<DatePickerDialog>(dialog);
    final today = _now.toLocal();
    final tomorrow = DateTime(today.year, today.month, today.day + 1);
    expect(picker.firstDate, tomorrow);
    expect(picker.lastDate, DateTime(today.year + 2, today.month, today.day));
    final ok = MaterialLocalizations.of(tester.element(dialog)).okButtonLabel;
    await tester.tap(find.text(ok));
    await tester.pumpAndSettle();
    final picked = DateTime.utc(tomorrow.year, tomorrow.month, tomorrow.day);
    expect(find.text(utcDate(picked)), findsOneWidget);

    await tester.enterText(find.byKey(_rationale), 'Sonra bakarım');
    await tester.pumpAndSettle();
    await _tapSubmit(tester, l);
    final parked = (await h.repo.lists()).decided.firstWhere(
      (i) => i.id == idea.id,
    );
    expect(parked.revisitAt, picked);

    await tester.tap(find.byKey(const ValueKey('counter-decided')));
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: find
            .ancestor(
              of: find.text(l.revisitLine('12 Ocak 2027')),
              matching: find.byType(InkWell),
            )
            .first,
        matching: find.text(l.statusParked),
      ),
      findsOneWidget,
    );
    expect(find.text(l.revisitLine('12 Ocak 2027')), findsOneWidget);

    await h.dispose(tester);
  });

  testWidgets(
    'bayat durum: depo StaleStateError verince tek satırlık uyarı ve Yenile '
    'görünür',
    (tester) async {
      final repo = _StaleRepository(
        Idea(
          id: 'x',
          title: 'Bayat fikir',
          pitch: '',
          importance: Importance.medium,
          status: IdeaStatus.researching,
          revisitAt: null,
          createdAt: _now,
          pooledAt: _now,
          researchStartedAt: _now,
          decidedAt: null,
        ),
      );
      await pumpApp(
        tester,
        const DecisionScreen(ideaId: 'x'),
        overrides: [
          ideaRepositoryProvider.overrideWithValue(repo),
          evidenceRepositoryProvider.overrideWithValue(
            FakeEvidenceRepository(),
          ),
          clockProvider.overrideWithValue(FixedClock(_now)),
        ],
      );

      expect(find.byType(StaleNotice), findsNothing);
      await tester.tap(find.byKey(const ValueKey('verdict-noGo')));
      await tester.enterText(find.byKey(_rationale), 'Gerekçe');
      await tester.pumpAndSettle();
      await _tapSubmit(tester, l);

      expect(repo.calls, 1);
      expect(repo.expected, IdeaStatus.researching);
      expect(find.byType(StaleNotice), findsOneWidget);
      expect(find.text(l.staleIdea), findsOneWidget);
      expect(find.text(l.refresh), findsOneWidget);

      await tester.tap(find.text(l.refresh));
      await tester.pumpAndSettle();
      expect(find.byType(StaleNotice), findsNothing);
    },
  );

  testWidgets(
    'beklenmeyen hata: Error türü de LoadFailure ve Yenile gösterir',
    (tester) async {
      final repo = _StaleRepository(
        Idea(
          id: 'x',
          title: 'Hatalı fikir',
          pitch: '',
          importance: Importance.medium,
          status: IdeaStatus.researching,
          revisitAt: null,
          createdAt: _now,
          pooledAt: _now,
          researchStartedAt: _now,
          decidedAt: null,
        ),
        error: StateError('disk'),
      );
      await pumpApp(
        tester,
        const DecisionScreen(ideaId: 'x'),
        overrides: [
          ideaRepositoryProvider.overrideWithValue(repo),
          evidenceRepositoryProvider.overrideWithValue(
            FakeEvidenceRepository(),
          ),
          clockProvider.overrideWithValue(FixedClock(_now)),
        ],
      );

      await tester.tap(find.byKey(const ValueKey('verdict-noGo')));
      await tester.enterText(find.byKey(_rationale), 'Gerekçe');
      await tester.pumpAndSettle();
      await _tapSubmit(tester, l);

      expect(find.byType(StaleNotice), findsNothing);
      expect(find.byType(LoadFailure), findsOneWidget);
      expect(find.text(l.unexpectedError('decide')), findsOneWidget);
      expect(find.text(l.refresh), findsOneWidget);

      await tester.tap(find.text(l.refresh));
      await tester.pumpAndSettle();
      expect(find.byType(LoadFailure), findsNothing);
    },
  );
}

/// `decide` her çağrıda hata atar (varsayılan `StaleStateError`).
class _StaleRepository implements IdeaRepository {
  _StaleRepository(this.idea, {this.error});

  final Idea idea;

  /// Verilmezse `StaleStateError` atılır.
  final Object? error;
  int calls = 0;
  IdeaStatus? expected;

  @override
  Stream<Idea?> watchIdea(String id) => Stream.value(idea);

  @override
  Stream<IdeaDecision?> watchDecision(String ideaId) => Stream.value(null);

  @override
  Future<GateOutcome> decide(
    String ideaId, {
    required Verdict verdict,
    required String rationale,
    String? rejectedAlternative,
    DateTime? revisitAt,
    String? overrideReason,
    IdeaStatus? expectedStatus,
  }) async {
    calls++;
    expected = expectedStatus;
    throw error ?? StaleStateError(ideaId);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError(invocation.memberName.toString());
}
