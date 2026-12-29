import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:founder_os/app/router.dart';
import 'package:founder_os/domain/brief/research_brief.dart';
import 'package:founder_os/domain/evidence/evidence.dart';
import 'package:founder_os/domain/experiments/decision.dart';
import 'package:founder_os/domain/experiments/decision_options.dart';
import 'package:founder_os/domain/experiments/experiment.dart';
import 'package:founder_os/domain/experiments/experiment_repository.dart';
import 'package:founder_os/domain/ideas/idea.dart';
import 'package:founder_os/domain/ideas/idea_errors.dart';
import 'package:founder_os/domain/ideas/idea_status.dart';
import 'package:founder_os/l10n/app_localizations.dart';
import 'package:founder_os/presentation/common/action_bar.dart';
import 'package:founder_os/presentation/common/app_buttons.dart';
import 'package:founder_os/presentation/common/choice_boxes.dart';
import 'package:founder_os/presentation/common/clock_provider.dart';
import 'package:founder_os/presentation/common/format.dart';
import 'package:founder_os/presentation/common/load_failure.dart';
import 'package:founder_os/presentation/common/screen_header.dart';
import 'package:founder_os/presentation/common/stale_notice.dart';
import 'package:founder_os/presentation/evidence/evidence_providers.dart';
import 'package:founder_os/presentation/evidence/evidence_sheet.dart';
import 'package:founder_os/presentation/experiments/decision_choices.dart';
import 'package:founder_os/presentation/experiments/experiment_decision_screen.dart';
import 'package:founder_os/presentation/experiments/experiment_providers.dart';
import 'package:founder_os/presentation/experiments/experiment_screen.dart';
import 'package:founder_os/presentation/experiments/go_evidence_picker.dart';
import 'package:founder_os/presentation/ideas/idea_providers.dart';
import 'package:founder_os/presentation/ideas/ideas_screen.dart';

import '../../support/app_harness.dart';
import '../../support/fixed_clock.dart';
import '../../support/late_close_harness.dart';
import '../../support/router_location.dart';

final _now = DateTime.utc(2026, 12, 28, 12);
final _l = lookupAppLocalizations(const Locale('tr'));

const _exists = 'Bu deneyin kararı zaten verilmiş.';
const _notAllowed = 'Bu karar şu an verilemiyor.';
const _immutable = 'Karar bir kez verilir, değişmez.';
const _scope =
    'Bu karar deney içindir. Fikrin Go kararını değiştirmez ve ticari onay '
    'değildir.';
const _rationaleError =
    'Gerekçe 1–500 karakter olmalı; denetim karakteri içeremez.';
const _statementError =
    'Hipotez 1–280 karakter olmalı; denetim karakteri içeremez.';

const _names = {
  Decision.go: 'Devam',
  Decision.pivot: 'Pivot',
  Decision.stop: 'Bırak',
  Decision.riskProceed: 'Riskle ilerle',
};

typedef _Call = ({
  String id,
  Decision decision,
  String rationale,
  String? evidenceId,
  HypothesisKind? pivotKind,
  String? pivotStatement,
});

final Finder _screen = find.byType(ExperimentDecisionScreen);
final Finder _submit = find.descendant(
  of: find.byType(IssueActionBar),
  matching: find.byType(PrimaryButton),
);

Finder _field(String label) => find.byWidgetPredicate(
  (w) => w is TextField && w.decoration?.labelText == label,
);
final Finder _rationale = _field('Gerekçe');
final Finder _statement = _field('Hipotez');

Finder _box(Decision d) => find.descendant(
  of: find.byType(DecisionChoices),
  matching: find.text(_names[d]!),
);

Finder _kind(HypothesisKind k) => find.descendant(
  of: find.byType(ChoiceBoxes<HypothesisKind>),
  matching: find.text(_l.hypothesisKind(k.json)),
);

Future<void> _tap(WidgetTester t, Finder f) async {
  await t.ensureVisible(f);
  await t.pumpAndSettle();
  await t.tap(f);
  await t.pumpAndSettle();
}

Future<void> _type(WidgetTester t, Finder f, String text) async {
  await t.enterText(f, text);
  await t.pump();
}

String _text(WidgetTester t, Finder f) =>
    t.widget<TextField>(f).controller!.text;

String? _error(WidgetTester t, Finder f) =>
    t.widget<TextField>(f).decoration!.errorText;

DecisionChoices _choices(WidgetTester t) =>
    t.widget<DecisionChoices>(find.byType(DecisionChoices));

bool _enabled(WidgetTester t) =>
    t.widget<PrimaryButton>(_submit).onPressed != null;

void _expectNoForm() {
  expect(find.byType(DecisionChoices), findsNothing);
  expect(find.byType(TextField), findsNothing);
  expect(find.byType(IssueActionBar), findsNothing);
}

Hypothesis _hypothesis({String statement = 'Kurucular öder'}) => Hypothesis(
  id: 'h1',
  ideaId: 'i1',
  kind: HypothesisKind.price,
  statement: statement,
  createdAt: _now,
);

/// Sonucu yazılmış deney; [result] null ise sonuçsuz.
Experiment _experiment({
  double? result = 12.5,
  ResultSource source = ResultSource.real,
  String metric = 'Ödeme sözü',
  String unit = 'kişi',
  String ref = 'Görüşme 3',
}) => Experiment(
  id: 'e1',
  hypothesisId: 'h1',
  method: 'On kurucuyla görüş',
  metric: metric,
  unit: unit,
  direction: Direction.higherIsBetter,
  successValue: 10,
  stopValue: 2.5,
  deadline: DateTime.utc(2026, 12, 30),
  createdAt: _now,
  resultValue: result,
  resultSource: result == null ? null : source,
  resultRef: result == null ? null : ref,
  resultRecordedAt: result == null ? null : _now,
);

ExperimentDecision _decision([Decision decision = Decision.stop]) =>
    ExperimentDecision(
      id: 'k1',
      experimentId: 'e1',
      decision: decision,
      rationale: 'Yeter',
      decidedAt: _now,
    );

final _idea = Idea(
  id: 'i1',
  title: 'Kalem SDK',
  pitch: '',
  importance: Importance.high,
  status: IdeaStatus.go,
  createdAt: _now,
  pooledAt: _now,
  researchStartedAt: _now,
  decidedAt: _now,
  revisitAt: null,
);

