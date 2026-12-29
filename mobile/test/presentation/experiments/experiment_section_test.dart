import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:founder_os/app/router.dart';
import 'package:founder_os/domain/experiments/decision.dart';
import 'package:founder_os/domain/experiments/experiment.dart';
import 'package:founder_os/domain/experiments/experiment_repository.dart';
import 'package:founder_os/domain/ideas/idea_errors.dart';
import 'package:founder_os/domain/ideas/idea_status.dart';
import 'package:founder_os/l10n/app_localizations.dart';
import 'package:founder_os/presentation/common/app_buttons.dart';
import 'package:founder_os/presentation/common/choice_boxes.dart';
import 'package:founder_os/presentation/common/clock_provider.dart';
import 'package:founder_os/presentation/common/load_failure.dart';
import 'package:founder_os/presentation/common/status_tag.dart';
import 'package:founder_os/presentation/evidence/evidence_section.dart';
import 'package:founder_os/presentation/experiments/experiment_providers.dart';
import 'package:founder_os/presentation/experiments/experiment_screen.dart';
import 'package:founder_os/presentation/experiments/experiment_section.dart';
import 'package:founder_os/presentation/experiments/experiment_sheet.dart';
import 'package:founder_os/presentation/experiments/hypothesis_sheet.dart';
import 'package:founder_os/presentation/ideas/idea_detail_screen.dart';
import 'package:founder_os/presentation/ideas/ideas_screen.dart';
import 'package:founder_os/presentation/ideas/widgets/history_list.dart';
import 'package:founder_os/presentation/theme/app_theme.dart';

import '../../support/app_harness.dart';
import '../../support/fixed_clock.dart';
import '../../support/team_projects.dart';

final _start = DateTime(2026, 12, 28, 12).toUtc();
final _l = lookupAppLocalizations(const Locale('tr'));
const _empty =
    'Henüz hipotez yok. Fikrin tutması için neyin doğru olması gerektiğini '
    'yaz.';

final _section = find.byType(ExperimentSection);
final _add = find.byKey(const ValueKey('hypothesis-add'));
final _convert = find.byKey(const ValueKey('convert-to-project'));
final _goTo = find.byKey(const ValueKey('go-to-project'));

Finder _inSection(Finder f) => find.descendant(of: _section, matching: f);

Finder _inSheet(Finder f) =>
    find.descendant(of: find.byType(HypothesisSheet), matching: f);

Future<void> _tap(WidgetTester t, Finder f) async {
  await t.ensureVisible(f);
  await t.pumpAndSettle();
  await t.tap(f);
  await t.pumpAndSettle();
}

/// Fikri gerçek karar akışıyla [status] durumuna getirir; kimliği döner.
Future<String> _idea(AppHarness h, IdeaStatus status) async {
  final idea = await h.repo.capture(
    title: 'Kalem SDK',
    importance: Importance.high,
  );
  if (status == IdeaStatus.pool) return idea.id;
  h.clock.advance(const Duration(hours: 25));
  await h.repo.startResearch(idea.id);
  if (status == IdeaStatus.researching) return idea.id;
  await h.repo.decide(
    idea.id,
    verdict: switch (status) {
      IdeaStatus.go => Verdict.go,
      IdeaStatus.noGo => Verdict.noGo,
      _ => Verdict.parked,
    },
    rationale: 'Orta kesim boş.',
    rejectedAlternative: status == IdeaStatus.go ? 'Önce başka fikir' : null,
    revisitAt: status == IdeaStatus.parked ? DateTime.utc(2027, 2, 12) : null,
    overrideReason: 'Test',
  );
  return idea.id;
}

Future<void> _open(
  WidgetTester t,
  AppHarness h,
  String id, {
  ExperimentRepository? repo,
}) async {
  await h.pump(t, experimentRepo: repo);
  unawaited(
    ProviderScope.containerOf(t.element(find.byType(IdeasScreen)))
        .read(routerProvider)
        .push('/fikir/$id'),
  );
  await t.pumpAndSettle();
  expect(find.byType(IdeaDetailScreen), findsOneWidget);
}

/// Yalnız bölümü çizer; kendiliğinden yeniden okuma kapalıdır.
Future<void> _pumpSection(WidgetTester t, ExperimentRepository repo) =>
    t.pumpWidget(
      ProviderScope(
        retry: (_, _) => null,
        overrides: [experimentRepositoryProvider.overrideWithValue(repo)],
        child: MaterialApp(
          locale: const Locale('tr'),
          supportedLocales: const [Locale('tr')],
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          theme: buildAppTheme(),
          home: const Scaffold(
            body: SingleChildScrollView(
              padding: EdgeInsets.all(20),
              child: ExperimentSection(ideaId: 'i1'),
            ),
          ),
        ),
      ),
    );

