import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:founder_os/domain/experiments/decision.dart';
import 'package:founder_os/domain/experiments/experiment.dart';
import 'package:founder_os/domain/experiments/experiment_repository.dart';
import 'package:founder_os/l10n/app_localizations.dart';
import 'package:founder_os/presentation/common/clock_provider.dart';
import 'package:founder_os/presentation/common/info_row.dart';
import 'package:founder_os/presentation/common/status_tag.dart';
import 'package:founder_os/presentation/experiments/experiment_notice_row.dart';
import 'package:founder_os/presentation/experiments/experiment_providers.dart';
import 'package:founder_os/presentation/theme/app_metrics.dart';
import 'package:founder_os/presentation/theme/app_theme.dart';

import '../../support/fixed_clock.dart';

final _start = DateTime.utc(2026, 12, 28, 9);
const _none = 'Bu fikir için deney yapılmadı.';
const _failed = 'Deneyler yüklenemedi; sonucu görmeden ilerliyorsun.';

Hypothesis _hypothesis(String id) => Hypothesis(
  id: id,
  ideaId: 'i1',
  kind: HypothesisKind.price,
  statement: 'Hipotez $id',
  createdAt: _start,
);

/// Başarı eşiği 10, bırakma eşiği 3; [result] verilirse gerçek sonuç.
Experiment _experiment(String id, String hypothesisId, {double? result}) =>
    Experiment(
      id: id,
      hypothesisId: hypothesisId,
      method: 'Görüşme',
      metric: 'Ödeme sözü',
      unit: 'kişi',
      direction: Direction.higherIsBetter,
      successValue: 10,
      stopValue: 3,
      deadline: DateTime.utc(2026, 12, 30),
      createdAt: _start,
      resultValue: result,
      resultSource: result == null ? null : ResultSource.real,
      resultRef: result == null ? null : 'Görüşme notları',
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

/// Yalnız satırı çizer. Kap varsayılandır; yeniden denemeyi okumaların
/// sağlayıcıları kapatır.
Future<void> _pump(WidgetTester t, _FakeRepository repo, {FixedClock? clock}) =>
    t.pumpWidget(
      ProviderScope(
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
            body: Column(children: [ExperimentNoticeRow(ideaId: 'i1')]),
          ),
        ),
      ),
    );

void _expectRow(WidgetTester t, String text, StatusTone tone) {
  final row = t.widget<InfoRow>(find.byType(InfoRow));
  expect((row.text, row.tone), (text, tone));
  expect(row.icon, LucideIcons.flask_conical);
}

void _expectNoRow(WidgetTester t) {
  expect(find.byType(InfoRow), findsNothing);
  expect(find.byType(CircularProgressIndicator), findsNothing);
  expect(t.getSize(find.byType(ExperimentNoticeRow)).height, 0);
}