/// Gerçek depoyla "Deney" ekranını, üstüne karar ekranını açar.
Future<(AppHarness, _SpyRepository, Experiment)> _openReal(
  WidgetTester t, {
  double? result = 5,
}) async {
  final h = AppHarness(_now);
  final ms = _now.millisecondsSinceEpoch;
  await h.db.customStatement(
    'INSERT INTO ideas (id, owner_id, title, importance, status, created_at, '
    'pooled_at, research_started_at, decided_at) '
    "VALUES ('i1', 'local', 'Kalem SDK', 2, ?, ?, ?, ?, ?)",
    [IdeaStatus.go.dbValue, ms, ms, ms, ms],
  );
  final experiment = (await t.runAsync(() async {
    final hypothesis = await h.experiments.addHypothesis(
      ideaId: 'i1',
      kind: HypothesisKind.price,
      statement: 'Kurucular öder',
    );
    final e = await h.experiments.addExperiment(
      hypothesisId: hypothesis.id,
      method: 'On kurucuyla görüş',
      metric: 'Ödeme sözü',
      unit: 'kişi',
      direction: Direction.higherIsBetter,
      successValue: 10,
      stopValue: 2.5,
      deadline: DateTime.utc(2026, 12, 30),
    );
    if (result == null) return e;
    return h.experiments.recordResult(
      experimentId: e.id,
      value: result,
      source: ResultSource.real,
      ref: 'Görüşme 3',
    );
  }))!;
  // Yeni kayıtların sırası rastgele kimliğe kalmasın.
  h.clock.advance(const Duration(minutes: 5));
  final spy = _SpyRepository(h.experiments);
  await h.pump(t, experimentRepo: spy);
  t.view.physicalSize = const Size(780, 4000);
  final router = ProviderScope.containerOf(t.element(find.byType(IdeasScreen)))
      .read(routerProvider);
  final path = '/fikir/i1/deney/${experiment.hypothesisId}/${experiment.id}';
  unawaited(router.push(path));
  await t.pumpAndSettle();
  unawaited(router.push('$path/karar'));
  await t.pumpAndSettle();
  expect(_screen, findsOneWidget);
  return (h, spy, experiment);
}

/// Küçük uygulamada, alttaki ekranın üstünde ekranı sahte depoyla açar.
/// [tall] iken ekranın tamamı görünür.
Future<_SpyRepository> _openFake(
  WidgetTester t, {
  _SpyRepository? repo,
  Stream<Idea?> Function()? idea,
  Stream<List<Evidence>> Function()? evidence,
  FixedClock? clock,
  bool tall = true,
  bool settle = true,
}) async {
  if (tall) {
    t.view.physicalSize = const Size(780, 4000);
    t.view.devicePixelRatio = 2;
    addTearDown(t.view.reset);
  }
  final spy = repo ?? _SpyRepository(null);
  await pumpBelowScreen(
    t,
    overrides: [
      experimentRepositoryProvider.overrideWithValue(spy),
      clockProvider.overrideWithValue(clock ?? FixedClock(_now)),
      ideaProvider('i1')
          .overrideWith((_) => idea?.call() ?? Stream.value(_idea)),
      ideaEvidenceProvider('i1')
          .overrideWith((_) => evidence?.call() ?? Stream.value(const [])),
    ],
  );
  unawaited(
    Navigator.of(belowContext(t)).push(
      MaterialPageRoute<void>(
        builder: (_) => const ExperimentDecisionScreen(
          ideaId: 'i1',
          hypothesisId: 'h1',
          experimentId: 'e1',
        ),
      ),
    ),
  );
  if (settle) {
    await t.pumpAndSettle();
  } else {
    await t.pump();
    await t.pump(const Duration(seconds: 1));
  }
  return spy;
}

Future<void> _fillPivot(
  WidgetTester t, {
  String rationale = 'Fiyat yanlış.',
  String statement = 'Ajanslar öder',
}) async {
  await _tap(t, _box(Decision.pivot));
  await _type(t, _rationale, rationale);
  await _tap(t, _kind(HypothesisKind.icp));
  await _type(t, _statement, statement);
}

void _expectPivotKept(
  WidgetTester t, {
  String rationale = 'Fiyat yanlış.',
  String statement = 'Ajanslar öder',
}) {
  expect(_choices(t).selected, Decision.pivot);
  expect(_text(t, _rationale), rationale);
  expect(_text(t, _statement), statement);
  expect(
    t
        .widget<ChoiceBoxes<HypothesisKind>>(
          find.byType(ChoiceBoxes<HypothesisKind>),
        )
        .selected,
    HypothesisKind.icp,
  );
}

Future<List<String>> _eventTypes(WidgetTester t, AppHarness h) async => [
  for (final e in (await t.runAsync(() => h.db.select(h.db.events).get()))!)
    e.type,
];

Future<List<Hypothesis>> _hypotheses(WidgetTester t, AppHarness h) async =>
    (await t.runAsync(() => h.experiments.watchHypotheses('i1').first))!;

Evidence _evidence(
  String id, {
  EvidenceKind kind = EvidenceKind.manual,
  Polarity polarity = Polarity.supports,
  Strength strength = Strength.medium,
  String? claim,
  String sourceRef = 'Görüşme notu',
  DateTime? observedAt,
}) => Evidence(
  id: id,
  ideaId: 'i1',
  kind: kind,
  polarity: polarity,
  strength: strength,
  claim: claim ?? 'İddia $id',
  sourceRef: sourceRef,
  observedAt: observedAt ?? DateTime.utc(2026, 12, 20),
  briefSuggestionId: kind == EvidenceKind.brief ? 's1' : null,
  createdAt: _now,
);

final Finder _picker = find.byType(GoEvidencePicker);

GoEvidencePicker _pickerOf(WidgetTester t) =>
    t.widget<GoEvidencePicker>(_picker);

Finder _claim(String text) =>
    find.descendant(of: _picker, matching: find.text(text));

final Finder _addEvidence = find.descendant(
  of: _picker,
  matching: find.byType(SecondaryButton),
);

/// Ekranın saatini ilerletir ve dakikalık yenilemeyi bekler.
Future<void> _advance(WidgetTester t, FixedClock clock, Duration d) async {
  clock.advance(d);
  await t.pump(const Duration(minutes: 1));
  await t.pump();
}

