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
import 'package:founder_os/presentation/common/stale_notice.dart';
import 'package:founder_os/presentation/ideas/idea_detail_screen.dart';
import 'package:founder_os/presentation/ideas/idea_providers.dart';
import 'package:founder_os/presentation/ideas/ideas_screen.dart';
import 'package:founder_os/presentation/ideas/widgets/cooldown_box.dart';
import 'package:founder_os/presentation/ideas/widgets/decision_card.dart';
import 'package:founder_os/presentation/ideas/widgets/history_list.dart';
import 'package:founder_os/presentation/theme/app_theme.dart';
import 'package:founder_os/presentation/evidence/evidence_providers.dart';

import '../../support/app_harness.dart';
import '../../support/fake_evidence.dart';
import '../../support/fixed_clock.dart';

// Yerel öğle: 1 saat önce de aynı yerel gün (saat diliminden bağımsız).
final _now = DateTime(2026, 11, 24, 12).toUtc();

Future<void> _openDetail(WidgetTester tester, String ideaId) async {
  unawaited(
    ProviderScope.containerOf(tester.element(find.byType(IdeasScreen)))
        .read(routerProvider)
        .push('/fikir/$ideaId'),
  );
  await tester.pumpAndSettle();
}

Finder _inDetail(Finder f) =>
    find.descendant(of: find.byType(IdeaDetailScreen), matching: f);

Finder _inSheet(Finder f) =>
    find.descendant(of: find.byType(BottomSheet), matching: f);

Future<void> _tap(WidgetTester tester, Finder f) async {
  await tester.ensureVisible(f);
  await tester.tap(f);
  await tester.pumpAndSettle();
}

Future<List<IdeaEvent>> _history(
  WidgetTester tester,
  AppHarness h,
  String id,
) => tester.runAsync(() => h.repo.watchHistory(id).first).then((v) => v!);

Future<Idea> _poolIdea(AppHarness h, {String title = 'Fabric bekçisi'}) =>
    h.repo.capture(title: title, importance: Importance.medium);