Hypothesis _hypothesis(String statement) => Hypothesis(
  id: 'h1',
  ideaId: 'i1',
  kind: HypothesisKind.willingnessToPay,
  statement: statement,
  createdAt: _start,
);

const _untested = 'Bu hipotez henüz denenmedi.';

Finder _addExperiment(String hypothesisId) =>
    find.byKey(ValueKey('experiment-add-$hypothesisId'));

Hypothesis _named(String id) => Hypothesis(
  id: id,
  ideaId: 'i1',
  kind: HypothesisKind.price,
  statement: 'Hipotez $id',
  createdAt: _start,
);

Experiment _experiment(
  String metric, {
  String hypothesisId = 'h1',
  double? result,
  ResultSource? source,
}) => Experiment(
  id: metric,
  hypothesisId: hypothesisId,
  method: 'Görüşme',
  metric: metric,
  unit: 'kişi',
  direction: Direction.higherIsBetter,
  successValue: 10,
  stopValue: 3,
  deadline: DateTime.utc(2026, 12, 30),
  createdAt: _start,
  resultValue: result,
  resultSource: source,
  resultRecordedAt: result == null ? null : _start,
);

ExperimentDecision _decision(String experimentId, Decision decision) =>
    ExperimentDecision(
      id: 'k-$experimentId',
      experimentId: experimentId,
      decision: decision,
      rationale: 'Üç görüşme yetti.',
      decidedAt: _start,
    );

/// Deneyi olan bölümü çizer: [_pumpSection]'dan farkı saatin de bağlı olması.
Future<void> _pumpWithClock(
  WidgetTester t,
  ExperimentRepository repo, {
  FixedClock? clock,
}) => t.pumpWidget(
  ProviderScope(
    retry: (_, _) => null,
    overrides: [
      experimentRepositoryProvider.overrideWithValue(repo),
      clockProvider.overrideWithValue(clock ?? FixedClock(_start)),
    ],
    child: MaterialApp(
      locale: const Locale('tr'),
      supportedLocales: const [Locale('tr')],
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      theme: buildAppTheme(),
      home: const Scaffold(
        body: SingleChildScrollView(
          padding: EdgeInsets.all(20),
          child: ExperimentSection(ideaId: 'i1'),
        ),
      ),
    ),
  ),
);

double _top(WidgetTester t, Finder f) => t.getTopLeft(_inSection(f)).dy;

StatusTone _tone(WidgetTester t, String label) => t
    .widget<StatusTag>(
      _inSection(
        find.byWidgetPredicate((w) => w is StatusTag && w.label == label),
      ),
    )
    .tone;

