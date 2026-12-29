import 'dart:async';

import 'package:drift/drift.dart' show Variable;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:founder_os/app/router.dart';
import 'package:founder_os/domain/experiments/decision.dart';
import 'package:founder_os/domain/experiments/experiment.dart';
import 'package:founder_os/domain/experiments/experiment_repository.dart';
import 'package:founder_os/domain/ideas/idea_status.dart';
import 'package:founder_os/l10n/app_localizations.dart';
import 'package:founder_os/presentation/common/action_bar.dart';
import 'package:founder_os/presentation/common/app_buttons.dart';
import 'package:founder_os/presentation/common/clock_provider.dart';
import 'package:founder_os/presentation/common/load_failure.dart';
import 'package:founder_os/presentation/common/screen_header.dart';
import 'package:founder_os/presentation/common/stale_notice.dart';
import 'package:founder_os/presentation/common/status_tag.dart';
import 'package:founder_os/presentation/experiments/decision_choices.dart';
import 'package:founder_os/presentation/experiments/experiment_decision_screen.dart';
import 'package:founder_os/presentation/experiments/experiment_providers.dart';
import 'package:founder_os/presentation/experiments/experiment_screen.dart';
import 'package:founder_os/presentation/experiments/result_sheet.dart';
import 'package:founder_os/presentation/ideas/idea_detail_screen.dart';
import 'package:founder_os/presentation/ideas/ideas_screen.dart';
import 'package:founder_os/presentation/theme/app_metrics.dart';
import 'package:founder_os/presentation/theme/app_theme.dart';

import '../../support/app_harness.dart';
import '../../support/fixed_clock.dart';

final _start = DateTime(2026, 12, 28, 12).toUtc();
final _l = lookupAppLocalizations(const Locale('tr'));
final _screen = find.byType(ExperimentScreen);

Hypothesis _hypothesis({
  String id = 'h1',
  String ideaId = 'i1',
  String statement = 'Kurucular öder',
}) => Hypothesis(
  id: id,
  ideaId: ideaId,
  kind: HypothesisKind.icp,
  statement: statement,
  createdAt: _start,
);

Experiment _experiment({
  String method = 'On kurucuyla görüş',
  String metric = 'Ödeme sözü',
  String unit = 'kişi',
  Direction direction = Direction.higherIsBetter,
  double success = 10,
  double stop = 2.5,
  double? result,
  ResultSource? source,
  String? resultRef,
}) => Experiment(
  id: 'e1',
  hypothesisId: 'h1',
  method: method,
  metric: metric,
  unit: unit,
  direction: direction,
  successValue: success,
  stopValue: stop,
  deadline: DateTime.utc(2026, 12, 30),
  createdAt: _start,
  resultValue: result,
  resultSource: source,
  resultRef: resultRef,
  resultRecordedAt: result == null ? null : _start,
);

ExperimentDecision _decision(
  Decision decision, {
  String experimentId = 'e1',
  String rationale = 'Üç görüşme yetti.',
}) => ExperimentDecision(
  id: 'k-$experimentId',
  experimentId: experimentId,
  decision: decision,
  rationale: rationale,
  decidedAt: _start,
);

/// Yalnız ekranı çizer; kendiliğinden yeniden okuma kapalıdır.
Future<void> _pump(
  WidgetTester t,
  _FakeRepository repo, {
  FixedClock? clock,
  String hypothesisId = 'h1',
  String experimentId = 'e1',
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
      home: ExperimentScreen(
        ideaId: 'i1',
        hypothesisId: hypothesisId,
        experimentId: experimentId,
      ),
    ),
  ),
);

/// Fikri gerçek karar akışıyla GO yapar; kimliği döner.
Future<String> _goIdea(AppHarness h) async {
  final idea = await h.repo.capture(
    title: 'Kalem SDK',
    importance: Importance.high,
  );
  h.clock.advance(const Duration(hours: 25));
  await h.repo.startResearch(idea.id);
  await h.repo.decide(
    idea.id,
    verdict: Verdict.go,
    rationale: 'Orta kesim boş.',
    rejectedAlternative: 'Önce başka fikir',
    overrideReason: 'Test',
  );
  return idea.id;
}

/// Üst satır durur, deneyin hiçbir bilgisi çizilmez.
void _expectOnlyHeader() {
  expect(find.byType(ScreenHeader), findsOneWidget);
  expect(find.text('Deney'), findsOneWidget);
  expect(find.byTooltip(_l.back), findsOneWidget);
  expect(find.byType(StatusTag), findsNothing);
  for (final text in [
    'Ödeme sözü',
    'Hedef müşteri',
    'Kurucular öder',
    'Yöntem',
    'On kurucuyla görüş',
    'Son gün',
    '30 Aralık 2026',
  ]) {
    expect(find.text(text), findsNothing, reason: text);
  }
  expect(find.textContaining('Başarı:'), findsNothing);
  expect(find.textContaining('Bırakma:'), findsNothing);
}

void _expectDetails() {
  for (final text in [
    'Sürüyor',
    'Ödeme sözü',
    'Hedef müşteri',
    'Kurucular öder',
    'Yöntem',
    'On kurucuyla görüş',
    'Başarı: en az 10 kişi',
    'Bırakma: en çok 2,5 kişi',
    'Son gün',
    '30 Aralık 2026',
  ]) {
    expect(find.text(text), findsOneWidget, reason: text);
  }
  expect(find.byType(LoadFailure), findsNothing);
  expect(find.byType(StaleNotice), findsNothing);
}

