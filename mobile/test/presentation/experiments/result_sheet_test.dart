import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:founder_os/app/router.dart';
import 'package:founder_os/domain/experiments/decision.dart';
import 'package:founder_os/domain/experiments/experiment.dart';
import 'package:founder_os/domain/experiments/experiment_repository.dart';
import 'package:founder_os/domain/ideas/idea_errors.dart';
import 'package:founder_os/domain/ideas/idea_status.dart';
import 'package:founder_os/l10n/app_localizations.dart';
import 'package:founder_os/presentation/common/action_bar.dart';
import 'package:founder_os/presentation/common/app_buttons.dart';
import 'package:founder_os/presentation/common/choice_boxes.dart';
import 'package:founder_os/presentation/common/load_failure.dart';
import 'package:founder_os/presentation/common/stale_notice.dart';
import 'package:founder_os/presentation/experiments/experiment_providers.dart';
import 'package:founder_os/presentation/experiments/experiment_screen.dart';
import 'package:founder_os/presentation/experiments/experiment_text.dart';
import 'package:founder_os/presentation/experiments/result_sheet.dart';
import 'package:founder_os/presentation/ideas/ideas_screen.dart';

import '../../support/app_harness.dart';
import '../../support/late_close_harness.dart';
import '../../support/router_location.dart';

final _now = DateTime.utc(2026, 12, 28, 12);
final _l = lookupAppLocalizations(const Locale('tr'));

const _numberError =
    'Geçerli bir sayı yaz; ondalık için virgül kullan, nokta kullanma.';
const _refError = 'Kaynak 1–500 karakter olmalı; denetim karakteri içeremez.';
const _refRequired = 'Gerçek sonuç için kaynak yaz.';
const _exists = 'Bu deneyin sonucu zaten yazılmış.';
const _clockError = 'Telefonun saati deneyin kaydından geri. Saati düzelt.';

/// Aile emojisi: bir görünen karakter, yedi kod noktası.
const _family = '\u{1F468}\u200D\u{1F469}\u200D\u{1F467}\u200D\u{1F466}';

final _value = find.byKey(const ValueKey('result-value'));
final _ref = find.byKey(const ValueKey('result-ref'));

Finder _inSheet(Finder f) =>
    find.descendant(of: find.byType(ResultSheet), matching: f);

final Finder _submit = _inSheet(find.byType(PrimaryButton));

final Finder _cancel = find.ancestor(
  of: _inSheet(find.text(_l.cancel)),
  matching: find.byType(TextButton),
);

Finder _source(ResultSource s) => find.descendant(
  of: find.byType(ChoiceBoxes<ResultSource>),
  matching: find.text(resultSourceText(_l, s)),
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

InputDecoration _decoration(WidgetTester t, Finder f) =>
    t.widget<TextField>(f).decoration!;

String _text(WidgetTester t, Finder f) =>
    t.widget<TextField>(f).controller!.text;

ResultSource? _selected(WidgetTester t) => t
    .widget<ChoiceBoxes<ResultSource>>(find.byType(ChoiceBoxes<ResultSource>))
    .selected;

bool _enabled(WidgetTester t) =>
    t.widget<PrimaryButton>(_submit).onPressed != null;

Future<void> _fill(
  WidgetTester t, {
  String value = '12,5',
  ResultSource source = ResultSource.real,
  String ref = 'Görüşme 3',
}) async {
  await _type(t, _value, value);
  await _tap(t, _source(source));
  await _type(t, _ref, ref);
}

void _expectKept(
  WidgetTester t, {
  String value = '12,5',
  ResultSource source = ResultSource.real,
  String ref = 'Görüşme 3',
}) {
  expect(_text(t, _value), value);
  expect(_selected(t), source);
  expect(_text(t, _ref), ref);
}

/// GO fikrin deney ekranını gerçek depoyla açar; [later] kadar sonra.
Future<(AppHarness, _SpyRepository, String)> _openScreen(
  WidgetTester t, {
  Duration later = Duration.zero,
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
    return h.experiments.addExperiment(
      hypothesisId: hypothesis.id,
      method: 'On kurucuyla görüş',
      metric: 'Ödeme sözü',
      unit: 'kişi',
      direction: Direction.higherIsBetter,
      successValue: 10,
      stopValue: 2.5,
      deadline: DateTime.utc(2026, 12, 30),
    );
  }))!;
  h.clock.advance(later);
  final spy = _SpyRepository(h.experiments);
  await h.pump(t, experimentRepo: spy);
  unawaited(
    ProviderScope.containerOf(t.element(find.byType(IdeasScreen)))
        .read(routerProvider)
        .push('/fikir/i1/deney/${experiment.hypothesisId}/${experiment.id}'),
  );
  await t.pumpAndSettle();
  return (h, spy, experiment.hypothesisId);
}