void main() {
  testWidgets('hipotezsiz fikir: deney yapılmadı; altında boşluk var', (
    t,
  ) async {
    await _pump(t, _FakeRepository(hypotheses: () => Stream.value(const [])));
    await t.pumpAndSettle();
    _expectRow(t, _none, StatusTone.hold);
    expect(
      t.getSize(find.byType(ExperimentNoticeRow)).height,
      t.getSize(find.byType(InfoRow)).height + AppSpacing.s,
    );
    await t.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('başarısız deney başarılının önünde; kalan kayıt sayılır', (
    t,
  ) async {
    await _pump(
      t,
      _FakeRepository(
        hypotheses: () => Stream.value([_hypothesis('h1'), _hypothesis('h2')]),
        experiments: (h) =>
            Stream.value([_experiment('e-$h', h, result: h == 'h1' ? 2 : 12)]),
      ),
    );
    await t.pumpAndSettle();
    _expectRow(
      t,
      'Deney başarısız: “Hipotez h1”. Deney bölümünde 1 kayıt daha var.',
      StatusTone.noGo,
    );
    await t.pumpWidget(const SizedBox.shrink());
  });

  for (final (decision, text, tone) in [
    (
      Decision.stop,
      'Bu deneyde bırakma kararı verdin: “Hipotez h1”.',
      StatusTone.noGo,
    ),
    (
      Decision.go,
      'Deney hipotezi destekledi, devam kararı verdin: “Hipotez h1”.',
      StatusTone.go,
    ),
  ]) {
    testWidgets('karar okunur: ${decision.json}', (t) async {
      await _pump(
        t,
        _FakeRepository(
          experiments: (h) => Stream.value([_experiment('e1', h, result: 12)]),
          decisions: (e) => Stream.value(_decision(e, decision)),
        ),
      );
      await t.pumpAndSettle();
      _expectRow(t, text, tone);
      await t.pumpWidget(const SizedBox.shrink());
    });
  }

  testWidgets('okumalar bitene dek satır yok; "deney yapılmadı" görünmez', (
    t,
  ) async {
    final hypotheses = StreamController<List<Hypothesis>>();
    final experiments = StreamController<List<Experiment>>();
    final decisions = StreamController<ExperimentDecision?>();
    await _pump(
      t,
      _FakeRepository(
        hypotheses: () => hypotheses.stream,
        experiments: (_) => experiments.stream,
        decisions: (_) => decisions.stream,
      ),
    );
    await t.pumpAndSettle();
    _expectNoRow(t);

    hypotheses.add([_hypothesis('h1')]);
    await t.pumpAndSettle();
    _expectNoRow(t);

    experiments.add([_experiment('e1', 'h1', result: 12)]);
    await t.pumpAndSettle();
    _expectNoRow(t);

    decisions.add(null);
    await t.pumpAndSettle();
    _expectRow(
      t,
      'Deney başarılı, kararını bekliyor: “Hipotez h1”.',
      StatusTone.research,
    );
    await t.pumpWidget(const SizedBox.shrink());
    unawaited(hypotheses.close());
    unawaited(experiments.close());
    unawaited(decisions.close());
  });

  for (final read in ['hipotez', 'deney', 'karar']) {
    for (final Object error in [Exception('disk'), StateError('disk')]) {
      testWidgets('$read okuması ${error is Exception ? 'Exception' : 'Error'} '
          'verince okuma hatası cümlesi hemen çıkar', (t) async {
        await _pump(
          t,
          _FakeRepository(
            hypotheses: () => read == 'hipotez'
                ? Stream.error(error)
                : Stream.value([_hypothesis('h1')]),
            experiments: (h) => read == 'deney'
                ? Stream.error(error)
                : Stream.value([_experiment('e1', h, result: 12)]),
            decisions: (_) =>
                read == 'karar' ? Stream.error(error) : Stream.value(null),
          ),
        );
        // Cümle ilk okumanın hatasıyla çıkar; süre beklemez.
        for (var i = 0; i < 5; i++) {
          await t.pump(const Duration(milliseconds: 10));
        }
        _expectRow(t, _failed, StatusTone.hold);
        // Süre geçince de kalır.
        for (var i = 0; i < 10; i++) {
          await t.pump(const Duration(seconds: 1));
          _expectRow(t, _failed, StatusTone.hold);
        }
        await t.pumpWidget(const SizedBox.shrink());
      });
    }
  }

  testWidgets('bir deney hatalıyken öteki yükleniyorsa da hata yazılır', (
    t,
  ) async {
    final pending = StreamController<List<Experiment>>();
    await _pump(
      t,
      _FakeRepository(
        hypotheses: () => Stream.value([_hypothesis('h1'), _hypothesis('h2')]),
        experiments: (h) =>
            h == 'h1' ? pending.stream : Stream.error(StateError('disk')),
      ),
    );
    await t.pumpAndSettle();
    _expectRow(t, _failed, StatusTone.hold);
    await t.pumpWidget(const SizedBox.shrink());
    unawaited(pending.close());
  });

  testWidgets('hata kendiliğinden geçmez; yeniden okuma yerine uyarıyı yazar', (
    t,
  ) async {
    var calls = 0;
    await _pump(
      t,
      _FakeRepository(
        hypotheses: () => calls++ == 0
            ? Stream.error(Exception('disk'))
            : Stream.value(const []),
      ),
    );
    await t.pump(const Duration(milliseconds: 10));
    _expectRow(t, _failed, StatusTone.hold);
    await t.pump(const Duration(seconds: 60));
    expect(calls, 1);
    _expectRow(t, _failed, StatusTone.hold);

    ProviderScope.containerOf(t.element(find.byType(ExperimentNoticeRow)))
        .invalidate(ideaHypothesesProvider('i1'));
    await t.pumpAndSettle();
    expect(calls, 2);
    _expectRow(t, _none, StatusTone.hold);
    await t.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('son gün geçince "sürüyor", "süresi geçti"ye döner', (t) async {
    final clock = FixedClock(DateTime.utc(2026, 12, 30, 23, 59));
    await _pump(
      t,
      _FakeRepository(experiments: (h) => Stream.value([_experiment('e1', h)])),
      clock: clock,
    );
    await t.pumpAndSettle();
    final running = t.widget<InfoRow>(find.byType(InfoRow));
    expect(running.text, startsWith('Deney sürüyor, son gün '));
    expect(running.tone, StatusTone.research);

    clock.advance(const Duration(minutes: 1));
    await t.pump(const Duration(minutes: 1));
    await t.pumpAndSettle();
    _expectRow(
      t,
      'Deneyin süresi geçti, sonucu yazılmadı: “Hipotez h1”.',
      StatusTone.hold,
    );
    await t.pumpWidget(const SizedBox.shrink());
  });
}

/// Yalnız üç okumayı veren depo; yazma çağrısı beklenmez.
class _FakeRepository implements ExperimentRepository {
  _FakeRepository({this.hypotheses, this.experiments, this.decisions});

  /// Verilmezse tek hipotez (`h1`).
  final Stream<List<Hypothesis>> Function()? hypotheses;

  /// Verilmezse deney yok.
  final Stream<List<Experiment>> Function(String hypothesisId)? experiments;

  /// Verilmezse karar yok.
  final Stream<ExperimentDecision?> Function(String experimentId)? decisions;

  @override
  Stream<List<Hypothesis>> watchHypotheses(String ideaId) =>
      hypotheses?.call() ?? Stream.value([_hypothesis('h1')]);

  @override
  Stream<List<Experiment>> watchExperiments(String hypothesisId) =>
      experiments?.call(hypothesisId) ?? Stream.value(const []);

  @override
  Stream<ExperimentDecision?> watchDecision(String experimentId) =>
      decisions?.call(experimentId) ?? Stream.value(null);

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError(invocation.memberName.toString());
}