void main() {
  testWidgets('GO fikirde boş durum; bölüm kanıtın altında, geçmişin üstünde', (
    t,
  ) async {
    final h = AppHarness(_start);
    final id = await _idea(h, IdeaStatus.go);
    // Tembel liste bütün bölümleri aynı anda kursun.
    await _open(t, h, id);
    t.view.physicalSize = const Size(780, 4000);
    await t.pumpAndSettle();

    expect(_inSection(find.text('Deney')), findsOneWidget);
    expect(_inSection(find.text('Hipotez ekle')), findsOneWidget);
    expect(_inSection(find.text(_empty)), findsOneWidget);
    expect(
      t.getTopLeft(_section).dy,
      greaterThan(t.getBottomLeft(find.byType(EvidenceSection)).dy),
    );
    expect(
      t.getBottomLeft(_section).dy,
      lessThan(t.getTopLeft(find.byType(HistoryList)).dy),
    );
    expect(_convert, findsOneWidget);
    await h.dispose(t);
  });

  testWidgets('fikirden proje açılmışsa bölüm yine görünür', (t) async {
    final h = AppHarness(_start);
    final id = await _idea(h, IdeaStatus.go);
    h.team.projects = [summary('kalem', sourceIdeaId: id)];
    await _open(t, h, id);
    expect(_goTo, findsOneWidget);
    expect(_section, findsOneWidget);
    await h.dispose(t);
  });

  for (final status in IdeaStatus.values.where((s) => s != IdeaStatus.go)) {
    testWidgets('${status.dbValue} durumundaki fikirde bölüm yok', (t) async {
      final h = AppHarness(_start);
      final id = await _idea(h, status);
      await _open(t, h, id);
      t.view.physicalSize = const Size(780, 4000);
      await t.pumpAndSettle();
      expect(find.byType(EvidenceSection), findsOneWidget);
      expect(find.byType(HistoryList), findsOneWidget);
      expect(_section, findsNothing);
      expect(_add, findsNothing);
      await h.dispose(t);
    });
  }

  testWidgets('iki hipotez: yeni olan üstte, tür cümlenin üstünde', (t) async {
    final h = AppHarness(_start);
    final id = await _idea(h, IdeaStatus.go);
    await h.experiments.addHypothesis(
      ideaId: id,
      kind: HypothesisKind.icp,
      statement: 'Kurucular öder',
    );
    h.clock.advance(const Duration(minutes: 5));
    await h.experiments.addHypothesis(
      ideaId: id,
      kind: HypothesisKind.price,
      statement: 'Aylık 20 dolar uygun',
    );
    await _open(t, h, id);

    double top(String text) => t.getTopLeft(_inSection(find.text(text))).dy;
    expect(top('Fiyat'), lessThan(top('Aylık 20 dolar uygun')));
    expect(top('Aylık 20 dolar uygun'), lessThan(top('Hedef müşteri')));
    expect(top('Hedef müşteri'), lessThan(top('Kurucular öder')));
    expect(find.text(_empty), findsNothing);
    await h.dispose(t);
  });

  testWidgets('düğme sayfayı açar; kayıt bölümde ve Geçmiş\'te görünür', (
    t,
  ) async {
    final h = AppHarness(_start);
    final id = await _idea(h, IdeaStatus.go);
    await _open(t, h, id);
    await _tap(t, _add);
    expect(find.byType(HypothesisSheet), findsOneWidget);

    await _tap(t, _inSheet(find.text('Hedef müşteri')));
    await t.enterText(
      find.byKey(const ValueKey('hypothesis-statement')),
      'Kurucular öder',
    );
    await t.pump();
    await _tap(t, _inSheet(find.byType(PrimaryButton)));

    expect(find.byType(HypothesisSheet), findsNothing);
    t.view.physicalSize = const Size(780, 4000);
    await t.pumpAndSettle();
    expect(_inSection(find.text('Hedef müşteri')), findsOneWidget);
    expect(_inSection(find.text('Kurucular öder')), findsOneWidget);
    expect(find.text(_empty), findsNothing);
    expect(
      find.descendant(
        of: find.byType(HistoryList),
        matching: find.textContaining('Hipotez eklendi: Hedef müşteri'),
      ),
      findsOneWidget,
    );
    await h.dispose(t);
  });

  testWidgets('yüklenirken gösterge var, boş metin yok', (t) async {
    final pending = StreamController<List<Hypothesis>>.broadcast();
    addTearDown(pending.close);
    await _pumpSection(t, _FakeRepository(() => pending.stream));
    await t.pump();
    expect(_inSection(find.byType(CircularProgressIndicator)), findsOneWidget);
    expect(find.text(_empty), findsNothing);
    await t.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('okuma hatası: boş metin yok, ekleme açık; Yenile listeyi '
      'getirir', (t) async {
    var calls = 0;
    await _pumpSection(
      t,
      _FakeRepository(() {
        calls++;
        return calls == 1
            ? Stream.error(StateError('disk'))
            : Stream.value([_hypothesis('Kurucular öder')]);
      }),
    );
    await t.pumpAndSettle();
    expect(_inSection(find.byType(LoadFailure)), findsOneWidget);
    expect(find.text(_l.unexpectedError('experiment-load')), findsOneWidget);
    expect(_inSection(find.text('Deney')), findsOneWidget);
    expect(find.text(_empty), findsNothing);
    expect(t.widget<TextButton>(_add).onPressed, isNotNull);

    await _tap(t, _inSection(find.text(_l.refresh)));
    expect(calls, 2);
    expect(find.byType(LoadFailure), findsNothing);
    expect(find.text('Kurucular öder'), findsOneWidget);
    await t.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('okuma hatası ekranın kalanını bozmaz', (t) async {
    final h = AppHarness(_start);
    final id = await _idea(h, IdeaStatus.go);
    await _open(
      t,
      h,
      id,
      repo: _FakeRepository(() => Stream.error(StateError('disk'))),
    );
    expect(_inSection(find.byType(LoadFailure)), findsOneWidget);
    expect(_inSection(find.text('Deney')), findsOneWidget);
    expect(find.text('Kalem SDK'), findsOneWidget);
    expect(find.byType(EvidenceSection), findsOneWidget);
    expect(find.text(_l.evidenceEmpty), findsOneWidget);
    expect(t.widget<PrimaryButton>(_convert).onPressed, isNotNull);
    await h.dispose(t);
  });

  testWidgets('320 genişlik ve metin 2.0: 280 karakterlik cümle tam görünür, '
      'taşma yok', (t) async {
    t.view.physicalSize = const Size(640, 1136);
    t.view.devicePixelRatio = 2;
    addTearDown(t.view.reset);
    t.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    final text = 'Uzun ' * (hypothesisStatementMaxLength ~/ 5);
    expect(text, hasLength(hypothesisStatementMaxLength));
    await _pumpSection(
      t,
      _FakeRepository(() => Stream.value([_hypothesis(text)])),
    );
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
    final row = t.widget<Text>(_inSection(find.text(text)));
    expect(row.maxLines, isNull);
    expect(row.overflow, isNull);

    await _pumpSection(t, _FakeRepository(() => Stream.value(const [])));
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('deneyler yeniden eskiye, kendi hipotezinin altında', (t) async {
    final repo = _FakeRepository(
      () => Stream.value([_named('h1'), _named('h2')]),
    );
    repo.experiments = (id) => Stream.value([
      _experiment('$id eski', hypothesisId: id),
      _experiment('$id yeni', hypothesisId: id),
    ]);
    await _pumpWithClock(t, repo);
    await t.pumpAndSettle();

    final tops = [
      for (final f in [
        find.text('Hipotez h2'),
        find.text('h2 yeni · Son gün 30 Aralık 2026'),
        find.text('h2 eski · Son gün 30 Aralık 2026'),
        _addExperiment('h2'),
        find.text('Hipotez h1'),
        find.text('h1 yeni · Son gün 30 Aralık 2026'),
        find.text('h1 eski · Son gün 30 Aralık 2026'),
        _addExperiment('h1'),
      ])
        _top(t, f),
    ];
    expect(tops, [...tops]..sort());
    expect(tops.toSet(), hasLength(tops.length));
    expect(find.text(_untested), findsNothing);
    await t.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('ikinci hipotezin düğmesinden açılan deney yalnız onun altında '
      've Geçmiş\'te görünür', (t) async {
    final h = AppHarness(_start);
    final id = await _idea(h, IdeaStatus.go);
    final older = await h.experiments.addHypothesis(
      ideaId: id,
      kind: HypothesisKind.icp,
      statement: 'Kurucular öder',
    );
    h.clock.advance(const Duration(minutes: 5));
    final newer = await h.experiments.addHypothesis(
      ideaId: id,
      kind: HypothesisKind.price,
      statement: 'Aylık 20 dolar uygun',
    );
    await _open(t, h, id);
    expect(_inSection(find.text(_untested)), findsNWidgets(2));
    for (final x in [older, newer]) {
      final size = t.getSize(_addExperiment(x.id));
      expect(size.height, greaterThanOrEqualTo(48));
      expect(size.width, greaterThanOrEqualTo(48));
    }

    await _tap(t, _addExperiment(older.id));
    expect(find.byType(ExperimentSheet), findsOneWidget);
    for (final (field, text) in [
      (IdeaField.method, 'On kurucuyla görüş'),
      (IdeaField.metric, 'Ödeme sözü'),
      (IdeaField.unit, 'kişi'),
      (IdeaField.successValue, '10'),
      (IdeaField.stopValue, '3'),
    ]) {
      await t.enterText(find.byKey(ValueKey('experiment-${field.name}')), text);
      await t.pump();
    }
    Finder inExperimentSheet(Finder f) =>
        find.descendant(of: find.byType(ExperimentSheet), matching: f);
    await _tap(
      t,
      find.descendant(
        of: find.byType(ChoiceBoxes<Direction>),
        matching: find.text('Yüksek'),
      ),
    );
    await _tap(t, inExperimentSheet(find.text('Gün seç')));
    final picker = find.byType(DatePickerDialog);
    final ok = MaterialLocalizations.of(t.element(picker)).okButtonLabel;
    await t.tap(find.descendant(of: picker, matching: find.text(ok)));
    await t.pumpAndSettle();
    await _tap(t, inExperimentSheet(find.byType(PrimaryButton)));
    expect(find.byType(ExperimentSheet), findsNothing);

    t.view.physicalSize = const Size(780, 4000);
    await t.pumpAndSettle();
    final row = find.textContaining('Ödeme sözü · Son gün');
    expect(_inSection(row), findsOneWidget);
    expect(_top(t, row), greaterThan(_top(t, find.text('Kurucular öder'))));
    expect(_top(t, row), lessThan(_top(t, _addExperiment(older.id))));
    expect(_inSection(find.text('Sürüyor')), findsOneWidget);
    // Yeni hipotez üsttedir ve hâlâ denenmemiştir.
    expect(_inSection(find.text(_untested)), findsOneWidget);
    expect(
      _top(t, find.text(_untested)),
      lessThan(_top(t, find.text('Kurucular öder'))),
    );
    expect(
      find.descendant(
        of: find.byType(HistoryList),
        matching: find.textContaining('Deney açıldı'),
      ),
      findsOneWidget,
    );
    await h.dispose(t);
  });

  testWidgets('son gün "Sürüyor"; ekran açıkken UTC günü dönünce '
      '"Süresi geçti"', (t) async {
    final h = AppHarness(_start);
    final id = await _idea(h, IdeaStatus.go);
    final hypothesis = await h.experiments.addHypothesis(
      ideaId: id,
      kind: HypothesisKind.icp,
      statement: 'Kurucular öder',
    );
    final now = h.clock.now();
    final today = DateTime.utc(now.year, now.month, now.day);
    await h.experiments.addExperiment(
      hypothesisId: hypothesis.id,
      method: 'Görüşme',
      metric: 'Ödeme sözü',
      unit: 'kişi',
      direction: Direction.higherIsBetter,
      successValue: 10,
      stopValue: 3,
      deadline: today,
    );
    final lastMinute = today.add(const Duration(hours: 23, minutes: 59));
    h.clock.advance(lastMinute.difference(now));
    await _open(t, h, id);
    expect(_inSection(find.text('Sürüyor')), findsOneWidget);
    expect(_tone(t, 'Sürüyor'), StatusTone.research);

    h.clock.advance(const Duration(minutes: 1));
    await t.pump(const Duration(minutes: 1));
    await t.pumpAndSettle();
    expect(_inSection(find.text('Sürüyor')), findsNothing);
    expect(_inSection(find.text('Süresi geçti')), findsOneWidget);
    expect(_tone(t, 'Süresi geçti'), StatusTone.hold);
    await h.dispose(t);
  });

  testWidgets('gün dönünce bölüm, üst ekran çizilmeden kendisi yenilenir', (
    t,
  ) async {
    final clock = FixedClock(DateTime.utc(2026, 12, 30, 23, 59));
    final repo = _FakeRepository(() => Stream.value([_named('h1')]));
    repo.experiments = (_) => Stream.value([_experiment('Ödeme sözü')]);
    await _pumpWithClock(t, repo, clock: clock);
    await t.pumpAndSettle();
    expect(find.text('Sürüyor'), findsOneWidget);

    clock.advance(const Duration(minutes: 1));
    await t.pump(const Duration(minutes: 1));
    await t.pumpAndSettle();
    expect(find.text('Süresi geçti'), findsOneWidget);
    await t.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('sentetik ve kaynağı bilinmeyen başarı yeşil değildir', (
    t,
  ) async {
    final repo = _FakeRepository(() => Stream.value([_named('h1')]));
    repo.experiments = (_) => Stream.value([
      for (final s in ResultSource.values)
        _experiment(s.json, result: 10, source: s),
    ]);
    await _pumpWithClock(t, repo);
    await t.pumpAndSettle();
    expect(_tone(t, 'Başarılı'), StatusTone.go);
    expect(_tone(t, 'Başarılı, gerçek değil'), StatusTone.neutral);
    expect(_tone(t, 'Başarılı, kaynağı bilinmiyor'), StatusTone.neutral);
    await t.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('ekran okuyucu satırı tek düğüm olarak okur', (t) async {
    final handle = t.ensureSemantics();
    final repo = _FakeRepository(() => Stream.value([_named('h1')]));
    repo.experiments = (_) => Stream.value([_experiment('Ödeme sözü')]);
    await _pumpWithClock(t, repo);
    await t.pumpAndSettle();
    final row = find.semantics.byLabel(RegExp('Ödeme sözü|Sürüyor'));
    expect(row, findsOne);
    final node = row.evaluate().single;
    expect(node.label, 'Sürüyor, Ödeme sözü, Son gün 30 Aralık 2026');
    expect(node.childrenCount, 0);
    handle.dispose();
    await t.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('deneyler yüklenirken gösterge var, "henüz denenmedi" yok, '
      'ekleme açık', (t) async {
    final pending = StreamController<List<Experiment>>.broadcast();
    addTearDown(pending.close);
    final repo = _FakeRepository(() => Stream.value([_named('h1')]));
    repo.experiments = (_) => pending.stream;
    await _pumpWithClock(t, repo);
    await t.pump();
    await t.pump();
    expect(_inSection(find.text('Hipotez h1')), findsOneWidget);
    expect(_inSection(find.byType(CircularProgressIndicator)), findsOneWidget);
    expect(find.text(_untested), findsNothing);
    expect(t.widget<TextButton>(_addExperiment('h1')).onPressed, isNotNull);
    await t.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('bir hipotezin okuma hatası ötekini etkilemez; Yenile yalnız '
      'onu yeniden okutur', (t) async {
    final calls = <String, int>{};
    final repo = _FakeRepository(
      () => Stream.value([_named('h1'), _named('h2')]),
    );
    repo.experiments = (id) {
      final n = calls[id] = (calls[id] ?? 0) + 1;
      return id == 'h1' && n == 1
          ? Stream.error(StateError('disk'))
          : Stream.value([_experiment('$id ölçüt', hypothesisId: id)]);
    };
    await _pumpWithClock(t, repo);
    await t.pumpAndSettle();
    expect(_inSection(find.byType(LoadFailure)), findsOneWidget);
    expect(find.text(_l.unexpectedError('experiment-load')), findsOneWidget);
    expect(
      _top(t, find.byType(LoadFailure)),
      greaterThan(_top(t, find.text('Hipotez h1'))),
    );
    expect(find.textContaining('h2 ölçüt'), findsOneWidget);
    expect(find.text(_untested), findsNothing);
    for (final id in ['h1', 'h2']) {
      expect(t.widget<TextButton>(_addExperiment(id)).onPressed, isNotNull);
    }

    await _tap(t, _inSection(find.text(_l.refresh)));
    expect(calls, {'h1': 2, 'h2': 1});
    expect(find.byType(LoadFailure), findsNothing);
    expect(find.textContaining('h1 ölçüt'), findsOneWidget);
    expect(find.textContaining('h2 ölçüt'), findsOneWidget);
    await t.pumpWidget(const SizedBox.shrink());
  });

  for (final status in IdeaStatus.values.where((s) => s != IdeaStatus.go)) {
    testWidgets('${status.dbValue}: hipotezi olsa da "Deney aç" yok', (
      t,
    ) async {
      final h = AppHarness(_start);
      final id = await _idea(h, status);
      await _open(
        t,
        h,
        id,
        repo: _FakeRepository(() => Stream.value([_named('h1')])),
      );
      t.view.physicalSize = const Size(780, 4000);
      await t.pumpAndSettle();
      expect(find.byType(HistoryList), findsOneWidget);
      expect(_section, findsNothing);
      expect(find.text('Deney aç'), findsNothing);
      await h.dispose(t);
    });
  }

  testWidgets('320 genişlik ve metin 2.0: 120 karakterlik ölçüt ve en uzun '
      'etiket tam görünür, taşma yok', (t) async {
    t.view.physicalSize = const Size(640, 1136);
    t.view.devicePixelRatio = 2;
    addTearDown(t.view.reset);
    t.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    final metric = 'Ölçüt ' * (experimentMetricMaxLength ~/ 6);
    expect(metric, hasLength(experimentMetricMaxLength));
    final repo = _FakeRepository(() => Stream.value([_named('h1')]));
    repo.experiments = (_) => Stream.value([
      _experiment(metric, result: 10, source: ResultSource.unknown),
    ]);
    await _pumpWithClock(t, repo);
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
    for (final text in [
      'Başarılı, kaynağı bilinmiyor',
      '$metric · Son gün 30 Aralık 2026',
    ]) {
      final f = _inSection(find.text(text));
      final widget = t.widget<Text>(f);
      expect(widget.maxLines, isNull);
      expect(widget.overflow, isNull);
      expect(t.getRect(f).right, lessThanOrEqualTo(320));
    }
    await t.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('satır düğme olarak okunur; ekran okuyucunun dokunma eylemi '
      'ayrıntıyı açar; yükseklik en az 48', (t) async {
    final handle = t.ensureSemantics();
    final h = AppHarness(_start);
    final id = await _idea(h, IdeaStatus.go);
    final repo = _FakeRepository(() => Stream.value([_named('h1')]));
    repo.experiments = (_) => Stream.value([_experiment('Söz')]);
    await _open(t, h, id, repo: repo);
    t.view.physicalSize = const Size(780, 4000);
    await t.pumpAndSettle();

    final row = find.semantics.byLabel(RegExp('Söz|Sürüyor'));
    expect(row, findsOne);
    final node = row.evaluate().single;
    expect(node.label, 'Sürüyor, Söz, Son gün 30 Aralık 2026');
    expect(node.childrenCount, 0);
    expect(node.flagsCollection.isButton, isTrue);
    expect(node.rect.height, greaterThanOrEqualTo(48));
    final ink = find.ancestor(
      of: find.text('Söz · Son gün 30 Aralık 2026'),
      matching: find.byType(InkWell),
    );
    expect(t.getSize(ink).height, greaterThanOrEqualTo(48));

    t.semantics.tap(row);
    await t.pumpAndSettle();
    expect(find.byType(ExperimentScreen), findsOneWidget);
    handle.dispose();
    await h.dispose(t);
  });

  testWidgets('verilmiş karar satırın etiketidir; ekran okuyucu da okur', (
    t,
  ) async {
    final handle = t.ensureSemantics();
    final repo = _FakeRepository(() => Stream.value([_named('h1')]));
    repo
      ..experiments = ((_) => Stream.value([
        for (final d in Decision.values)
          _experiment(d.json, result: 10, source: ResultSource.real),
      ]))
      ..decisions = (id) => Stream.value(_decision(id, Decision.fromJson(id)));
    await _pumpWithClock(t, repo);
    await t.pumpAndSettle();
    for (final (decision, label, tone) in [
      (Decision.go, 'Devam', StatusTone.go),
      (Decision.pivot, 'Pivot', StatusTone.neutral),
      (Decision.stop, 'Bırak', StatusTone.noGo),
      (Decision.riskProceed, 'Riskle ilerle', StatusTone.hold),
    ]) {
      expect(_tone(t, label), tone);
      expect(
        find.semantics.byLabel(
          '$label, ${decision.json}, Son gün 30 Aralık 2026',
        ),
        findsOne,
      );
    }
    expect(find.text('Başarılı'), findsNothing);
    expect(find.text('Karar ver'), findsNothing);
    handle.dispose();
    await t.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('karar yüklenirken etiket ve ek gösterge yok; satır ölçütle '
      'okunur, karar gelince etiket çıkar', (t) async {
    final handle = t.ensureSemantics();
    final decisions = StreamController<ExperimentDecision?>.broadcast();
    addTearDown(decisions.close);
    final repo = _FakeRepository(() => Stream.value([_named('h1')]));
    repo
      ..experiments = ((_) => Stream.value([
        _experiment('Söz', result: 10, source: ResultSource.real),
      ]))
      ..decisions = (_) => decisions.stream;
    await _pumpWithClock(t, repo);
    await t.pumpAndSettle();
    const meta = 'Söz · Son gün 30 Aralık 2026';
    expect(find.text(meta), findsOneWidget);
    expect(find.byType(StatusTag), findsNothing);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.byType(LoadFailure), findsNothing);
    final node = find.semantics.byLabel(meta).evaluate().single;
    expect(node.flagsCollection.isButton, isTrue);

    decisions.add(_decision('Söz', Decision.riskProceed));
    await t.pumpAndSettle();
    expect(_tone(t, 'Riskle ilerle'), StatusTone.hold);
    expect(find.text('Başarılı'), findsNothing);
    handle.dispose();
    await t.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('bir deneyin kararı okunamazken ötekinin etiketi görünür; '
      'Yenile yalnız o kararı yeniden okutur', (t) async {
    final handle = t.ensureSemantics();
    final calls = <String, int>{};
    var listReads = 0;
    final repo = _FakeRepository(() => Stream.value([_named('h1')]));
    repo
      ..experiments = ((_) {
        listReads++;
        return Stream.value([
          for (final id in ['A', 'B'])
            _experiment(id, result: 10, source: ResultSource.real),
        ]);
      })
      ..decisions = (id) {
        final n = calls[id] = (calls[id] ?? 0) + 1;
        return id == 'A' && n == 1
            ? Stream.error(StateError('disk'))
            : Stream.value(_decision(id, Decision.stop));
      };
    await _pumpWithClock(t, repo);
    await t.pumpAndSettle();
    expect(_inSection(find.byType(LoadFailure)), findsOneWidget);
    expect(find.text(_l.unexpectedError('experiment-load')), findsOneWidget);
    expect(find.text('Bırak'), findsOneWidget);
    expect(find.text('Başarılı'), findsNothing);
    // Hata, etiketin yerindedir: kendi satırının üstünde, B'nin altında.
    final failure = _top(t, find.byType(LoadFailure));
    expect(failure, greaterThan(_top(t, find.textContaining('B · Son gün'))));
    expect(failure, lessThan(_top(t, find.textContaining('A · Son gün'))));
    expect(find.semantics.byLabel('A · Son gün 30 Aralık 2026'), findsOne);
    expect(find.semantics.byLabel(_l.refresh), findsOne);

    t.semantics.tap(find.semantics.byLabel(_l.refresh));
    await t.pumpAndSettle();
    expect(calls, {'A': 2, 'B': 1});
    expect(listReads, 1);
    expect(find.byType(LoadFailure), findsNothing);
    expect(find.text('Bırak'), findsNWidgets(2));
    handle.dispose();
    await t.pumpWidget(const SizedBox.shrink());
  });

  for (final broken in [false, true]) {
    testWidgets('karar ${broken ? 'okunamazken' : 'yüklenirken'} satıra '
        'dokununca ayrıntı açılır', (t) async {
      final decisions = StreamController<ExperimentDecision?>.broadcast();
      addTearDown(decisions.close);
      final h = AppHarness(_start);
      final id = await _idea(h, IdeaStatus.go);
      final repo = _FakeRepository(() => Stream.value([_named('h1')]));
      repo
        ..experiments = ((_) => Stream.value([_experiment('Söz')]))
        ..decisions = (_) =>
            broken ? Stream.error(StateError('disk')) : decisions.stream;
      await _open(t, h, id, repo: repo);
      t.view.physicalSize = const Size(780, 4000);
      await t.pumpAndSettle();
      final row = find.text('Söz · Son gün 30 Aralık 2026');
      final ink = find.ancestor(of: row, matching: find.byType(InkWell));
      expect(t.getSize(ink).height, greaterThanOrEqualTo(48));
      await t.tap(row);
      // Ayrıntıda karar yüklenirken gösterge döner; ağaç durulmaz.
      await t.pump();
      await t.pump(const Duration(seconds: 1));
      expect(find.byType(ExperimentScreen), findsOneWidget);
      await h.dispose(t);
    });
  }

  testWidgets('gerçek depoda karar verilince açık bölümün etiketi yenilenir', (
    t,
  ) async {
    final h = AppHarness(_start);
    final id = await _idea(h, IdeaStatus.go);
    final hypothesis = await h.experiments.addHypothesis(
      ideaId: id,
      kind: HypothesisKind.icp,
      statement: 'Kurucular öder',
    );
    final experiment = await h.experiments.addExperiment(
      hypothesisId: hypothesis.id,
      method: 'Görüşme',
      metric: 'Ödeme sözü',
      unit: 'kişi',
      direction: Direction.higherIsBetter,
      successValue: 10,
      stopValue: 3,
      deadline: DateTime.utc(2026, 12, 30),
    );
    await _open(t, h, id);
    t.view.physicalSize = const Size(780, 4000);
    await t.pumpAndSettle();
    expect(_inSection(find.text('Sürüyor')), findsOneWidget);

    await h.experiments.decide(
      experimentId: experiment.id,
      decision: Decision.riskProceed,
      rationale: 'Beklemek pahalı.',
    );
    await t.pumpAndSettle();
    expect(_inSection(find.text('Sürüyor')), findsNothing);
    expect(_tone(t, 'Riskle ilerle'), StatusTone.hold);
    expect(find.text('Deney kararı: Riskle ilerle'), findsOneWidget);
    await h.dispose(t);
  });

  testWidgets('320 genişlik ve metin 2.0: karar okunamazken taşma yok', (
    t,
  ) async {
    t.view.physicalSize = const Size(640, 1136);
    t.view.devicePixelRatio = 2;
    addTearDown(t.view.reset);
    t.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    final repo = _FakeRepository(() => Stream.value([_named('h1')]));
    repo
      ..experiments = ((_) => Stream.value([_experiment('Ödeme sözü')]))
      ..decisions = (_) => Stream.error(StateError('disk'));
    await _pumpWithClock(t, repo);
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
    expect(find.byType(LoadFailure), findsOneWidget);
    await t.pumpWidget(const SizedBox.shrink());
  });
}

/// Yalnız hipotez akışını veren depo; öteki çağrılar beklenmez.
class _FakeRepository implements ExperimentRepository {
  _FakeRepository(this._hypotheses);

  final Stream<List<Hypothesis>> Function() _hypotheses;

  @override
  Stream<List<Hypothesis>> watchHypotheses(String ideaId) => _hypotheses();

  /// Hipotezin deneyleri; verilmezse boş liste.
  Stream<List<Experiment>> Function(String hypothesisId) experiments = (_) =>
      Stream.value(const []);

  @override
  Stream<List<Experiment>> watchExperiments(String hypothesisId) =>
      experiments(hypothesisId);

  /// Deneyin kararı; verilmezse yok.
  Stream<ExperimentDecision?> Function(String experimentId) decisions = (_) =>
      Stream.value(null);

  @override
  Stream<ExperimentDecision?> watchDecision(String experimentId) =>
      decisions(experimentId);

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError(invocation.memberName.toString());
}