/// Ekrandaki düğmeyle sayfayı da açar.
Future<(AppHarness, _SpyRepository, String)> _open(
  WidgetTester t, {
  Duration later = Duration.zero,
}) async {
  final opened = await _openScreen(t, later: later);
  await _tap(t, find.text('Sonucu yaz'));
  expect(find.byType(ResultSheet), findsOneWidget);
  return opened;
}

Future<Experiment> _saved(
  WidgetTester t,
  AppHarness h,
  String hypothesisId,
) async => (await t.runAsync(
  () => h.experiments.watchExperiments(hypothesisId).first,
))!.single;

Future<int> _resultEvents(WidgetTester t, AppHarness h) async =>
    (await t.runAsync(() => h.db.select(h.db.events).get()))!
        .where((e) => e.type == 'experiment.result_recorded')
        .length;

Future<void> _expectNothingSaved(
  WidgetTester t,
  AppHarness h,
  String hypothesisId,
) async {
  expect((await _saved(t, h, hypothesisId)).hasResult, isFalse);
  expect(await _resultEvents(t, h), 0);
}

Experiment _experiment({String unit = 'kişi'}) => Experiment(
  id: 'e1',
  hypothesisId: 'h1',
  method: 'On kurucuyla görüş',
  metric: 'Ödeme sözü',
  unit: unit,
  direction: Direction.higherIsBetter,
  successValue: 10,
  stopValue: 2.5,
  deadline: DateTime.utc(2026, 12, 30),
  createdAt: _now,
);

/// Küçük uygulamada, alttaki ekranın üstünde sayfayı sahte depoyla açar.
Future<_SpyRepository> _openBelow(
  WidgetTester t, {
  String unit = 'kişi',
}) async {
  final spy = _SpyRepository(null);
  await pumpBelowScreen(
    t,
    overrides: [experimentRepositoryProvider.overrideWithValue(spy)],
  );
  unawaited(showResultSheet(belowContext(t), _experiment(unit: unit)));
  await t.pumpAndSettle();
  return spy;
}