void main() {
  final l = lookupAppLocalizations(const Locale('tr'));

  testWidgets(
    'havuzdaki fikir: bekleme kutusu kalan saati ve giriş zamanını gösterir',
    (tester) async {
      final h = AppHarness(_now.subtract(const Duration(hours: 1)));
      final idea = await _poolIdea(h);
      h.clock.advance(const Duration(hours: 1));
      await h.pump(tester);
      await _openDetail(tester, idea.id);

      expect(_inDetail(find.text(l.statusPool)), findsOneWidget);
      expect(_inDetail(find.text('Fabric bekçisi')), findsOneWidget);
      expect(find.byType(CooldownBox), findsOneWidget);
      expect(find.text(l.cooldownBox(23)), findsOneWidget);
      expect(
        find.text(l.pooledAtLine(l.whenToday(clockTime(idea.pooledAt)))),
        findsOneWidget,
      );
      expect(find.widgetWithText(PrimaryButton, l.startResearch), findsOne);
      expect(find.widgetWithText(SecondaryButton, l.decide), findsOne);
      expect(
        find.descendant(
          of: find.byType(HistoryList),
          matching: find.text(l.evCaptured),
        ),
        findsOneWidget,
      );
      await h.dispose(tester);
    },
  );

  testWidgets(
    'K4: Araştırmaya al kural sayfasını açar; gerekçeyle aşılınca fikir '
    'araştırmaya geçer ve geçmişte görünür',
    (tester) async {
      final h = AppHarness(_now.subtract(const Duration(hours: 1)));
      final idea = await _poolIdea(h);
      h.clock.advance(const Duration(hours: 1));
      await h.pump(tester);
      await _openDetail(tester, idea.id);

      await _tap(tester, find.text(l.startResearch));
      expect(find.text(l.ruleK4Title), findsOneWidget);
      expect(find.text(l.ruleK1Title), findsNothing);

      await tester.enterText(
        _inSheet(find.byType(TextField)),
        'Rakip dün çıktı',
      );
      await tester.pumpAndSettle();
      await _tap(tester, _inSheet(find.text(l.ruleOverride)));

      expect(find.byType(BottomSheet), findsNothing);
      expect(_inDetail(find.text(l.statusResearching)), findsOneWidget);
      expect(find.byType(CooldownBox), findsNothing);
      expect(find.widgetWithText(SecondaryButton, l.decide), findsOne);
      expect(find.text(l.startResearch), findsNothing);
      final history = find.byType(HistoryList);
      // Kanıt bölümü (ALPHA-A3) geçmişi aşağı itti: önce görünür yap.
      await tester.scrollUntilVisible(
        history,
        200,
        scrollable: _inDetail(find.byType(Scrollable)).first,
      );
      await tester.pumpAndSettle();
      expect(
        find.descendant(of: history, matching: find.text(l.evResearch)),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: history,
          matching: find.text(l.evOverride('K4', 'Rakip dün çıktı')),
        ),
        findsOneWidget,
      );
      await h.dispose(tester);
    },
  );

  testWidgets(
    'K1 ve K4 aynı sayfada sırayla; araştırmadaki fikrin adı görünür',
    (tester) async {
      final h = AppHarness(_now.subtract(const Duration(hours: 30)));
      final research = await h.repo.capture(
        title: 'Kalem SDK',
        importance: Importance.high,
      );
      h.clock.advance(const Duration(hours: 25));
      expect(await h.repo.startResearch(research.id), isA<Applied>());
      h.clock.advance(const Duration(hours: 4));
      final idea = await _poolIdea(h);
      h.clock.advance(const Duration(hours: 1));
      await h.pump(tester);
      await _openDetail(tester, idea.id);

      await _tap(tester, find.text(l.startResearch));
      final k1 = find.text(l.ruleK1Title);
      final k4 = find.text(l.ruleK4Title);
      expect(k1, findsOneWidget);
      expect(k4, findsOneWidget);
      expect(tester.getTopLeft(k1).dy, lessThan(tester.getTopLeft(k4).dy));
      expect(_inSheet(find.text('Kalem SDK')), findsOneWidget);

      // "Fikre git" araştırmadaki fikrin detayını açar.
      await _tap(tester, find.text(l.ruleGoToIdea));
      expect(find.byType(BottomSheet), findsNothing);
      final top = find.byType(IdeaDetailScreen).last;
      expect(tester.widget<IdeaDetailScreen>(top).ideaId, research.id);
      expect(
        find.descendant(of: top, matching: find.text('Kalem SDK')),
        findsOneWidget,
      );
      await h.dispose(tester);
    },
  );

  testWidgets('Bekle: sayfa kapanır, durum ve olay kaydı değişmez', (
    tester,
  ) async {
    final h = AppHarness(_now.subtract(const Duration(hours: 1)));
    final idea = await _poolIdea(h);
    h.clock.advance(const Duration(hours: 1));
    await h.pump(tester);
    await _openDetail(tester, idea.id);
    final before = (await _history(tester, h, idea.id)).length;

    await _tap(tester, find.text(l.startResearch));
    expect(find.text(l.ruleK4Title), findsOneWidget);
    await _tap(tester, _inSheet(find.text(l.ruleWait)));

    expect(find.byType(BottomSheet), findsNothing);
    expect(_inDetail(find.text(l.statusPool)), findsOneWidget);
    expect((await _history(tester, h, idea.id)).length, before);
    await h.dispose(tester);
  });

  testWidgets('önem seçimi değişince geçmişe yazılır', (tester) async {
    final h = AppHarness(_now.subtract(const Duration(hours: 1)));
    final idea = await _poolIdea(h);
    h.clock.advance(const Duration(hours: 1));
    await h.pump(tester);
    await _openDetail(tester, idea.id);

    await _tap(tester, _inDetail(find.text(l.importanceHigh)));

    expect(
      find.descendant(
        of: find.byType(HistoryList),
        matching: find.text(l.evImportance('high')),
      ),
      findsOneWidget,
    );
    final last = (await _history(tester, h, idea.id)).last;
    expect(last.type, 'idea.importance_set');
    expect(last.payload, {'importance': 3});
    await h.dispose(tester);
  });

  testWidgets(
    'karara bağlanan fikir: karar kartı görünür; Havuza geri al gerekçe ister '
    've fikri havuza döndürür',
    (tester) async {
      final h = AppHarness(_now.subtract(const Duration(days: 2)));
      final idea = await _poolIdea(h);
      h.clock.advance(const Duration(days: 1));
      await h.repo.decide(
        idea.id,
        verdict: Verdict.parked,
        rationale: 'Pazar netleşince bakılır',
        revisitAt: DateTime.utc(2027, 1, 12),
      );
      h.clock.advance(const Duration(days: 1));
      await h.pump(tester);
      await _openDetail(tester, idea.id);

      final card = find.byType(DecisionCard);
      expect(card, findsOneWidget);
      expect(
        find.descendant(of: card, matching: find.text(l.statusParked)),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: card,
          matching: find.text('Pazar netleşince bakılır'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: card,
          matching: find.text(l.revisitOn(utcDate(DateTime.utc(2027, 1, 12)))),
        ),
        findsOneWidget,
      );
      // Salt okunur: önem seçici ve araştırma/karar eylemleri yok.
      expect(_inDetail(find.text(l.importanceHigh)), findsNothing);
      expect(find.text(l.startResearch), findsNothing);

      await _tap(tester, find.text(l.reopen));
      final submit = find.widgetWithText(SecondaryButton, l.reopenSubmit);
      expect(find.text(l.reopenReasonLabel), findsOneWidget);
      expect(tester.widget<SecondaryButton>(submit).onPressed, isNull);

      await tester.enterText(_inSheet(find.byType(TextField)), 'Pazar değişti');
      await tester.pumpAndSettle();
      expect(tester.widget<SecondaryButton>(submit).onPressed, isNotNull);
      await _tap(tester, submit);

      expect(find.byType(BottomSheet), findsNothing);
      expect(_inDetail(find.text(l.statusPool)), findsOneWidget);
      expect(find.byType(DecisionCard), findsNothing);
      expect(find.text(l.cooldownBox(24)), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(HistoryList),
          matching: find.text(l.evReopened('Pazar değişti')),
        ),
        findsOneWidget,
      );
      await h.dispose(tester);
    },
  );

  testWidgets(
    'bayat durum: depo InvalidTransitionError verince tek satırlık uyarı '
    'görünür',
    (tester) async {
      final repo = _StaleRepo();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            ideaRepositoryProvider.overrideWithValue(repo),
            evidenceRepositoryProvider.overrideWithValue(
              FakeEvidenceRepository(),
            ),
            clockProvider.overrideWithValue(FixedClock(_now)),
          ],
          child: MaterialApp(
            locale: const Locale('tr'),
            supportedLocales: const [Locale('tr')],
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            theme: buildAppTheme(),
            home: const IdeaDetailScreen(ideaId: 'x'),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(StaleNotice), findsNothing);

      await _tap(tester, find.text(l.startResearch));

      expect(find.byType(StaleNotice), findsOneWidget);
      expect(find.text(l.staleIdea), findsOneWidget);
      expect(repo.startCalls, 1);
      expect(repo.expected, IdeaStatus.pool);

      await _tap(tester, find.text(l.refresh));
      expect(find.byType(StaleNotice), findsNothing);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets(
    'yükleme hatası: geçmiş okunamazsa uyarı ve Yenile; Yenile yeniden okur',
    (tester) async {
      final repo = _ErrorRepo(
        status: IdeaStatus.pool,
        historyFirst: () => Stream.error(StateError('disk')),
      );
      await _pumpScreen(tester, repo);

      expect(find.text(l.unexpectedError('idea-history')), findsOneWidget);
      expect(find.byType(HistoryList), findsNothing);

      await _tap(tester, find.text(l.refresh));
      expect(find.text(l.unexpectedError('idea-history')), findsNothing);
      expect(find.byType(HistoryList), findsOneWidget);
      expect(repo.historyCalls, 2);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets(
    'yükleme hatası: karar okunamazsa uyarı ve Yenile; Yenile yeniden okur',
    (tester) async {
      final repo = _ErrorRepo(
        status: IdeaStatus.noGo,
        decisionFirst: () => Stream.error(StateError('disk')),
      );
      await _pumpScreen(tester, repo);

      expect(find.text(l.unexpectedError('idea-decision')), findsOneWidget);
      expect(find.byType(DecisionCard), findsNothing);

      await _tap(tester, find.text(l.refresh));
      expect(find.text(l.unexpectedError('idea-decision')), findsNothing);
      expect(find.byType(DecisionCard), findsOneWidget);
      expect(repo.decisionCalls, 2);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
}

Future<void> _pumpScreen(WidgetTester tester, IdeaRepository repo) async {
  // Kanıt bölümü (ALPHA-A3) sayfayı uzattı: hata satırı eylem çubuğunun
  // altında kalmasın diye ekran uzun.
  tester.view.physicalSize = const Size(800, 1600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      // Riverpod'un kendi yeniden denemesi kapalı: Yenile'yi sınıyoruz.
      retry: (_, _) => null,
      overrides: [
        ideaRepositoryProvider.overrideWithValue(repo),
        evidenceRepositoryProvider.overrideWithValue(FakeEvidenceRepository()),
        clockProvider.overrideWithValue(FixedClock(_now)),
      ],
      child: MaterialApp(
        locale: const Locale('tr'),
        supportedLocales: const [Locale('tr')],
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        theme: buildAppTheme(),
        home: const IdeaDetailScreen(ideaId: 'x'),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

/// İlk geçmiş ya da karar aboneliği `*First` ile hata verebilir; sonrakiler
/// veri döner. Abonelikler sayılır.
class _ErrorRepo implements IdeaRepository {
  _ErrorRepo({required this.status, this.historyFirst, this.decisionFirst});

  final IdeaStatus status;
  final Stream<List<IdeaEvent>> Function()? historyFirst;
  final Stream<IdeaDecision?> Function()? decisionFirst;
  int historyCalls = 0;
  int decisionCalls = 0;

  @override
  Stream<Idea?> watchIdea(String id) => Stream.value(
    Idea(
      id: 'x',
      title: 'Hatalı fikir',
      pitch: '',
      importance: Importance.medium,
      status: status,
      revisitAt: null,
      createdAt: _now,
      pooledAt: _now,
      researchStartedAt: null,
      decidedAt: status.isDecided ? _now : null,
    ),
  );

  @override
  Stream<List<IdeaEvent>> watchHistory(String ideaId) =>
      historyCalls++ == 0 && historyFirst != null
      ? historyFirst!()
      : Stream.value([
          IdeaEvent(
            id: 1,
            type: 'idea.captured',
            actor: 'user',
            payload: const {'title': 'Hatalı fikir', 'importance': 2},
            createdAt: _now,
          ),
        ]);

  @override
  Stream<IdeaDecision?> watchDecision(String ideaId) =>
      decisionCalls++ == 0 && decisionFirst != null
      ? decisionFirst!()
      : Stream.value(
          IdeaDecision(
            verdict: Verdict.noGo,
            rationale: 'Pazar dar',
            rejectedAlternative: null,
            decidedAt: _now,
          ),
        );

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError(invocation.memberName.toString());
}

/// Havuzdaki fikri gösterir; araştırmaya alma her zaman bayat durum hatası verir.
class _StaleRepo implements IdeaRepository {
  int startCalls = 0;
  IdeaStatus? expected;

  static final _idea = Idea(
    id: 'x',
    title: 'Bayat fikir',
    pitch: '',
    importance: Importance.medium,
    status: IdeaStatus.pool,
    revisitAt: null,
    createdAt: _now.subtract(const Duration(days: 2)),
    pooledAt: _now.subtract(const Duration(days: 2)),
    researchStartedAt: null,
    decidedAt: null,
  );

  @override
  Stream<Idea?> watchIdea(String id) => Stream.value(_idea);

  @override
  Stream<List<IdeaEvent>> watchHistory(String ideaId) => Stream.value([]);

  @override
  Stream<IdeaDecision?> watchDecision(String ideaId) => Stream.value(null);

  @override
  Future<GateOutcome> startResearch(
    String ideaId, {
    String? overrideReason,
    IdeaStatus? expectedStatus,
  }) async {
    startCalls++;
    expected = expectedStatus;
    throw InvalidTransitionError(
      ideaId,
      IdeaStatus.researching,
      IdeaAction.startResearch,
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError(invocation.memberName.toString());
}