void main() {
  testWidgets('başlık, dayanak, seçenekler ve notlar sırayla; seçim yok, '
      'gerekçe boş, düğme pasif', (t) async {
    await _openFake(t);
    final order = [
      for (final f in [
        find.text('Deney kararı'),
        find.text('Kurucular öder'),
        find.text('Ödeme sözü'),
        find.text('Başarı: en az 10 kişi'),
        find.text('Bırakma: en çok 2,5 kişi'),
        find.text('Sonuç: 12,5 kişi'),
        find.text('Kaynak: Gerçek · Görüşme 3'),
        for (final d in Decision.values) _box(d),
        _rationale,
        find.text(_scope),
        find.text(_immutable),
        find.text('Kararı kaydet'),
      ])
        t.getTopLeft(f).dy,
    ];
    expect(order, [...order]..sort());
    expect(order.toSet(), hasLength(order.length));
    expect(_choices(t).selected, isNull);
    expect(_text(t, _rationale), isEmpty);
    expect(t.widget<TextField>(_rationale).maxLength, 500);
    expect(find.text('Yeni hipotez'), findsNothing);
    expect(_statement, findsNothing);
    expect(_enabled(t), isFalse);
  });

  testWidgets('sonuç yokken sonuç ve kaynak satırı yok; yalnız "Riskle '
      'ilerle" açık', (t) async {
    await _openFake(
      t,
      repo: _SpyRepository(null)..experiment = _experiment(result: null),
    );
    expect(find.textContaining('Sonuç: '), findsNothing);
    expect(find.textContaining('Kaynak: '), findsNothing);
    expect(_choices(t).options.open, {Decision.riskProceed});
  });

  group('gerçek depo', () {
    for (final (decision, result) in [
      (Decision.pivot, 5.0),
      (Decision.stop, 5.0),
      (Decision.riskProceed, 5.0),
      (Decision.riskProceed, null),
    ]) {
      testWidgets('${decision.json}, sonuç $result: karar ve geçmiş yazılır, '
          '"Deney"e dönülür, fikir değişmez', (t) async {
        final (h, spy, e) = await _openReal(t, result: result);
        final pivot = decision == Decision.pivot;
        if (pivot) {
          await _fillPivot(
            t,
            rationale: '  Fiyat yanlış. ',
            statement: ' Ajanslar öder ',
          );
        } else {
          await _tap(t, _box(decision));
          await _type(t, _rationale, '  Fiyat yanlış. ');
        }
        expect(_enabled(t), isTrue);
        await _tap(t, _submit);

        expect(_screen, findsNothing);
        expect(find.byType(ExperimentScreen), findsOneWidget);
        expect(find.text(_names[decision]!), findsOneWidget);
        expect(find.text('Fiyat yanlış.'), findsOneWidget);
        expect(spy.calls, hasLength(1));

        final saved = (await t.runAsync(
          () => h.experiments.watchDecision(e.id).first,
        ))!;
        expect(saved.decision, decision);
        expect(saved.rationale, 'Fiyat yanlış.');
        expect(saved.evidenceId, isNull);
        final hypotheses = await _hypotheses(t, h);
        if (pivot) {
          expect(hypotheses, hasLength(2));
          final added = hypotheses.last;
          expect(added.id, saved.pivotHypothesisId);
          expect(added.kind, HypothesisKind.icp);
          expect(added.statement, 'Ajanslar öder');
        } else {
          expect(hypotheses, hasLength(1));
          expect(saved.pivotHypothesisId, isNull);
        }
        final events = await _eventTypes(t, h);
        expect(events.where((e) => e == 'experiment.decided'), hasLength(1));
        expect(
          events.where((e) => e == 'hypothesis.added'),
          hasLength(pivot ? 2 : 1),
        );
        final idea = (await t.runAsync(
          () => h.db.customSelect('SELECT status FROM ideas').getSingle(),
        ))!;
        expect(idea.read<String>('status'), IdeaStatus.go.dbValue);

        // Geçmiş satırı fikrin detayında.
        final router = ProviderScope.containerOf(
          t.element(find.byType(ExperimentScreen)),
        ).read(routerProvider);
        unawaited(router.push('/fikir/i1'));
        await t.pumpAndSettle();
        expect(
          find.textContaining('Deney kararı: ${_names[decision]}'),
          findsOneWidget,
        );
        await h.dispose(t);
      });
    }

    testWidgets('Pivot doldurulup "Bırak" seçilince yeni hipotez oluşmaz', (
      t,
    ) async {
      final (h, spy, _) = await _openReal(t);
      await _fillPivot(t);
      await _tap(t, _box(Decision.stop));
      await _tap(t, _submit);
      expect(_screen, findsNothing);
      expect(spy.calls.single.decision, Decision.stop);
      expect(spy.calls.single.pivotKind, isNull);
      expect(spy.calls.single.pivotStatement, isNull);
      expect(await _hypotheses(t, h), hasLength(1));
      await h.dispose(t);
    });

    testWidgets('yazarken karar başka yerde verilir: uyarı çıkar, form '
        'gider', (t) async {
      final (h, spy, e) = await _openReal(t);
      await _tap(t, _box(Decision.stop));
      await _type(t, _rationale, 'Yeter');
      expect(find.text(_exists), findsNothing);
      await h.experiments.decide(
        experimentId: e.id,
        decision: Decision.riskProceed,
        rationale: 'Beklemek pahalı.',
      );
      await t.pumpAndSettle();
      expect(find.text(_exists), findsOneWidget);
      expect(find.text('Kurucular öder'), findsOneWidget);
      _expectNoForm();
      expect(spy.calls, isEmpty);
      await h.dispose(t);
    });

    testWidgets("ekran açıkken fikir GO'dan çıkar: Yenile, yazılanlar kalır, "
        'kayıt yok', (t) async {
      final (h, _, e) = await _openReal(t);
      await _fillPivot(t);
      await h.db.customStatement("UPDATE ideas SET status = 'parked'");
      await _tap(t, _submit);
      expect(find.byType(StaleNotice), findsOneWidget);
      _expectPivotKept(t);
      expect(
        await t.runAsync(() => h.experiments.watchDecision(e.id).first),
        isNull,
      );
      expect(await _hypotheses(t, h), hasLength(1));

      await _tap(t, find.text(_l.refresh));
      expect(find.byType(StaleNotice), findsNothing);
      _expectPivotKept(t);
      await h.dispose(t);
    });

    testWidgets('kayıt silinmişse /fikirler açılır', (t) async {
      final (h, spy, _) = await _openReal(t);
      spy.onDecide = () => Future.error(const NotFoundError('e1'));
      await _tap(t, _box(Decision.stop));
      await _type(t, _rationale, 'Yeter');
      await _tap(t, _submit);
      expect(_screen, findsNothing);
      expect(routerLocation(t), '/fikirler');
      await h.dispose(t);
    });
  });

  testWidgets('eksik alanlarla düğme pasif, depo çağrılmaz', (t) async {
    final spy = await _openFake(t);
    Future<void> expectBlocked(String reason) async {
      expect(_enabled(t), isFalse, reason: reason);
      await _tap(t, _submit);
      expect(spy.calls, isEmpty, reason: reason);
    }

    await _type(t, _rationale, 'Yeter');
    await expectBlocked('karar yok');
    await _tap(t, _box(Decision.stop));
    for (final blank in ['', '  \n ']) {
      await _type(t, _rationale, blank);
      await expectBlocked('gerekçe "$blank"');
    }
    await _type(t, _rationale, 'Yeter');
    expect(_enabled(t), isTrue);

    await _tap(t, _box(Decision.pivot));
    await expectBlocked('tür ve cümle yok');
    await _type(t, _statement, 'Ajanslar öder');
    await expectBlocked('tür yok');
    await _tap(t, _kind(HypothesisKind.icp));
    expect(_enabled(t), isTrue);
    for (final blank in ['', '  \n ']) {
      await _type(t, _statement, blank);
      await expectBlocked('cümle "$blank"');
    }
  });

  testWidgets('karar değişince Pivot alanları gizlenir, yazılan silinmez', (
    t,
  ) async {
    await _openFake(t);
    await _fillPivot(t);
    expect(find.text('Yeni hipotez'), findsOneWidget);
    await _tap(t, _box(Decision.riskProceed));
    expect(find.text('Yeni hipotez'), findsNothing);
    expect(find.byType(ChoiceBoxes<HypothesisKind>), findsNothing);
    expect(_statement, findsNothing);
    expect(_text(t, _rationale), 'Fiyat yanlış.');
    await _tap(t, _box(Decision.pivot));
    _expectPivotKept(t);
  });

  testWidgets('başarılı ve gerçek sonuçta "Devam" kapalı; gerekçe onu açmaz', (
    t,
  ) async {
    final spy = await _openFake(t);
    void expectClosed() {
      expect(_choices(t).options.open, isNot(contains(Decision.go)));
      expect(find.text('Uygun kanıt yok.'), findsOneWidget);
      expect(_choices(t).selected, isNull);
      expect(_enabled(t), isFalse);
    }

    expectClosed();
    await _type(t, _rationale, 'Sonuç çok iyi.');
    await _tap(t, _box(Decision.go));
    expectClosed();
    await _tap(t, _submit);
    expect(spy.calls, isEmpty);
  });

  testWidgets('süre ekran açıkken geçince "Bırak" açılır', (t) async {
    final clock = FixedClock(_now);
    await _openFake(
      t,
      clock: clock,
      repo: _SpyRepository(null)..experiment = _experiment(result: null),
    );
    expect(_choices(t).options.open, {Decision.riskProceed});
    clock.advance(const Duration(days: 3));
    await t.pump(const Duration(minutes: 1));
    await t.pump();
    expect(_choices(t).options.open, {Decision.stop, Decision.riskProceed});
    await _tap(t, _box(Decision.stop));
    expect(_choices(t).selected, Decision.stop);
  });

  testWidgets('seçili karar kapanınca seçim düşer, açılınca geri gelmez', (
    t,
  ) async {
    final clock = FixedClock(_now);
    await _openFake(t, clock: clock);
    await _tap(t, _box(Decision.stop));
    await _type(t, _rationale, 'Yeter');
    expect(_enabled(t), isTrue);
    clock.advance(const Duration(days: -1));
    await t.pump(const Duration(minutes: 1));
    await t.pump();
    expect(_choices(t).options.open, isEmpty);
    expect(_choices(t).selected, isNull);
    expect(_enabled(t), isFalse);
    clock.advance(const Duration(days: 1));
    await t.pump(const Duration(minutes: 1));
    await t.pump();
    expect(_choices(t).options.open, contains(Decision.stop));
    expect(_choices(t).selected, isNull);
    expect(_text(t, _rationale), 'Yeter');
  });

  group('okuma', () {
    final slow = <String, Future<void> Function(WidgetTester)>{
      'fikir': (t) => _openFake(
        t,
        settle: false,
        idea: () => StreamController<Idea?>().stream,
      ),
      'hipotez': (t) => _openFake(
        t,
        settle: false,
        repo: _SpyRepository(null)
          ..hypotheses = () => StreamController<List<Hypothesis>>().stream,
      ),
      'deney': (t) => _openFake(
        t,
        settle: false,
        repo: _SpyRepository(null)
          ..experiments = () => StreamController<List<Experiment>>().stream,
      ),
      'karar': (t) => _openFake(
        t,
        settle: false,
        repo: _SpyRepository(null)
          ..decision = () => StreamController<ExperimentDecision?>().stream,
      ),
    };
    for (final MapEntry(key: name, value: open) in slow.entries) {
      testWidgets('$name yüklenirken tek gösterge, form yok', (t) async {
        await open(t);
        expect(find.byType(CircularProgressIndicator), findsOneWidget);
        expect(find.byType(ScreenHeader), findsOneWidget);
        expect(find.byType(StaleNotice), findsNothing);
        expect(find.byType(LoadFailure), findsNothing);
        _expectNoForm();
      });
    }

    for (final name in ['fikir', 'hipotez', 'deney', 'karar']) {
      testWidgets('$name okunamazken kod görünür, form yok; "Yenile" açar', (
        t,
      ) async {
        var broken = true;
        Stream<T> read<T>(String which, T value) => broken && which == name
            ? Stream.error(StateError('disk'))
            : Stream.value(value);
        final spy = _SpyRepository(null)
          ..hypotheses = (() => read('hipotez', [_hypothesis()]))
          ..experiments = (() => read('deney', [_experiment()]))
          ..decision = (() => read('karar', null));
        await _openFake(
          t,
          settle: false,
          repo: spy,
          idea: () => read('fikir', _idea),
        );
        expect(find.text(_l.unexpectedError('experiment-load')), findsOne);
        _expectNoForm();
        broken = false;
        await _tap(t, find.text(_l.refresh));
        expect(find.byType(LoadFailure), findsNothing);
        expect(find.byType(DecisionChoices), findsOneWidget);
      });
    }

    final absent = <String, Future<void> Function(WidgetTester)>{
      'fikir': (t) => _openFake(t, idea: () => Stream.value(null)),
      'hipotez': (t) => _openFake(
        t,
        repo: _SpyRepository(null)..hypotheses = () => Stream.value(const []),
      ),
      'deney': (t) => _openFake(
        t,
        repo: _SpyRepository(null)..experiments = () => Stream.value(const []),
      ),
    };
    for (final MapEntry(key: name, value: open) in absent.entries) {
      testWidgets('$name yoksa Yenile, form yok', (t) async {
        await open(t);
        expect(find.byType(StaleNotice), findsOneWidget);
        expect(find.text('Kurucular öder'), findsNothing);
        _expectNoForm();
      });
    }

    testWidgets('karar açılışta varsa uyarı, form yok', (t) async {
      await _openFake(
        t,
        repo: _SpyRepository(null)..decision = () => Stream.value(_decision()),
      );
      expect(find.text(_exists), findsOneWidget);
      expect(find.text('Kurucular öder'), findsOneWidget);
      _expectNoForm();
    });
  });

  group('depo hatası, yazılanlar kalır', () {
    testWidgets('karar zaten verilmiş: uyarı, form yok', (t) async {
      final spy = await _openFake(t);
      spy.onDecide = () => Future.error(
        const ExperimentStateError('e1', ExperimentConflict.decided),
      );
      await _fillPivot(t);
      await _tap(t, _submit);
      expect(find.text(_exists), findsOneWidget);
      _expectNoForm();
    });

    testWidgets('kapı: uyarı çıkar, seçenekler güncel saatle hesaplanır', (
      t,
    ) async {
      final clock = FixedClock(_now);
      final spy = await _openFake(t, clock: clock);
      spy.onDecide = () {
        clock.advance(const Duration(days: -1));
        return Future.error(const DecisionGateError('e1', Decision.pivot));
      };
      await _fillPivot(t);
      await _tap(t, _submit);
      expect(find.text(_notAllowed), findsOneWidget);
      expect(_choices(t).options.open, isEmpty);
      expect(_choices(t).selected, isNull);
      expect(_text(t, _rationale), 'Fiyat yanlış.');

      clock.advance(const Duration(days: 1));
      await _type(t, _rationale, 'Fiyat yanlış!');
      expect(find.text(_notAllowed), findsNothing);
      await _tap(t, _box(Decision.pivot));
      _expectPivotKept(t, rationale: 'Fiyat yanlış!');
    });

    testWidgets('bayat fikir: Yenile', (t) async {
      final spy = await _openFake(t);
      spy.onDecide = () =>
          Future.error(const HypothesisStateError('i1', IdeaStatus.parked));
      await _fillPivot(t);
      await _tap(t, _submit);
      expect(find.byType(StaleNotice), findsOneWidget);
      _expectPivotKept(t);
      expect(_enabled(t), isTrue);
    });

    for (final (name, error) in [
      ('beklenmeyen', StateError('disk') as Object),
      ('yeri olmayan alan', const ValidationError(IdeaField.title)),
    ]) {
      testWidgets('$name: kod görünür, Yenile kaldırır', (t) async {
        final spy = await _openFake(t);
        spy.onDecide = () => Future.error(error);
        await _fillPivot(t);
        await _tap(t, _submit);
        expect(find.text(_l.unexpectedError('experiment-decide')), findsOne);
        _expectPivotKept(t);
        await _tap(t, find.text(_l.refresh));
        expect(find.byType(LoadFailure), findsNothing);
        _expectPivotKept(t);
        expect(_enabled(t), isTrue);
      });
    }

    for (final (name, rationale, statement, wrong, message) in [
      ('gerekçe', 'Fiyat\u0001', 'Ajanslar öder', 'Gerekçe', _rationaleError),
      ('hipotez', 'Fiyat', 'Ajans\u0001lar', 'Hipotez', _statementError),
    ]) {
      testWidgets('$name alan hatası alanın altında, görünür yerde', (t) async {
        final spy = await _openFake(t, tall: false);
        spy.onDecide = () => Future.error(
          ValidationError(
            wrong == 'Gerekçe' ? IdeaField.rationale : IdeaField.statement,
          ),
        );
        await _fillPivot(t, rationale: rationale, statement: statement);
        // Alan görünür yerden çıkar.
        await t.drag(
          find.byType(SingleChildScrollView),
          Offset(0, wrong == 'Gerekçe' ? -3000 : 3000),
        );
        await t.pumpAndSettle();
        await t.tap(_submit);
        await t.pumpAndSettle();
        expect(_error(t, _field(wrong)), message);
        expect(_error(t, wrong == 'Gerekçe' ? _statement : _rationale), isNull);
        expect(find.text(message).hitTestable(), findsOneWidget);
        _expectPivotKept(t, rationale: rationale, statement: statement);
        await _type(t, _field(wrong), 'Düzeldi');
        expect(_error(t, _field(wrong)), isNull);
      });
    }
  });

  group('kayıt sürerken', () {
    Future<(_SpyRepository, Completer<ExperimentDecision>)> start(
      WidgetTester t, {
      int taps = 1,
      Stream<ExperimentDecision?> Function()? stream,
    }) async {
      final gate = Completer<ExperimentDecision>();
      final spy = _SpyRepository(null)..onDecide = () => gate.future;
      if (stream != null) spy.decision = stream;
      await _openFake(t, repo: spy);
      await _tap(t, _box(Decision.stop));
      await _type(t, _rationale, 'Yeter');
      for (var i = 0; i < taps; i++) {
        await t.tap(_submit);
      }
      await t.pump();
      return (spy, gate);
    }

    testWidgets('çift dokunma tek çağrı, düğme pasif', (t) async {
      final (spy, gate) = await start(t, taps: 2);
      expect(spy.calls, hasLength(1));
      expect(_enabled(t), isFalse);
      gate.complete(_decision());
      await t.pumpAndSettle();
      expect(spy.calls, hasLength(1));
      expect(_screen, findsNothing);
      expectBelowIntact(t);
    });

    testWidgets('karar akışı kaydı erken yayımlarsa uyarı hiçbir karede '
        'görünmez, ekran kapanır', (t) async {
      final stream = StreamController<ExperimentDecision?>()..add(null);
      addTearDown(stream.close);
      final (_, gate) = await start(t, stream: () => stream.stream);
      stream.add(_decision());
      for (var i = 0; i < 5; i++) {
        await t.pump(const Duration(milliseconds: 16));
        expect(find.text(_exists), findsNothing);
        expect(find.byType(DecisionChoices), findsOneWidget);
      }
      gate.complete(_decision());
      var frames = 0;
      do {
        await t.pump(const Duration(milliseconds: 16));
        expect(find.text(_exists), findsNothing);
        frames++;
      } while (_screen.evaluate().isNotEmpty && frames < 100);
      expect(frames, greaterThan(2));
      expect(_screen, findsNothing);
      expectBelowIntact(t);
    });

    testWidgets('üstüne başka ekran açılırsa o kapanmaz; dönünce karar '
        'verilmiş görünür', (t) async {
      final stream = StreamController<ExperimentDecision?>()..add(null);
      addTearDown(stream.close);
      final (_, gate) = await start(t, stream: () => stream.stream);
      final navigator = Navigator.of(t.element(_screen));
      unawaited(
        navigator.push(
          MaterialPageRoute<void>(
            builder: (_) => const Scaffold(body: Text('üstteki')),
          ),
        ),
      );
      await t.pumpAndSettle();
      stream.add(_decision());
      gate.complete(_decision());
      await t.pumpAndSettle();
      expect(find.text('üstteki'), findsOneWidget);
      navigator.pop();
      await t.pumpAndSettle();
      expect(find.text(_exists), findsOneWidget);
      _expectNoForm();
    });

    final finishes = <String, void Function(Completer<ExperimentDecision>)>{
      'başarı': (g) => g.complete(_decision()),
      'bulunamadı': (g) => g.completeError(const NotFoundError('e1')),
      'zaten verilmiş': (g) => g.completeError(
        const ExperimentStateError('e1', ExperimentConflict.decided),
      ),
      'alan hatası': (g) =>
          g.completeError(const ValidationError(IdeaField.rationale)),
      'beklenmeyen hata': (g) => g.completeError(StateError('disk')),
    };
    for (final MapEntry(key: name, value: finish) in finishes.entries) {
      for (final (how, close) in [
        ('kapanış animasyonunda', closeMidAnimation),
        ('söküldükten sonra', closeFully),
      ]) {
        testWidgets('$name, ekran $how: alttaki ekran kapanmaz', (t) async {
          final (_, gate) = await start(t);
          await close(t, ExperimentDecisionScreen);
          finish(gate);
          await t.pumpAndSettle();
          expect(_screen, findsNothing);
          expectBelowIntact(t);
        });
      }
    }
  });

  testWidgets('320 genişlik ve metin 2.0: en uzun metinlerde ve her uyarıda '
      'taşma yok', (t) async {
    t.view.physicalSize = const Size(640, 1136);
    t.view.devicePixelRatio = 2;
    addTearDown(t.view.reset);
    t.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    final hypothesis = 'W' * hypothesisStatementMaxLength;
    final spy = _SpyRepository(null)
      ..hypothesis = _hypothesis(statement: hypothesis)
      ..experiment = _experiment(
        metric: 'M' * experimentMetricMaxLength,
        unit: 'W' * experimentUnitMaxLength,
        ref: 'k' * experimentResultRefMaxLength,
      );
    await _openFake(t, repo: spy, tall: false);

    void expectWhole(String text) {
      expect(t.takeException(), isNull, reason: text);
      final f = find.text(text);
      expect(f, findsOneWidget, reason: text);
      expect(t.getRect(f).right, lessThanOrEqualTo(320), reason: text);
      final p = t.renderObject<RenderParagraph>(
        find.descendant(of: f, matching: find.byType(RichText)),
      );
      expect(p.didExceedMaxLines, isFalse, reason: text);
    }

    expectWhole(hypothesis);
    await _fillPivot(
      t,
      rationale: 'Ş' * decisionRationaleMaxLength,
      statement: 'Ğ' * hypothesisStatementMaxLength,
    );
    expectWhole('Yeni hipotez');
    expectWhole(_scope);
    expectWhole(_immutable);
    for (final (error, text) in [
      (const ValidationError(IdeaField.rationale), _rationaleError),
      (const ValidationError(IdeaField.statement), _statementError),
      (const DecisionGateError('e1', Decision.pivot), _notAllowed),
      (StateError('disk'), _l.unexpectedError('experiment-decide')),
      (const ExperimentStateError('e1', ExperimentConflict.decided), _exists),
    ]) {
      spy.onDecide = () => Future.error(error);
      await t.tap(_submit);
      await t.pumpAndSettle();
      expectWhole(text);
    }
  });

  group('"Devam" ve kanıt', () {
    testWidgets('gerçek depo: iki kanıttan ikincisi seçilir, karar onunla '
        'yazılır, fikir değişmez', (t) async {
      final (h, spy, e) = await _openReal(t, result: 12.5);
      final ids = <String>[];
      for (final (claim, strength) in [
        ('Güçlü iddia', Strength.strong),
        ('Orta iddia', Strength.medium),
      ]) {
        final added = await h.evidence.addManual(
          ideaId: 'i1',
          polarity: Polarity.supports,
          strength: strength,
          claim: claim,
          sourceRef: 'Görüşme notu',
          observedAt: DateTime.utc(2026, 12, 20),
        );
        ids.add(added.id);
      }
      await t.pumpAndSettle();
      await _tap(t, _box(Decision.go));
      expect([for (final e in _pickerOf(t).evidence) e.id], ids);
      expect(_pickerOf(t).selectedId, isNull);
      await _type(t, _rationale, 'Sonuç çok iyi.');
      expect(_enabled(t), isFalse);
      await _tap(t, _claim('Orta iddia'));
      expect(_pickerOf(t).selectedId, ids.last);
      await _tap(t, _submit);

      expect(_screen, findsNothing);
      expect(find.byType(ExperimentScreen), findsOneWidget);
      expect(find.text('Sonuç çok iyi.'), findsOneWidget);
      expect(spy.calls.single.evidenceId, ids.last);
      final saved = (await t.runAsync(
        () => h.experiments.watchDecision(e.id).first,
      ))!;
      expect(saved.decision, Decision.go);
      expect(saved.evidenceId, ids.last);
      final idea = (await t.runAsync(
        () => h.db.customSelect('SELECT status FROM ideas').getSingle(),
      ))!;
      expect(idea.read<String>('status'), IdeaStatus.go.dbValue);

      final router = ProviderScope.containerOf(
        t.element(find.byType(ExperimentScreen)),
      ).read(routerProvider);
      unawaited(router.push('/fikir/i1'));
      await t.pumpAndSettle();
      expect(find.textContaining('Deney kararı: Devam'), findsOneWidget);
      await h.dispose(t);
    });

    testWidgets('gerçek depo: kanıt yokken bu ekrandan eklenir, "Devam" '
        'açılır, hiçbir şey kendiliğinden seçilmez', (t) async {
      final (h, spy, _) = await _openReal(t, result: 12.5);
      await _type(t, _rationale, 'Sonuç çok iyi.');
      expect(_choices(t).options.open, isNot(contains(Decision.go)));
      await _tap(t, _addEvidence);
      expect(find.byType(EvidenceSheet), findsOneWidget);
      await _type(
        t,
        find.byKey(const ValueKey('evidence-claim')),
        'Üç kurucu ödedi',
      );
      await _type(
        t,
        find.byKey(const ValueKey('evidence-source')),
        'Görüşme notu',
      );
      await _tap(t, find.text(_l.evidenceSubmit));

      expect(find.byType(EvidenceSheet), findsNothing);
      expect(_choices(t).options.open, contains(Decision.go));
      expect(_choices(t).selected, isNull);
      expect(_text(t, _rationale), 'Sonuç çok iyi.');
      expect(_enabled(t), isFalse);
      await _tap(t, _box(Decision.go));
      expect(_pickerOf(t).selectedId, isNull);
      expect(_enabled(t), isFalse);
      await _tap(t, _claim('Üç kurucu ödedi'));
      await _tap(t, _submit);
      expect(_screen, findsNothing);
      expect(spy.calls.single.decision, Decision.go);
      expect(spy.calls.single.evidenceId, isNotNull);
      await h.dispose(t);
    });

    testWidgets('seçici karar kutuları ile gerekçe arasında ve yalnız '
        '"Devam" seçiliyken', (t) async {
      await _openFake(t, evidence: () => Stream.value([_evidence('k1')]));
      expect(_picker, findsNothing);
      await _tap(t, _box(Decision.go));
      expect(
        t.getTopLeft(_picker).dy,
        greaterThan(t.getBottomLeft(find.byType(DecisionChoices)).dy),
      );
      expect(
        t.getBottomLeft(_picker).dy,
        lessThan(t.getTopLeft(_rationale).dy),
      );
      await _tap(t, _box(Decision.stop));
      expect(_picker, findsNothing);
    });

    testWidgets('kanıt seçilmeden düğme pasif; gerekçe onu açmaz', (t) async {
      final spy = await _openFake(
        t,
        evidence: () => Stream.value([_evidence('k1')]),
      );
      await _tap(t, _box(Decision.go));
      await _type(t, _rationale, 'Sonuç çok iyi.');
      expect(_enabled(t), isFalse);
      await _tap(t, _submit);
      expect(spy.calls, isEmpty);
      await _tap(t, _claim('İddia k1'));
      expect(_enabled(t), isTrue);
    });

    testWidgets('kanıt seçilip "Bırak"a geçilince kanıt gönderilmez; seçim '
        'silinmez', (t) async {
      final spy = await _openFake(
        t,
        evidence: () => Stream.value([_evidence('k1')]),
      );
      spy.onDecide = () => Future.error(StateError('disk'));
      await _tap(t, _box(Decision.go));
      await _tap(t, _claim('İddia k1'));
      await _type(t, _rationale, 'Yeter');
      await _tap(t, _box(Decision.stop));
      await _tap(t, _submit);
      expect(spy.calls.single.decision, Decision.stop);
      expect(spy.calls.single.evidenceId, isNull);
      await _tap(t, _box(Decision.go));
      expect(_pickerOf(t).selectedId, 'k1');
      await _tap(t, _submit);
      expect(spy.calls.last.evidenceId, 'k1');
    });

    testWidgets('dosyadan gelen, zayıf ve çelişen kanıt listelenmez; yalnız '
        'onlar varken "Devam" kapalı', (t) async {
      final stream = StreamController<List<Evidence>>();
      addTearDown(stream.close);
      final unfit = [
        _evidence('k1', kind: EvidenceKind.brief, strength: Strength.strong),
        _evidence('k2', strength: Strength.weak),
        _evidence('k3', polarity: Polarity.contradicts),
      ];
      stream.add(unfit);
      await _openFake(t, evidence: () => stream.stream);
      expect(_choices(t).options.closed[Decision.go], DecisionBlock.noEvidence);
      expect(_pickerOf(t).evidence, isEmpty);
      expect(_pickerOf(t).pendingAt, isNull);
      expect(_addEvidence, findsOneWidget);

      stream.add([...unfit, _evidence('k4')]);
      await t.pumpAndSettle();
      await _tap(t, _box(Decision.go));
      expect([for (final e in _pickerOf(t).evidence) e.id], ['k4']);
    });

    for (final (name, experiment) in [
      ('sonuçsuz', _experiment(result: null)),
      ('sentetik', _experiment(source: ResultSource.synthetic)),
      ('eşik altı', _experiment(result: 5)),
    ]) {
      testWidgets('$name deneyde uygun kanıt "Devam"ı açmaz, seçici yok', (
        t,
      ) async {
        final spy = await _openFake(
          t,
          repo: _SpyRepository(null)..experiment = experiment,
          evidence: () => Stream.value([_evidence('k1')]),
        );
        await _type(t, _rationale, 'Sonuç çok iyi.');
        await _tap(t, _box(Decision.go));
        expect(_choices(t).options.open, isNot(contains(Decision.go)));
        expect(_choices(t).selected, isNull);
        expect(_picker, findsNothing);
        expect(_enabled(t), isFalse);
        await _tap(t, _submit);
        expect(spy.calls, isEmpty);
      });
    }

    testWidgets('gözlemi sonraki UTC gününde olan kanıt bekler, gün dönünce '
        'listelenir', (t) async {
      final clock = FixedClock(DateTime.utc(2026, 12, 28, 22));
      final nextDay = DateTime.utc(2026, 12, 29);
      final text = _l.experimentDecisionEvidencePending(clockTime(nextDay));
      await _openFake(
        t,
        clock: clock,
        evidence: () => Stream.value([
          _evidence('k1', observedAt: nextDay),
          // Daha sonraki günün kanıtı bekleyen sayılmaz.
          _evidence('k2', observedAt: DateTime.utc(2026, 12, 31)),
        ]),
      );
      expect(_pickerOf(t).pendingAt, nextDay);
      expect(find.text(text), findsOneWidget);
      expect(_claim('İddia k1'), findsNothing);
      expect(_choices(t).options.open, isNot(contains(Decision.go)));

      await _advance(t, clock, const Duration(hours: 2));
      expect(_choices(t).options.open, contains(Decision.go));
      await _tap(t, _box(Decision.go));
      expect([for (final e in _pickerOf(t).evidence) e.id], ['k1']);
      expect(find.text(text), findsNothing);
      expect(_pickerOf(t).pendingAt, isNull);
    });

    testWidgets('seçili kanıt uygun olmaktan çıkınca seçim düşer, dönünce '
        'geri gelmez', (t) async {
      final stream = StreamController<List<Evidence>>()
        ..add([_evidence('k1'), _evidence('k2')]);
      addTearDown(stream.close);
      await _openFake(t, evidence: () => stream.stream);
      await _tap(t, _box(Decision.go));
      await _tap(t, _claim('İddia k1'));
      await _type(t, _rationale, 'Sonuç çok iyi.');
      expect(_enabled(t), isTrue);
      for (final list in [
        [_evidence('k2')],
        [_evidence('k1'), _evidence('k2')],
      ]) {
        stream.add(list);
        await t.pumpAndSettle();
        expect(_choices(t).selected, Decision.go);
        expect(_pickerOf(t).selectedId, isNull);
        expect(_enabled(t), isFalse);
      }
      expect(_text(t, _rationale), 'Sonuç çok iyi.');
    });

    testWidgets('kapı hatasında gerekçe ve kanıt kalır; kanıt seçmek uyarıyı '
        'kaldırır', (t) async {
      final spy = await _openFake(
        t,
        evidence: () => Stream.value([_evidence('k1'), _evidence('k2')]),
      );
      spy.onDecide = () =>
          Future.error(const DecisionGateError('e1', Decision.go));
      await _tap(t, _box(Decision.go));
      await _tap(t, _claim('İddia k1'));
      await _type(t, _rationale, 'Sonuç çok iyi.');
      await _tap(t, _submit);
      expect(find.text(_notAllowed), findsOneWidget);
      expect(_text(t, _rationale), 'Sonuç çok iyi.');
      expect(_pickerOf(t).selectedId, 'k1');
      await _tap(t, _claim('İddia k2'));
      expect(find.text(_notAllowed), findsNothing);
      expect(_pickerOf(t).selectedId, 'k2');
    });

    testWidgets('kayıt sürerken "Kanıt ekle" pasif', (t) async {
      final gate = Completer<ExperimentDecision>();
      final spy = await _openFake(t);
      spy.onDecide = () => gate.future;
      expect(t.widget<SecondaryButton>(_addEvidence).onPressed, isNotNull);
      await _tap(t, _box(Decision.stop));
      await _type(t, _rationale, 'Yeter');
      await t.tap(_submit);
      await t.pump();
      expect(t.widget<SecondaryButton>(_addEvidence).onPressed, isNull);
      gate.complete(_decision());
      await t.pumpAndSettle();
      expect(_screen, findsNothing);
    });

    testWidgets('kanıt yüklenirken tek gösterge, form yok', (t) async {
      await _openFake(
        t,
        settle: false,
        evidence: () => StreamController<List<Evidence>>().stream,
      );
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.text('Uygun kanıt yok.'), findsNothing);
      _expectNoForm();
    });

    testWidgets('kanıt okunamazken kod görünür, form yok; "Yenile" açar', (
      t,
    ) async {
      var broken = true;
      await _openFake(
        t,
        settle: false,
        evidence: () => broken
            ? Stream.error(StateError('disk'))
            : Stream.value([_evidence('k1')]),
      );
      expect(find.text(_l.unexpectedError('experiment-load')), findsOne);
      expect(find.text('Uygun kanıt yok.'), findsNothing);
      _expectNoForm();
      broken = false;
      await _tap(t, find.text(_l.refresh));
      expect(find.byType(LoadFailure), findsNothing);
      expect(_choices(t).options.open, contains(Decision.go));
    });

    testWidgets('"Yenile" kanıtı yeniden okur', (t) async {
      var reads = 0;
      final spy = await _openFake(
        t,
        evidence: () {
          reads++;
          return Stream.value([_evidence('k1')]);
        },
      );
      spy.onDecide = () => Future.error(StateError('disk'));
      await _tap(t, _box(Decision.stop));
      await _type(t, _rationale, 'Yeter');
      await _tap(t, _submit);
      expect(reads, 1);
      await _tap(t, find.text(_l.refresh));
      expect(reads, 2);
    });

    for (final (name, evidence) in [
      ('yüklenirken', () => StreamController<List<Evidence>>().stream),
      ('okunamazken', () => Stream<List<Evidence>>.error(StateError('disk'))),
    ]) {
      testWidgets('deney yoksa kanıt $name de "kayıt yok" uyarısı görünür', (
        t,
      ) async {
        await _openFake(
          t,
          settle: false,
          evidence: evidence,
          repo: _SpyRepository(null)
            ..experiments = () => Stream.value(const []),
        );
        expect(find.byType(StaleNotice), findsOneWidget);
        expect(find.byType(LoadFailure), findsNothing);
        expect(find.byType(CircularProgressIndicator), findsNothing);
        _expectNoForm();
      });
    }

    testWidgets('320 genişlik ve metin 2.0: boş, bekleyen ve dolu seçicide '
        'taşma yok', (t) async {
      t.view.physicalSize = const Size(640, 1136);
      t.view.devicePixelRatio = 2;
      addTearDown(t.view.reset);
      t.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
      final clock = FixedClock(DateTime.utc(2026, 12, 28, 22));
      await _openFake(
        t,
        tall: false,
        clock: clock,
        evidence: () => Stream.value([
          _evidence(
            'k1',
            claim: 'W' * evidenceClaimMaxLength,
            sourceRef: 'k' * evidenceSourceRefMaxLength,
            observedAt: DateTime.utc(2026, 12, 29),
          ),
        ]),
      );
      void expectFits() {
        expect(t.takeException(), isNull);
        final texts = find.descendant(
          of: _picker,
          matching: find.byType(RichText),
        );
        expect(texts, findsWidgets);
        for (final e in texts.evaluate()) {
          final box = e.renderObject! as RenderBox;
          final right = box.localToGlobal(Offset(box.size.width, 0)).dx;
          expect(right, lessThanOrEqualTo(320));
        }
      }

      expect(_pickerOf(t).evidence, isEmpty);
      expect(_pickerOf(t).pendingAt, isNotNull);
      expectFits();
      await _advance(t, clock, const Duration(hours: 2));
      await _tap(t, _box(Decision.go));
      expect(_pickerOf(t).evidence, hasLength(1));
      expectFits();
      // Metin ekrandan uzundur: ortasına değil başına dokunulur.
      final claim = _claim('W' * evidenceClaimMaxLength);
      await t.ensureVisible(claim);
      await t.pumpAndSettle();
      await t.tapAt(t.getTopLeft(claim) + const Offset(20, 20));
      await t.pumpAndSettle();
      expect(_pickerOf(t).selectedId, 'k1');
      expectFits();
    });
  });
}