void main() {
  testWidgets('metinler sırayla görünür; tür seçilmemiş gelir, düğme pasif', (
    t,
  ) async {
    final (h, spy, id) = await _open(t);
    final order = [
      for (final text in [
        'Sonucu yaz',
        'Değer',
        'kişi',
        'Sonuç nereden?',
        'Gerçek',
        'Sentetik',
        'Bilinmiyor',
        'Gerçek, senin beyanındır; uygulama doğrulamaz.',
        'Kaynak',
        'Sonuç bir kez yazılır, değişmez.',
        'Sonucu kaydet',
      ])
        t.getTopLeft(_inSheet(find.text(text))).dy,
    ];
    expect(order, [...order]..sort());
    expect(order.toSet(), hasLength(order.length));
    expect(t.widget<TextField>(_value).keyboardType, TextInputType.text);
    expect(t.widget<TextField>(_ref).maxLength, experimentResultRefMaxLength);
    expect(_decoration(t, _ref).hintText, 'Adres ya da not');
    expect(_decoration(t, _ref).errorText, isNull);
    expect(_selected(t), isNull);
    expect(_enabled(t), isFalse);

    await _fill(t);
    await _tap(t, _cancel);
    expect(find.byType(ResultSheet), findsNothing);
    expect(find.byType(ExperimentScreen), findsOneWidget);
    expect(find.byType(IssueActionBar), findsOneWidget);
    expect(spy.calls, isEmpty);
    await _expectNothingSaved(t, h, id);
    await h.dispose(t);
  });

  for (final (source, later, value, ref, saved, lines) in [
    (
      ResultSource.real,
      Duration.zero,
      ' 12,5 ',
      '  Görüşme 3 ',
      (12.5, 'Görüşme 3'),
      ['Başarılı', 'Sonuç: 12,5 kişi', 'Kaynak: Gerçek · Görüşme 3'],
    ),
    (
      ResultSource.real,
      const Duration(days: 5),
      '-3',
      'Görüşme 3',
      (-3.0, 'Görüşme 3'),
      ['Başarısız', 'Sonuç: -3 kişi', 'Kaynak: Gerçek · Görüşme 3'],
    ),
    (
      ResultSource.synthetic,
      Duration.zero,
      '10',
      '',
      (10.0, null),
      ['Başarılı, gerçek değil', 'Sonuç: 10 kişi', 'Kaynak: Sentetik'],
    ),
    (
      ResultSource.synthetic,
      Duration.zero,
      '5',
      'Deneme verisi',
      (5.0, 'Deneme verisi'),
      ['Belirsiz', 'Sonuç: 5 kişi', 'Kaynak: Sentetik · Deneme verisi'],
    ),
    (
      ResultSource.unknown,
      Duration.zero,
      '5',
      ' \n ',
      (5.0, null),
      ['Belirsiz', 'Sonuç: 5 kişi', 'Kaynak: Bilinmiyor'],
    ),
  ]) {
    testWidgets('kayıt: ${source.json}, ${later.inDays} gün sonra, "$value"; '
        'ekran yenilenir, çubukta yalnız "Karar ver" kalır, fikir değişmez', (
      t,
    ) async {
      final (h, spy, id) = await _open(t, later: later);
      expect(
        find.text(later == Duration.zero ? 'Sürüyor' : 'Süresi geçti'),
        findsOneWidget,
      );
      await _fill(t, value: value, source: source, ref: ref);
      expect(_enabled(t), isTrue);
      await _tap(t, _submit);

      expect(find.byType(ResultSheet), findsNothing);
      expect(find.byType(ExperimentScreen), findsOneWidget);
      final bar = find.byType(IssueActionBar);
      expect(
        find.descendant(of: bar, matching: find.text('Karar ver')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: bar, matching: find.byType(PrimaryButton)),
        findsNothing,
      );
      for (final line in lines) {
        expect(find.text(line), findsOneWidget, reason: line);
      }
      // Boş kaynak depoya null gider, boş metin değil.
      expect(spy.calls.single, (
        saved.$1,
        source,
        ref.trim().isEmpty ? null : ref,
      ));
      final stored = await _saved(t, h, id);
      expect((stored.resultValue, stored.resultRef), saved);
      expect(stored.resultSource, source);
      expect(await _resultEvents(t, h), 1);
      final idea = (await t.runAsync(
        () => h.db.customSelect('SELECT status FROM ideas').getSingle(),
      ))!;
      expect(idea.read<String>('status'), IdeaStatus.go.dbValue);
      await h.dispose(t);
    });
  }

  testWidgets(
    'tür değişince etiket, uyarı ve düğme değişir; yazılan silinmez',
    (t) async {
      final spy = await _openBelow(t);
      void expectRef(String label, String? error, {required bool enabled}) {
        expect(_decoration(t, _ref).labelText, label);
        expect(_decoration(t, _ref).errorText, error);
        expect(_enabled(t), enabled);
      }

      await _type(t, _value, '12,5');
      expectRef('Kaynak', null, enabled: false);
      await _tap(t, _source(ResultSource.real));
      expectRef('Kaynak', _refRequired, enabled: false);
      await _tap(t, _submit);
      await _type(t, _ref, '   ');
      expectRef('Kaynak', _refRequired, enabled: false);
      await _tap(t, _submit);
      expect(spy.calls, isEmpty);

      for (final source in [ResultSource.synthetic, ResultSource.unknown]) {
        await _tap(t, _source(source));
        expectRef('Kaynak (isteğe bağlı)', null, enabled: true);
      }
      await _type(t, _ref, 'Not');
      await _tap(t, _source(ResultSource.real));
      expectRef('Kaynak', null, enabled: true);
      _expectKept(t, ref: 'Not');

      for (final empty in ['', '  ']) {
        await _type(t, _value, empty);
        expectRef('Kaynak', null, enabled: false);
      }
    },
  );

  for (final text in ['1.000', '12.5', 'abc', '1000000000000001']) {
    testWidgets('sayı hatası: "$text", depo çağrılmaz', (t) async {
      final spy = await _openBelow(t);
      await _fill(t, value: text);
      await _tap(t, _submit);
      expect(_decoration(t, _value).errorText, _numberError);
      expect(_decoration(t, _ref).errorText, isNull);
      expect(spy.calls, isEmpty);
      _expectKept(t, value: text);

      await _type(t, _value, '5');
      expect(_decoration(t, _value).errorText, isNull);
      expect(_decoration(t, _value).helperText, 'kişi');
      expect(_enabled(t), isTrue);
    });
  }

  testWidgets('500 karakterlik kaynak yazılır', (t) async {
    final (h, _, id) = await _open(t);
    final ref = 'ş' * 500;
    await _fill(t, ref: ref);
    await _tap(t, _submit);
    expect(find.byType(ResultSheet), findsNothing);
    expect((await _saved(t, h, id)).resultRef, ref);
    await h.dispose(t);
  });

  for (final (name, ref) in [
    ('kod noktası sınırını aşan emoji', _family * 72),
    ('denetim karakteri', 'Görüş\u0001me'),
  ]) {
    testWidgets('kaynak hatası: $name; kayıt yok', (t) async {
      final (h, _, id) = await _open(t);
      await _fill(t, ref: ref);
      // Alan metni kesmez: sınırı görünen karakterle sayar.
      expect(_text(t, _ref), ref);
      await _tap(t, _submit);
      expect(_decoration(t, _ref).errorText, _refError);
      expect(_decoration(t, _value).errorText, isNull);
      _expectKept(t, ref: ref);
      await _expectNothingSaved(t, h, id);

      await _type(t, _ref, 'Görüşme 3');
      expect(_decoration(t, _ref).errorText, isNull);
      await _tap(t, _submit);
      expect((await _saved(t, h, id)).hasResult, isTrue);
      await h.dispose(t);
    });
  }

  testWidgets('deponun değer hatası "Değer"in altında', (t) async {
    final spy = await _openBelow(t);
    spy.onRecord = () =>
        Future.error(const ValidationError(IdeaField.resultValue));
    await _fill(t);
    await _tap(t, _submit);
    expect(_decoration(t, _value).errorText, _numberError);
    expect(_decoration(t, _ref).errorText, isNull);
    _expectKept(t);
    expect(_enabled(t), isTrue);
  });

  testWidgets('saat deneyin kaydından geri: hata düğmenin üstünde, kayıt yok; '
      'saat düzelince kaydedilir', (t) async {
    final (h, _, id) = await _open(t, later: const Duration(hours: -1));
    await _fill(t);
    await _tap(t, _submit);
    final error = _inSheet(find.text(_clockError));
    expect(error, findsOneWidget);
    expect(t.getRect(error).bottom, lessThan(t.getRect(_submit).top));
    expect(
      t.getRect(error).top,
      greaterThan(
        t.getRect(_inSheet(find.text(_l.experimentResultImmutable))).top,
      ),
    );
    _expectKept(t);
    expect(_enabled(t), isTrue);
    await _expectNothingSaved(t, h, id);

    h.clock.advance(const Duration(hours: 2));
    await _tap(t, _submit);
    expect(find.byType(ResultSheet), findsNothing);
    expect((await _saved(t, h, id)).resultValue, 12.5);
    await h.dispose(t);
  });

  testWidgets('sonuç başka yerde yazılmış: uyarı kalır, kaydet pasif, ilk '
      'sonuç değişmez', (t) async {
    final (h, spy, id) = await _open(t);
    await _fill(t);
    final experiment = await _saved(t, h, id);
    await t.runAsync(
      () => h.experiments.recordResult(
        experimentId: experiment.id,
        value: 3,
        source: ResultSource.unknown,
      ),
    );
    await _tap(t, _submit);
    expect(_inSheet(find.text(_exists)), findsOneWidget);
    expect(find.byType(LoadFailure), findsNothing);
    _expectKept(t);
    expect(_enabled(t), isFalse);

    // Girişler değişse de düğme açılmaz.
    await _fill(t, value: '7', source: ResultSource.synthetic, ref: 'Not');
    expect(_inSheet(find.text(_exists)), findsOneWidget);
    expect(_enabled(t), isFalse);
    expect(spy.calls, hasLength(1));

    await _tap(t, _cancel);
    expect(find.byType(ResultSheet), findsNothing);
    expect(find.text('Sonuç: 3 kişi'), findsOneWidget);
    expect((await _saved(t, h, id)).resultValue, 3);
    expect(await _resultEvents(t, h), 1);
    await h.dispose(t);
  });

  testWidgets('sayfa açıkken GO\'dan çıkan fikir: Yenile, kayıt yok', (
    t,
  ) async {
    final (h, _, id) = await _open(t);
    await _fill(t);
    await h.db.customStatement(
      "UPDATE ideas SET status = 'pool', decided_at = NULL",
    );
    await _tap(t, _submit);
    expect(_inSheet(find.byType(StaleNotice)), findsOneWidget);
    await _expectNothingSaved(t, h, id);

    await _tap(t, _inSheet(find.text(_l.refresh)));
    expect(find.byType(StaleNotice), findsNothing);
    _expectKept(t);
    expect(_enabled(t), isTrue);
    await h.dispose(t);
  });

  testWidgets('olmayan deney: sayfa kapanır, /fikirler açılır', (t) async {
    final (h, spy, id) = await _open(t);
    spy.onRecord = () => Future.error(const NotFoundError('e1'));
    await _fill(t);
    await _tap(t, _submit);
    expect(find.byType(ResultSheet), findsNothing);
    expect(find.byType(ExperimentScreen), findsNothing);
    expect(routerLocation(t), '/fikirler');
    await _expectNothingSaved(t, h, id);
    await h.dispose(t);
  });

  for (final (name, error) in [
    ('depo hatası', StateError('disk')),
    ('sayfada yeri olmayan alan', const ValidationError(IdeaField.title)),
  ]) {
    testWidgets('beklenmeyen hata, $name: kod görünür, bildirim kaldırılınca '
        'yeniden kaydedilir', (t) async {
      final (h, spy, id) = await _open(t);
      spy.onRecord = () => Future.error(error);
      await _fill(t);
      await _tap(t, _submit);
      expect(_inSheet(find.byType(LoadFailure)), findsOneWidget);
      expect(
        find.text(_l.unexpectedError('experiment-result')),
        findsOneWidget,
      );
      _expectKept(t);

      spy.onRecord = null;
      await _tap(t, _inSheet(find.text(_l.refresh)));
      expect(find.byType(LoadFailure), findsNothing);
      await _tap(t, _submit);
      expect(find.byType(ResultSheet), findsNothing);
      expect((await _saved(t, h, id)).resultValue, 12.5);
      await h.dispose(t);
    });
  }

  testWidgets('320 genişlik ve metin 2.0: 40 karakterlik birim ve hatalar '
      'kısaltılmaz, taşma yok', (t) async {
    t.view.physicalSize = const Size(640, 1136);
    t.view.devicePixelRatio = 2;
    addTearDown(t.view.reset);
    t.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    final unit = 'W' * experimentUnitMaxLength;
    final spy = await _openBelow(t, unit: unit);

    void expectWhole(String text) {
      expect(t.takeException(), isNull, reason: text);
      final f = _inSheet(find.text(text));
      expect(f, findsOneWidget, reason: text);
      expect(t.getRect(f).right, lessThanOrEqualTo(320), reason: text);
      final paragraph = t.renderObject<RenderParagraph>(
        find.descendant(of: f, matching: find.byType(RichText)),
      );
      expect(paragraph.didExceedMaxLines, isFalse, reason: text);
    }

    expectWhole(unit);
    await _fill(t, value: '1.000', ref: '');
    expectWhole(_refRequired);
    await _type(t, _ref, 'https://ornek/${'k' * 400}');
    await _tap(t, _submit);
    expectWhole(_numberError);

    await _type(t, _value, '12,5');
    for (final (error, text) in [
      (const ValidationError(IdeaField.resultRef), _refError),
      (const ValidationError(IdeaField.resultRecordedAt), _clockError),
      (StateError('disk'), _l.unexpectedError('experiment-result')),
      (const ExperimentStateError('e1'), _exists),
    ]) {
      spy.onRecord = () => Future.error(error);
      await _tap(t, _submit);
      expectWhole(text);
    }
  });

  group('kayıt sürerken', () {
    /// Sayfayı doldurur ve kaydı bekleyen hâlde bırakır.
    Future<(_SpyRepository, Completer<Experiment>)> start(
      WidgetTester t, {
      int taps = 1,
    }) async {
      final gate = Completer<Experiment>();
      final spy = await _openBelow(t);
      spy.onRecord = () => gate.future;
      await _fill(t);
      await t.ensureVisible(_submit);
      await t.pumpAndSettle();
      for (var i = 0; i < taps; i++) {
        await t.tap(_submit);
      }
      await t.pump();
      return (spy, gate);
    }

    testWidgets('çift dokunma tek çağrı; Vazgeç ve kaydet pasif', (t) async {
      final (spy, gate) = await start(t, taps: 2);
      expect(spy.calls, hasLength(1));
      expect(_enabled(t), isFalse);
      expect(t.widget<TextButton>(_cancel).onPressed, isNull);

      gate.complete(_experiment());
      await t.pumpAndSettle();
      expect(spy.calls, hasLength(1));
      expectBelowIntact(t);
    });

    final finishes = <String, void Function(Completer<Experiment>)>{
      'başarı': (g) => g.complete(_experiment()),
      'bulunamadı': (g) => g.completeError(const NotFoundError('e1')),
      'zaten yazılmış': (g) =>
          g.completeError(const ExperimentStateError('e1')),
      'alan hatası': (g) =>
          g.completeError(const ValidationError(IdeaField.resultRef)),
      'beklenmeyen hata': (g) => g.completeError(StateError('disk')),
    };
    for (final MapEntry(key: name, value: finish) in finishes.entries) {
      for (final (how, close) in [
        ('kapanış animasyonunda', closeMidAnimation),
        ('söküldükten sonra', closeFully),
      ]) {
        testWidgets('$name, sayfa $how: alttaki ekran kapanmaz', (t) async {
          final (_, gate) = await start(t);
          await close(t, ResultSheet);
          finish(gate);
          await t.pumpAndSettle();
          expectBelowIntact(t);
        });
      }
    }
  });
}

/// Çağrıları tutar; [onRecord] doluysa gerçek deponun yerine onu koşturur.
class _SpyRepository implements ExperimentRepository {
  _SpyRepository(this._inner);

  final ExperimentRepository? _inner;
  Future<Experiment> Function()? onRecord;
  final calls = <(double, ResultSource, String?)>[];

  @override
  Future<Experiment> recordResult({
    required String experimentId,
    required double value,
    required ResultSource source,
    String? ref,
  }) {
    calls.add((value, source, ref));
    return onRecord?.call() ??
        _inner!.recordResult(
          experimentId: experimentId,
          value: value,
          source: source,
          ref: ref,
        );
  }

  @override
  Stream<List<Hypothesis>> watchHypotheses(String ideaId) =>
      _inner!.watchHypotheses(ideaId);

  @override
  Stream<List<Experiment>> watchExperiments(String hypothesisId) =>
      _inner!.watchExperiments(hypothesisId);

  @override
  Stream<ExperimentDecision?> watchDecision(String experimentId) =>
      _inner?.watchDecision(experimentId) ?? Stream.value(null);

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError(invocation.memberName.toString());
}