/// Çubukta soldan sağa yalnız [secondary] ve [primary] düğmeleri var.
void _expectBar({String? secondary, String? primary}) {
  final bar = find.byType(IssueActionBar);
  expect(bar, findsOneWidget);
  for (final (type, label) in [
    (SecondaryButton, secondary),
    (PrimaryButton, primary),
  ]) {
    final button = find.descendant(of: bar, matching: find.byType(type));
    expect(button, label == null ? findsNothing : findsOneWidget);
    if (label != null) {
      expect(
        find.descendant(of: button, matching: find.text(label)),
        findsOneWidget,
      );
    }
  }
}

void main() {
  testWidgets('dokunulan deneyin bilgisi açılır; geri düğmesi fikir detayına '
      'döner', (t) async {
    final h = AppHarness(_start);
    final ideaId = await _goIdea(h);
    final first = await h.experiments.addHypothesis(
      ideaId: ideaId,
      kind: HypothesisKind.icp,
      statement: 'Kurucular öder',
    );
    // Aynı anda eklenen kayıtların sırası rastgele kimliğe kalır.
    h.clock.advance(const Duration(minutes: 5));
    final second = await h.experiments.addHypothesis(
      ideaId: ideaId,
      kind: HypothesisKind.price,
      statement: 'Aylık 20 dolar uygun',
    );
    // Ekranda yukarıdan aşağı: C (ikinci hipotez), B, A.
    for (final (i, (hypothesis, name)) in [
      (first, 'A'),
      (first, 'B'),
      (second, 'C'),
    ].indexed) {
      h.clock.advance(const Duration(minutes: 5));
      await h.experiments.addExperiment(
        hypothesisId: hypothesis.id,
        method: 'Yöntem $name',
        metric: 'Ölçüt $name',
        unit: 'kişi',
        direction: Direction.higherIsBetter,
        successValue: 10.5 + i,
        stopValue: 3.0 + i,
        deadline: DateTime.utc(2027, 1, 10 + i),
      );
    }
    await h.pump(t);
    unawaited(
      ProviderScope.containerOf(t.element(find.byType(IdeasScreen)))
          .read(routerProvider)
          .push('/fikir/$ideaId'),
    );
    await t.pumpAndSettle();
    t.view.physicalSize = const Size(780, 4000);
    await t.pumpAndSettle();

    double top(String name) =>
        t.getTopLeft(find.textContaining('Ölçüt $name ·')).dy;
    expect(top('C'), lessThan(top('B')));
    expect(top('B'), lessThan(top('A')));
    await t.tap(find.text('Ölçüt B · Son gün 11 Ocak 2027'));
    await t.pumpAndSettle();

    expect(_screen, findsOneWidget);
    expect(find.byType(IdeaDetailScreen), findsNothing);
    final order = [
      for (final text in [
        'Deney',
        'Sürüyor',
        'Ölçüt B',
        'Hedef müşteri',
        'Kurucular öder',
        'Yöntem',
        'Yöntem B',
        'Başarı: en az 11,5 kişi',
        'Bırakma: en çok 4 kişi',
        'Son gün',
        '11 Ocak 2027',
      ])
        t.getTopLeft(find.text(text)).dy,
    ];
    expect(order, [...order]..sort());
    expect(order.toSet(), hasLength(order.length));
    expect(find.text('Aylık 20 dolar uygun'), findsNothing);
    expect(find.textContaining('Ölçüt A'), findsNothing);
    expect(find.textContaining('Ölçüt C'), findsNothing);

    await t.tap(find.byTooltip(_l.back));
    await t.pumpAndSettle();
    expect(_screen, findsNothing);
    expect(find.byType(IdeaDetailScreen), findsOneWidget);
    expect(find.text('Kalem SDK'), findsOneWidget);
    await h.dispose(t);
  });

  for (final (direction, success, stop, lines) in [
    (
      Direction.higherIsBetter,
      12.5,
      0.1,
      ['Başarı: en az 12,5 %', 'Bırakma: en çok 0,1 %'],
    ),
    (
      Direction.lowerIsBetter,
      0.1,
      12.5,
      ['Başarı: en çok 0,1 %', 'Bırakma: en az 12,5 %'],
    ),
  ]) {
    testWidgets('eşik metinleri: ${direction.json}', (t) async {
      final repo = _FakeRepository()
        ..experiments = () => Stream.value([
          _experiment(
            direction: direction,
            success: success,
            stop: stop,
            unit: '%',
          ),
        ]);
      await _pump(t, repo);
      await t.pumpAndSettle();
      for (final line in lines) {
        expect(find.text(line), findsOneWidget, reason: line);
      }
      await t.pumpWidget(const SizedBox.shrink());
    });
  }

  testWidgets('ekran açıkken UTC günü dönünce etiket "Süresi geçti" olur', (
    t,
  ) async {
    final clock = FixedClock(DateTime.utc(2026, 12, 30, 23, 59));
    await _pump(t, _FakeRepository(), clock: clock);
    await t.pumpAndSettle();
    _expectDetails();

    clock.advance(const Duration(minutes: 1));
    await t.pump(const Duration(minutes: 1));
    await t.pumpAndSettle();
    expect(find.text('Sürüyor'), findsNothing);
    expect(find.text('Süresi geçti'), findsOneWidget);
    expect(t.widget<StatusTag>(find.byType(StatusTag)).tone, StatusTone.hold);
    await t.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('sentetik başarı yeşil değildir; yalnız karar düğmesi var', (
    t,
  ) async {
    final repo = _FakeRepository()
      ..experiments = () => Stream.value([
        _experiment(result: 10, source: ResultSource.synthetic),
      ]);
    await _pump(t, repo);
    await t.pumpAndSettle();
    final tag = t.widget<StatusTag>(find.byType(StatusTag));
    expect(tag.label, 'Başarılı, gerçek değil');
    expect(tag.tone, isNot(StatusTone.go));
    expect(find.text('Sonucu yaz'), findsNothing);
    _expectBar(secondary: 'Karar ver');
    await t.pumpWidget(const SizedBox.shrink());
  });

  for (final (name, hypothesisId, experimentId, ideaId) in [
    ('bilinmeyen deney', 'h1', 'yok', 'i1'),
    ('bilinmeyen hipotez', 'yok', 'e1', 'i1'),
    ('başka fikrin hipotezi', 'h1', 'e1', 'i2'),
  ]) {
    testWidgets('$name: uyarı çıkar, deney bilgisi çizilmez', (t) async {
      // Deney listesi her durumda doludur: hipotez denetimi atlanırsa
      // deney görünürdü.
      final repo = _FakeRepository()
        ..byIdea = (id) =>
            Stream.value([if (id == ideaId) _hypothesis(ideaId: ideaId)]);
      await _pump(
        t,
        repo,
        hypothesisId: hypothesisId,
        experimentId: experimentId,
      );
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
      expect(find.byType(StaleNotice), findsOneWidget);
      expect(find.byType(LoadFailure), findsNothing);
      _expectOnlyHeader();

      await t.tap(find.text(_l.refresh));
      await t.pumpAndSettle();
      expect((repo.hypothesisReads, repo.experimentReads), (2, 2));
      expect(find.byType(StaleNotice), findsOneWidget);
      await t.pumpWidget(const SizedBox.shrink());
    });
  }

  testWidgets('gerçek depoda başka fikrin hipotezi açılmaz', (t) async {
    final h = AppHarness(_start);
    final hypothesis = await h.experiments.addHypothesis(
      ideaId: await _goIdea(h),
      kind: HypothesisKind.icp,
      statement: 'Kurucular öder',
    );
    final experiment = await h.experiments.addExperiment(
      hypothesisId: hypothesis.id,
      method: 'On kurucuyla görüş',
      metric: 'Ödeme sözü',
      unit: 'kişi',
      direction: Direction.higherIsBetter,
      successValue: 10,
      stopValue: 3,
      deadline: DateTime.utc(2026, 12, 30),
    );
    final other = await h.repo.capture(
      title: 'Başka fikir',
      importance: Importance.low,
    );
    await h.pump(t);
    unawaited(
      ProviderScope.containerOf(t.element(find.byType(IdeasScreen)))
          .read(routerProvider)
          .push('/fikir/${other.id}/deney/${hypothesis.id}/${experiment.id}'),
    );
    await t.pumpAndSettle();
    expect(_screen, findsOneWidget);
    expect(find.byType(StaleNotice), findsOneWidget);
    _expectOnlyHeader();
    await h.dispose(t);
  });

  for (final slow in ['hipotez', 'deney']) {
    testWidgets('$slow okuması sürerken gösterge var, uyarı ve bilgi yok', (
      t,
    ) async {
      final hypotheses = StreamController<List<Hypothesis>>.broadcast();
      final experiments = StreamController<List<Experiment>>.broadcast();
      addTearDown(hypotheses.close);
      addTearDown(experiments.close);
      final repo = _FakeRepository();
      if (slow == 'hipotez') {
        repo.byIdea = (_) => hypotheses.stream;
      } else {
        repo.experiments = () => experiments.stream;
      }
      await _pump(t, repo);
      await t.pump();
      await t.pump();
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.byType(StaleNotice), findsNothing);
      expect(find.byType(LoadFailure), findsNothing);
      _expectOnlyHeader();

      hypotheses.add([_hypothesis()]);
      experiments.add([_experiment()]);
      await t.pumpAndSettle();
      expect(find.byType(CircularProgressIndicator), findsNothing);
      _expectDetails();
      await t.pumpWidget(const SizedBox.shrink());
    });
  }

  for (final broken in ['hipotez', 'deney']) {
    testWidgets('$broken okuması hata verince uyarı ve bilgi yok; "Yenile" '
        'ikisini de okutur, deney görünür', (t) async {
      final repo = _FakeRepository();
      if (broken == 'hipotez') {
        repo.byIdea = (_) => repo.hypothesisReads == 1
            ? Stream.error(StateError('disk'))
            : Stream.value([_hypothesis()]);
      } else {
        repo.experiments = () => repo.experimentReads == 1
            ? Stream.error(StateError('disk'))
            : Stream.value([_experiment()]);
      }
      await _pump(t, repo);
      await t.pumpAndSettle();
      expect(find.byType(LoadFailure), findsOneWidget);
      expect(find.text(_l.unexpectedError('experiment-load')), findsOneWidget);
      expect(find.byType(StaleNotice), findsNothing);
      _expectOnlyHeader();

      await t.tap(find.text(_l.refresh));
      await t.pumpAndSettle();
      expect((repo.hypothesisReads, repo.experimentReads), (2, 2));
      _expectDetails();
      await t.pumpWidget(const SizedBox.shrink());
    });
  }

  testWidgets('320 genişlik ve metin 2.0: sınırdaki uzunluklar tam görünür, '
      'taşma yok', (t) async {
    // Tembel liste bütün satırları kursun diye ekran uzundur.
    t.view.physicalSize = const Size(640, 12000);
    t.view.devicePixelRatio = 2;
    addTearDown(t.view.reset);
    t.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    String fill(String word, int length) =>
        (word * length).substring(0, length - 1).padRight(length, 'x');
    final metric = fill('Ölçüt ', experimentMetricMaxLength);
    final method = fill('Yöntem ', experimentMethodMaxLength);
    final unit = fill('Birim ', experimentUnitMaxLength);
    final statement = fill('Hipotez ', hypothesisStatementMaxLength);
    final repo = _FakeRepository()
      ..byIdea = ((_) => Stream.value([_hypothesis(statement: statement)]))
      ..experiments = () => Stream.value([
        _experiment(
          method: method,
          metric: metric,
          unit: unit,
          success: 123456789.125,
          stop: -1e15,
          result: 123456789.125,
          source: ResultSource.unknown,
        ),
      ]);
    await _pump(t, repo);
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
    for (final text in [
      'Başarılı, kaynağı bilinmiyor',
      metric,
      statement,
      method,
      'Başarı: en az 123456789,125 $unit',
      'Bırakma: en çok -1000000000000000 $unit',
      '30 Aralık 2026',
    ]) {
      final f = find.text(text);
      expect(f, findsOneWidget, reason: text);
      final widget = t.widget<Text>(f);
      expect(widget.maxLines, isNull, reason: text);
      expect(widget.overflow, isNull, reason: text);
      expect(t.getRect(f).right, lessThanOrEqualTo(320), reason: text);
    }
    await t.pumpWidget(const SizedBox.shrink());
  });

  for (final (value, source, resultRef, tag, lines) in [
    (
      12.5,
      ResultSource.real,
      'Görüşme 3',
      'Başarılı',
      ['Sonuç: 12,5 kişi', 'Kaynak: Gerçek · Görüşme 3'],
    ),
    (
      -3.25,
      ResultSource.synthetic,
      null,
      'Başarısız',
      ['Sonuç: -3,25 kişi', 'Kaynak: Sentetik'],
    ),
    (
      5.0,
      ResultSource.synthetic,
      'Deneme verisi',
      'Belirsiz',
      ['Sonuç: 5 kişi', 'Kaynak: Sentetik · Deneme verisi'],
    ),
    (
      5.0,
      ResultSource.unknown,
      'Eski not',
      'Belirsiz',
      ['Sonuç: 5 kişi', 'Kaynak: Bilinmiyor · Eski not'],
    ),
    (
      10.0,
      ResultSource.unknown,
      null,
      'Başarılı, kaynağı bilinmiyor',
      ['Sonuç: 10 kişi', 'Kaynak: Bilinmiyor'],
    ),
    (
      10.0,
      null,
      null,
      'Başarılı, kaynağı bilinmiyor',
      ['Sonuç: 10 kişi', 'Kaynak: Bilinmiyor'],
    ),
  ]) {
    testWidgets('yazılmış sonuç son günün altında: ${lines.join(', ')} '
        '(${source?.json})', (t) async {
      final repo = _FakeRepository()
        ..experiments = () => Stream.value([
          _experiment(result: value, source: source, resultRef: resultRef),
        ]);
      await _pump(t, repo);
      await t.pumpAndSettle();
      expect(find.text(tag), findsOneWidget);
      final order = [
        for (final text in ['Son gün', '30 Aralık 2026', ...lines])
          t.getTopLeft(find.text(text)).dy,
      ];
      expect(order, [...order]..sort());
      expect(order.toSet(), hasLength(order.length));
      expect(find.text('Sonucu yaz'), findsNothing);
      expect(find.text('Karar ver'), findsOneWidget);
      await t.pumpWidget(const SizedBox.shrink());
    });
  }

  testWidgets('sonuç yokken sonuç ve kaynak satırı yok', (t) async {
    await _pump(t, _FakeRepository());
    await t.pumpAndSettle();
    _expectDetails();
    expect(find.textContaining('Sonuç:'), findsNothing);
    expect(find.textContaining('Kaynak:'), findsNothing);
    expect(find.text('Sonucu yaz'), findsOneWidget);
    expect(find.text('Karar ver'), findsOneWidget);
    await t.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('gerçek depoda sonuç yazılınca açık ekran ve fikrin geçmişi '
      'yenilenir', (t) async {
    final h = AppHarness(_start);
    final ideaId = await _goIdea(h);
    final hypothesis = await h.experiments.addHypothesis(
      ideaId: ideaId,
      kind: HypothesisKind.icp,
      statement: 'Kurucular öder',
    );
    final experiment = await h.experiments.addExperiment(
      hypothesisId: hypothesis.id,
      method: 'On kurucuyla görüş',
      metric: 'Ödeme sözü',
      unit: 'kişi',
      direction: Direction.higherIsBetter,
      successValue: 10,
      stopValue: 2.5,
      deadline: DateTime.utc(2026, 12, 30),
    );
    await h.pump(t);
    final router = ProviderScope.containerOf(
      t.element(find.byType(IdeasScreen)),
    ).read(routerProvider);
    unawaited(router.push('/fikir/$ideaId'));
    await t.pumpAndSettle();
    t.view.physicalSize = const Size(780, 4000);
    await t.pumpAndSettle();
    expect(find.textContaining('Deney sonucu yazıldı'), findsNothing);
    unawaited(
      router.push('/fikir/$ideaId/deney/${hypothesis.id}/${experiment.id}'),
    );
    await t.pumpAndSettle();
    _expectDetails();
    expect(find.textContaining('Sonuç:'), findsNothing);

    await h.experiments.recordResult(
      experimentId: experiment.id,
      value: 12.5,
      source: ResultSource.real,
      ref: 'Görüşme 3',
    );
    await t.pumpAndSettle();
    expect(_screen, findsOneWidget);
    expect(find.text('Sürüyor'), findsNothing);
    expect(find.text('Başarılı'), findsOneWidget);
    expect(find.text('Sonuç: 12,5 kişi'), findsOneWidget);
    expect(find.text('Kaynak: Gerçek · Görüşme 3'), findsOneWidget);

    await t.tap(find.byTooltip(_l.back));
    await t.pumpAndSettle();
    expect(find.byType(IdeaDetailScreen), findsOneWidget);
    expect(find.text('Deney sonucu yazıldı: Gerçek'), findsOneWidget);
    await h.dispose(t);
  });

  testWidgets('320 genişlik ve metin 2.0: en uzun birim ve kaynakla sonuç '
      'satırları tam görünür, taşma yok', (t) async {
    t.view.physicalSize = const Size(640, 12000);
    t.view.devicePixelRatio = 2;
    addTearDown(t.view.reset);
    t.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    final unit = 'b' * experimentUnitMaxLength;
    final source = 'https://ornek/${'k' * experimentResultRefMaxLength}'
        .substring(0, experimentResultRefMaxLength);
    final repo = _FakeRepository()
      ..experiments = () => Stream.value([
        _experiment(
          unit: unit,
          result: -123456789.125,
          source: ResultSource.real,
          resultRef: source,
        ),
      ]);
    await _pump(t, repo);
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
    for (final text in [
      'Sonuç: -123456789,125 $unit',
      'Kaynak: Gerçek · $source',
    ]) {
      final f = find.text(text);
      expect(f, findsOneWidget, reason: text);
      final widget = t.widget<Text>(f);
      expect(widget.maxLines, isNull, reason: text);
      expect(widget.overflow, isNull, reason: text);
      expect(t.getRect(f).right, lessThanOrEqualTo(320), reason: text);
    }
    await t.pumpWidget(const SizedBox.shrink());
  });

  group('"Sonucu yaz" çubuğu', () {
    final bar = find.byType(IssueActionBar);

    testWidgets('süren ve süresi geçmiş deneyde durur, sonuç gelince '
        'yalnız "Karar ver" kalır', (t) async {
      final clock = FixedClock(_start);
      final experiments = StreamController<List<Experiment>>();
      addTearDown(experiments.close);
      final repo = _FakeRepository()..experiments = () => experiments.stream;
      await _pump(t, repo, clock: clock);
      await t.pump();
      expect(bar, findsNothing);

      experiments.add([_experiment()]);
      await t.pumpAndSettle();
      expect(find.text('Sürüyor'), findsOneWidget);
      expect(bar, findsOneWidget);

      clock.advance(const Duration(days: 3));
      await t.pump(const Duration(minutes: 1));
      await t.pumpAndSettle();
      expect(find.text('Süresi geçti'), findsOneWidget);
      expect(
        find.descendant(of: bar, matching: find.text('Sonucu yaz')),
        findsOneWidget,
      );

      experiments.add([_experiment(result: 5, source: ResultSource.real)]);
      await t.pumpAndSettle();
      expect(find.text('Sonuç: 5 kişi'), findsOneWidget);
      _expectBar(secondary: 'Karar ver');
      await t.pumpWidget(const SizedBox.shrink());
    });

    testWidgets('kayıt yokken ve okuma hatasında yoktur', (t) async {
      await _pump(t, _FakeRepository(), experimentId: 'yok');
      await t.pumpAndSettle();
      expect(find.byType(StaleNotice), findsOneWidget);
      expect(bar, findsNothing);
      await t.pumpWidget(const SizedBox.shrink());

      final repo = _FakeRepository()
        ..byIdea = (_) => Stream.error(StateError('disk'));
      await _pump(t, repo);
      await t.pumpAndSettle();
      expect(find.byType(LoadFailure), findsOneWidget);
      expect(bar, findsNothing);
      await t.pumpWidget(const SizedBox.shrink());
    });
  });

  group('karar', () {
    final bar = find.byType(IssueActionBar);

    for (final (decision, label, tone) in [
      (Decision.go, 'Devam', StatusTone.go),
      (Decision.pivot, 'Pivot', StatusTone.neutral),
      (Decision.stop, 'Bırak', StatusTone.noGo),
      (Decision.riskProceed, 'Riskle ilerle', StatusTone.hold),
    ]) {
      testWidgets('$label: etiket sonucun önüne geçer, gerekçe kartın '
          'sonundadır', (t) async {
        final repo = _FakeRepository()
          ..experiments = (() => Stream.value([
            _experiment(
              result: 12.5,
              source: ResultSource.real,
              resultRef: 'Görüşme 3',
            ),
          ]))
          ..decision = () => Stream.value(_decision(decision));
        await _pump(t, repo);
        await t.pumpAndSettle();
        final tag = t.widget<StatusTag>(find.byType(StatusTag));
        expect((tag.label, tag.tone), (label, tone));
        expect(find.text('Başarılı'), findsNothing);
        final order = [
          for (final text in [
            'Son gün',
            'Sonuç: 12,5 kişi',
            'Kaynak: Gerçek · Görüşme 3',
            'Gerekçe',
            'Üç görüşme yetti.',
          ])
            t.getTopLeft(find.text(text)).dy,
        ];
        expect(order, [...order]..sort());
        expect(order.toSet(), hasLength(order.length));
        expect(bar, findsNothing);
        expect(find.text('Karar ver'), findsNothing);
        await t.pumpWidget(const SizedBox.shrink());
      });
    }

    testWidgets('karar yokken "Gerekçe" yok', (t) async {
      await _pump(t, _FakeRepository());
      await t.pumpAndSettle();
      _expectDetails();
      expect(find.text('Gerekçe'), findsNothing);
      await t.pumpWidget(const SizedBox.shrink());
    });

    for (final (decision, label, open) in [
      (Decision.riskProceed, 'Riskle ilerle', true),
      (Decision.stop, 'Bırak', false),
    ]) {
      testWidgets('sonuçsuz "$label": "Sonucu yaz" ${open ? 'durur' : 'yok'}', (
        t,
      ) async {
        final repo = _FakeRepository()
          ..decision = () => Stream.value(_decision(decision));
        await _pump(t, repo);
        await t.pumpAndSettle();
        expect(find.text(label), findsOneWidget);
        expect(find.text('Sürüyor'), findsNothing);
        expect(bar, open ? findsOneWidget : findsNothing);
        expect(find.text('Sonucu yaz'), open ? findsOneWidget : findsNothing);
        expect(find.text('Karar ver'), findsNothing);
        await t.pumpWidget(const SizedBox.shrink());
      });
    }

    testWidgets('yüklenirken tek gösterge; etiket, sonuç ve çubuk yok', (
      t,
    ) async {
      final decisions = StreamController<ExperimentDecision?>.broadcast();
      addTearDown(decisions.close);
      final repo = _FakeRepository()..decision = () => decisions.stream;
      await _pump(t, repo);
      await t.pump();
      await t.pump();
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.byType(StaleNotice), findsNothing);
      expect(find.byType(LoadFailure), findsNothing);
      expect(bar, findsNothing);
      _expectOnlyHeader();

      decisions.add(null);
      await t.pumpAndSettle();
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(bar, findsOneWidget);
      _expectDetails();
      await t.pumpWidget(const SizedBox.shrink());
    });

    testWidgets('okunamazken etiket, sonuç ve çubuk yok; "Yenile" üç okumayı '
        'da yeniler, doğru etiket gelir', (t) async {
      final repo = _FakeRepository();
      repo
        ..experiments = (() => Stream.value([
          _experiment(result: 12.5, source: ResultSource.real),
        ]))
        ..decision = () => repo.decisionReads == 1
            ? Stream.error(StateError('disk'))
            : Stream.value(_decision(Decision.stop));
      await _pump(t, repo);
      await t.pumpAndSettle();
      expect(find.byType(LoadFailure), findsOneWidget);
      expect(find.text(_l.unexpectedError('experiment-load')), findsOneWidget);
      expect(find.byType(StaleNotice), findsNothing);
      expect(find.textContaining('Sonuç:'), findsNothing);
      expect(find.text('Gerekçe'), findsNothing);
      expect(bar, findsNothing);
      _expectOnlyHeader();

      await t.tap(find.text(_l.refresh));
      await t.pumpAndSettle();
      expect(
        (repo.hypothesisReads, repo.experimentReads, repo.decisionReads),
        (2, 2, 2),
      );
      expect(find.byType(LoadFailure), findsNothing);
      expect(t.widget<StatusTag>(find.byType(StatusTag)).label, 'Bırak');
      expect(find.text('Üç görüşme yetti.'), findsOneWidget);
      await t.pumpWidget(const SizedBox.shrink());
    });

    for (final (name, broken) in [('yüklenirken', false), ('hatada', true)]) {
      testWidgets('kayıt yoksa karar $name de uyarı kalır', (t) async {
        final decisions = StreamController<ExperimentDecision?>.broadcast();
        addTearDown(decisions.close);
        final repo = _FakeRepository()
          ..decision = () =>
              broken ? Stream.error(StateError('disk')) : decisions.stream;
        await _pump(t, repo, experimentId: 'yok');
        await t.pumpAndSettle();
        expect(find.byType(StaleNotice), findsOneWidget);
        expect(find.byType(LoadFailure), findsNothing);
        expect(find.byType(CircularProgressIndicator), findsNothing);
        _expectOnlyHeader();
        await t.pumpWidget(const SizedBox.shrink());
      });
    }

    for (final word in ['Gerekçe ', 'g']) {
      testWidgets('320 genişlik ve metin 2.0: 500 karakterlik gerekçe tam '
          'görünür, taşma yok ("$word")', (t) async {
        t.view.physicalSize = const Size(640, 12000);
        t.view.devicePixelRatio = 2;
        addTearDown(t.view.reset);
        t.platformDispatcher.textScaleFactorTestValue = 2;
        addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
        final rationale = (word * decisionRationaleMaxLength)
            .substring(0, decisionRationaleMaxLength - 1)
            .padRight(decisionRationaleMaxLength, 'x');
        final repo = _FakeRepository()
          ..decision = () => Stream.value(
            _decision(Decision.riskProceed, rationale: rationale),
          );
        await _pump(t, repo);
        await t.pumpAndSettle();
        expect(t.takeException(), isNull);
        final f = find.text(rationale);
        expect(f, findsOneWidget);
        final widget = t.widget<Text>(f);
        expect(widget.maxLines, isNull);
        expect(widget.overflow, isNull);
        expect(t.getRect(f).right, lessThanOrEqualTo(320));
        await t.pumpWidget(const SizedBox.shrink());
      });
    }

    /// Gerçek depoda fikri, hipotezi ve deneyi açar; ekranı fikir
    /// ayrıntısının üstünde açık bırakır.
    Future<(String, String)> openReal(WidgetTester t, AppHarness h) async {
      final ideaId = await _goIdea(h);
      final hypothesis = await h.experiments.addHypothesis(
        ideaId: ideaId,
        kind: HypothesisKind.icp,
        statement: 'Kurucular öder',
      );
      final experiment = await h.experiments.addExperiment(
        hypothesisId: hypothesis.id,
        method: 'On kurucuyla görüş',
        metric: 'Ödeme sözü',
        unit: 'kişi',
        direction: Direction.higherIsBetter,
        successValue: 10,
        stopValue: 2.5,
        deadline: DateTime.utc(2026, 12, 30),
      );
      await h.pump(t);
      t.view.physicalSize = const Size(780, 4000);
      final router = ProviderScope.containerOf(
        t.element(find.byType(IdeasScreen)),
      ).read(routerProvider);
      unawaited(router.push('/fikir/$ideaId'));
      await t.pumpAndSettle();
      unawaited(
        router.push('/fikir/$ideaId/deney/${hypothesis.id}/${experiment.id}'),
      );
      await t.pumpAndSettle();
      return (ideaId, experiment.id);
    }

    testWidgets('gerçek depoda karar verilince açık ekran, bölüm ve geçmiş '
        'yenilenir; fikrin durumu değişmez', (t) async {
      final h = AppHarness(_start);
      final (ideaId, experimentId) = await openReal(t, h);
      await h.experiments.recordResult(
        experimentId: experimentId,
        value: 12.5,
        source: ResultSource.real,
        ref: 'Görüşme 3',
      );
      await t.pumpAndSettle();
      expect(find.text('Başarılı'), findsOneWidget);
      expect(find.text('Gerekçe'), findsNothing);

      await h.experiments.decide(
        experimentId: experimentId,
        decision: Decision.stop,
        rationale: 'Pazar küçük.',
      );
      await t.pumpAndSettle();
      expect(_screen, findsOneWidget);
      expect(find.text('Başarılı'), findsNothing);
      expect(find.text('Bırak'), findsOneWidget);
      expect(find.text('Gerekçe'), findsOneWidget);
      expect(find.text('Pazar küçük.'), findsOneWidget);

      await t.tap(find.byTooltip(_l.back));
      await t.pumpAndSettle();
      expect(find.byType(IdeaDetailScreen), findsOneWidget);
      expect(find.text('Bırak'), findsOneWidget);
      expect(find.text('Deney kararı: Bırak'), findsOneWidget);
      final status = await h.db
          .customSelect(
            'SELECT status FROM ideas WHERE id = ?',
            variables: [Variable.withString(ideaId)],
          )
          .getSingle();
      expect(status.read<String>('status'), IdeaStatus.go.dbValue);
      await h.dispose(t);
    });

    testWidgets('gerçek depoda sonuçsuz "Riskle ilerle": sonuç sonradan '
        'yazılır, etiket aynı kalır', (t) async {
      final h = AppHarness(_start);
      final (_, experimentId) = await openReal(t, h);
      await h.experiments.decide(
        experimentId: experimentId,
        decision: Decision.riskProceed,
        rationale: 'Beklemek pahalı.',
      );
      await t.pumpAndSettle();
      expect(find.text('Riskle ilerle'), findsOneWidget);
      expect(find.text('Beklemek pahalı.'), findsOneWidget);
      expect(bar, findsOneWidget);

      await h.experiments.recordResult(
        experimentId: experimentId,
        value: 12.5,
        source: ResultSource.real,
        ref: 'Görüşme 3',
      );
      await t.pumpAndSettle();
      expect(find.text('Sonuç: 12,5 kişi'), findsOneWidget);
      final tag = t.widget<StatusTag>(find.byType(StatusTag));
      expect((tag.label, tag.tone), ('Riskle ilerle', StatusTone.hold));
      expect(bar, findsNothing);
      await h.dispose(t);
    });

    group('"Karar ver" düğmesi', () {
      final decide = find.widgetWithText(SecondaryButton, 'Karar ver');
      final write = find.widgetWithText(PrimaryButton, 'Sonucu yaz');

      testWidgets('sonuç yokken solda, "Sonucu yaz" sağda, eşit genişlikte', (
        t,
      ) async {
        await _pump(t, _FakeRepository());
        await t.pumpAndSettle();
        _expectBar(secondary: 'Karar ver', primary: 'Sonucu yaz');
        final (left, right) = (t.getRect(decide), t.getRect(write));
        expect(left.right, lessThan(right.left));
        expect(left.top, right.top);
        expect(left.width, right.width);
        await t.pumpWidget(const SizedBox.shrink());
      });

      for (final (value, source) in [
        (12.5, ResultSource.real),
        (5.0, ResultSource.real),
        (-3.0, ResultSource.real),
        (12.5, ResultSource.synthetic),
        (12.5, ResultSource.unknown),
        (12.5, null),
      ]) {
        testWidgets(
          'sonuç $value (${source?.json}): tek başına, tam genişlikte',
          (t) async {
            final repo = _FakeRepository()
              ..experiments = () =>
                  Stream.value([_experiment(result: value, source: source)]);
            await _pump(t, repo);
            await t.pumpAndSettle();
            _expectBar(secondary: 'Karar ver');
            expect(
              t.getSize(decide).width,
              t.getSize(bar).width - 2 * AppSpacing.screen,
            );
            await t.pumpWidget(const SizedBox.shrink());
          },
        );
      }

      testWidgets('sonuçsuz "Riskle ilerle"de yalnız "Sonucu yaz" var', (
        t,
      ) async {
        final repo = _FakeRepository()
          ..decision = () => Stream.value(_decision(Decision.riskProceed));
        await _pump(t, repo);
        await t.pumpAndSettle();
        _expectBar(primary: 'Sonucu yaz');
        await t.pumpWidget(const SizedBox.shrink());
      });

      for (final (decision, hasResult) in [
        (Decision.go, false),
        (Decision.pivot, false),
        (Decision.stop, false),
        (Decision.go, true),
        (Decision.pivot, true),
        (Decision.stop, true),
        (Decision.riskProceed, true),
      ]) {
        testWidgets('"${decision.name}" kararı, sonuç '
            '${hasResult ? 'var' : 'yok'}: çubuk yok', (t) async {
          final repo = _FakeRepository()
            ..experiments = (() => Stream.value([
              if (hasResult)
                _experiment(result: 12.5, source: ResultSource.real)
              else
                _experiment(),
            ]))
            ..decision = () => Stream.value(_decision(decision));
          await _pump(t, repo);
          await t.pumpAndSettle();
          expect(find.text('Üç görüşme yetti.'), findsOneWidget);
          expect(bar, findsNothing);
          expect(find.text('Karar ver'), findsNothing);
          await t.pumpWidget(const SizedBox.shrink());
        });
      }

      for (final (name, broken) in [('yüklenirken', false), ('hatada', true)]) {
        testWidgets('sonuçlu deneyde karar $name yoktur', (t) async {
          final decisions = StreamController<ExperimentDecision?>.broadcast();
          addTearDown(decisions.close);
          final repo = _FakeRepository()
            ..experiments = (() => Stream.value([
              _experiment(result: 12.5, source: ResultSource.real),
            ]))
            ..decision = () =>
                broken ? Stream.error(StateError('disk')) : decisions.stream;
          await _pump(t, repo);
          await t.pump();
          await t.pump();
          expect(
            find.byType(broken ? LoadFailure : CircularProgressIndicator),
            findsOneWidget,
          );
          expect(bar, findsNothing);
          expect(find.text('Karar ver'), findsNothing);
          await t.pumpWidget(const SizedBox.shrink());
        });
      }

      testWidgets('320 genişlik ve metin 2.0: iki düğmeyle taşma yok', (
        t,
      ) async {
        t.view.physicalSize = const Size(640, 1600);
        t.view.devicePixelRatio = 2;
        addTearDown(t.view.reset);
        t.platformDispatcher.textScaleFactorTestValue = 2;
        addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
        await _pump(t, _FakeRepository());
        await t.pumpAndSettle();
        expect(t.takeException(), isNull);
        _expectBar(secondary: 'Karar ver', primary: 'Sonucu yaz');
        for (final (button, label) in [
          (decide, 'Karar ver'),
          (write, 'Sonucu yaz'),
        ]) {
          final box = t.getRect(button);
          final text = t.getRect(find.text(label));
          expect(box.left, greaterThanOrEqualTo(0));
          expect(box.right, lessThanOrEqualTo(320));
          expect(box.expandToInclude(text), box, reason: label);
        }
        await t.pumpWidget(const SizedBox.shrink());
      });

      testWidgets(
        'gerçek depoda karar ekranını üstüne açar; geri dönünce ekran '
        'durur, "Bırak" kaydedilince etiket gelir ve çubuk kalkar',
        (t) async {
          final h = AppHarness(_start);
          final (ideaId, experimentId) = await openReal(t, h);
          _expectBar(secondary: 'Karar ver', primary: 'Sonucu yaz');

          await t.tap(decide);
          await t.pumpAndSettle();
          final screen = find.byType(ExperimentDecisionScreen);
          final opened = t.widget<ExperimentDecisionScreen>(screen);
          expect((opened.ideaId, opened.experimentId), (ideaId, experimentId));
          await t.tap(
            find.descendant(of: screen, matching: find.byTooltip(_l.back)),
          );
          await t.pumpAndSettle();
          expect(screen, findsNothing);
          expect(_screen, findsOneWidget);
          _expectBar(secondary: 'Karar ver', primary: 'Sonucu yaz');

          // "Bırak" ancak sonuç varsa ya da süre geçtiyse açıktır.
          await h.experiments.recordResult(
            experimentId: experimentId,
            value: 5,
            source: ResultSource.real,
            ref: 'Görüşme 3',
          );
          await t.pumpAndSettle();
          _expectBar(secondary: 'Karar ver');
          await t.tap(decide);
          await t.pumpAndSettle();
          await t.tap(
            find.descendant(
              of: find.byType(DecisionChoices),
              matching: find.text('Bırak'),
            ),
          );
          await t.pumpAndSettle();
          await t.enterText(
            find.descendant(of: screen, matching: find.byType(TextField)),
            'Kimse ödemedi.',
          );
          await t.pumpAndSettle();
          await t.tap(
            find.descendant(
              of: find.descendant(of: screen, matching: bar),
              matching: find.byType(PrimaryButton),
            ),
          );
          await t.pumpAndSettle();
          expect(screen, findsNothing);
          expect(_screen, findsOneWidget);
          expect(t.widget<StatusTag>(find.byType(StatusTag)).label, 'Bırak');
          expect(find.text('Kimse ödemedi.'), findsOneWidget);
          expect(bar, findsNothing);
          await h.dispose(t);
        },
      );

      testWidgets('gerçek depoda "Sonucu yaz" ile sonuç yazılınca yalnız '
          '"Karar ver" kalır', (t) async {
        final h = AppHarness(_start);
        await openReal(t, h);
        await t.tap(write);
        await t.pumpAndSettle();
        final sheet = find.byType(ResultSheet);
        await t.enterText(find.byKey(const ValueKey('result-value')), '5');
        await t.tap(
          find.descendant(of: sheet, matching: find.text('Sentetik')),
        );
        await t.pumpAndSettle();
        await t.tap(
          find.descendant(of: sheet, matching: find.byType(PrimaryButton)),
        );
        await t.pumpAndSettle();
        expect(sheet, findsNothing);
        expect(find.text('Sonuç: 5 kişi'), findsOneWidget);
        _expectBar(secondary: 'Karar ver');
        await h.dispose(t);
      });
    });
  });
}

/// Bir hipotezi ve bir deneyi olan depo; okuma sayısını tutar.
class _FakeRepository implements ExperimentRepository {
  int hypothesisReads = 0;
  int experimentReads = 0;
  int decisionReads = 0;

  Stream<List<Hypothesis>> Function(String ideaId) byIdea = (_) =>
      Stream.value([_hypothesis()]);
  Stream<List<Experiment>> Function() experiments = () =>
      Stream.value([_experiment()]);

  @override
  Stream<List<Hypothesis>> watchHypotheses(String ideaId) {
    hypothesisReads++;
    return byIdea(ideaId);
  }

  @override
  Stream<List<Experiment>> watchExperiments(String hypothesisId) {
    experimentReads++;
    return experiments();
  }

  Stream<ExperimentDecision?> Function() decision = () => Stream.value(null);

  @override
  Stream<ExperimentDecision?> watchDecision(String experimentId) {
    decisionReads++;
    return decision();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError(invocation.memberName.toString());
}