/// Çağrıları tutar; [onDecide] doluysa gerçek deponun yerine onu koşturur.
/// Gerçek depo yoksa akışlar elle verilen kayıtları yayımlar.
class _SpyRepository implements ExperimentRepository {
  _SpyRepository(this._inner);

  final ExperimentRepository? _inner;
  Hypothesis hypothesis = _hypothesis();
  Experiment experiment = _experiment();
  Future<ExperimentDecision> Function()? onDecide;
  late Stream<List<Hypothesis>> Function() hypotheses = () =>
      Stream.value([hypothesis]);
  late Stream<List<Experiment>> Function() experiments = () =>
      Stream.value([experiment]);
  Stream<ExperimentDecision?> Function() decision = () => Stream.value(null);
  final calls = <_Call>[];

  @override
  Future<ExperimentDecision> decide({
    required String experimentId,
    required Decision decision,
    required String rationale,
    String? evidenceId,
    HypothesisKind? pivotKind,
    String? pivotStatement,
  }) {
    calls.add((
      id: experimentId,
      decision: decision,
      rationale: rationale,
      evidenceId: evidenceId,
      pivotKind: pivotKind,
      pivotStatement: pivotStatement,
    ));
    return onDecide?.call() ??
        _inner!.decide(
          experimentId: experimentId,
          decision: decision,
          rationale: rationale,
          evidenceId: evidenceId,
          pivotKind: pivotKind,
          pivotStatement: pivotStatement,
        );
  }

  @override
  Stream<List<Hypothesis>> watchHypotheses(String ideaId) =>
      _inner?.watchHypotheses(ideaId) ?? hypotheses();

  @override
  Stream<List<Experiment>> watchExperiments(String hypothesisId) =>
      _inner?.watchExperiments(hypothesisId) ?? experiments();

  @override
  Stream<ExperimentDecision?> watchDecision(String experimentId) =>
      _inner?.watchDecision(experimentId) ?? decision();

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError(invocation.memberName.toString());
}
