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
import 'package:founder_os/presentation/common/load_failure.dart';
import 'package:founder_os/presentation/common/stale_notice.dart';
import 'package:founder_os/presentation/experiments/experiment_providers.dart';
import 'package:founder_os/presentation/experiments/experiment_text.dart';
import 'package:founder_os/presentation/experiments/hypothesis_sheet.dart';
import 'package:founder_os/presentation/ideas/idea_detail_screen.dart';
import 'package:founder_os/presentation/ideas/ideas_screen.dart';

import '../../support/app_harness.dart';
import '../../support/late_close_harness.dart';
import '../../support/router_location.dart';

final _now = DateTime.utc(2026, 12, 28, 12);
final _l = lookupAppLocalizations(const Locale('tr'));
final _field = find.byKey(const ValueKey('hypothesis-statement'));

Finder _inSheet(Finder f) =>
    find.descendant(of: find.byType(HypothesisSheet), matching: f);

Finder _kind(HypothesisKind k) => find.descendant(
  of: find.byType(ChoiceBoxes<HypothesisKind>),
  matching: find.text(hypothesisKindText(_l, k)),
);

final Finder _submit = _inSheet(find.byType(PrimaryButton));

Future<void> _tap(WidgetTester t, Finder f) async {
  await t.ensureVisible(f);
  await t.pumpAndSettle();
  await t.tap(f);
  await t.pumpAndSettle();
}

Future<void> _type(WidgetTester t, String text) async {
  await t.enterText(_field, text);
  await t.pump();
}

bool _enabled(WidgetTester t) =>
    t.widget<PrimaryButton>(_submit).onPressed != null;

String _text(WidgetTester t) => t.widget<TextField>(_field).controller!.text;

HypothesisKind? _selected(WidgetTester t) => t
    .widget<ChoiceBoxes<HypothesisKind>>(
      find.byType(ChoiceBoxes<HypothesisKind>),
    )
    .selected;

/// Fikri doğrudan verilen durumda yazar.
Future<void> _insertIdea(AppHarness h, IdeaStatus status) {
  final ms = _now.millisecondsSinceEpoch;
  return h.db.customStatement(
    'INSERT INTO ideas (id, owner_id, title, importance, status, created_at, '
    'pooled_at, research_started_at, decided_at) '
    "VALUES ('i1', 'local', 'Kalem SDK', 2, ?, ?, ?, ?, ?)",
    [
      status.dbValue,
      ms,
      ms,
      status == IdeaStatus.pool ? null : ms,
      status.isDecided ? ms : null,
    ],
  );
}

/// Fikir detayını, üstünde hipotez sayfasıyla açar.
Future<(AppHarness, _SpyRepository)> _open(
  WidgetTester t, {
  IdeaStatus status = IdeaStatus.go,
  String sheetIdeaId = 'i1',
}) async {
  final h = AppHarness(_now);
  await _insertIdea(h, status);
  final spy = _SpyRepository(h.experiments);
  await h.pump(t, experimentRepo: spy);
  unawaited(
    ProviderScope.containerOf(t.element(find.byType(IdeasScreen)))
        .read(routerProvider)
        .push('/fikir/i1'),
  );
  await t.pumpAndSettle();
  unawaited(
    showHypothesisSheet(t.element(find.byType(IdeaDetailScreen)), sheetIdeaId),
  );
  await t.pumpAndSettle();
  expect(find.byType(HypothesisSheet), findsOneWidget);
  return (h, spy);
}

Future<List<Hypothesis>> _saved(WidgetTester t, AppHarness h) async =>
    (await t.runAsync(() => h.experiments.watchHypotheses('i1').first))!;

Future<int> _addedEvents(WidgetTester t, AppHarness h) async =>
    (await t.runAsync(() => h.db.select(h.db.events).get()))!
        .where((e) => e.type == 'hypothesis.added')
        .length;

Future<void> _expectNothingSaved(WidgetTester t, AppHarness h) async {
  expect(await _saved(t, h), isEmpty);
  expect(await _addedEvents(t, h), 0);
}

void main() {
  testWidgets('metinler görünür, hiçbir tür ön seçili değil', (t) async {
    final (h, _) = await _open(t);
    for (final text in [
      'Hipotez ekle',
      _l.cancel,
      'Tür',
      'Hedef müşteri',
      'Sorun',
      'Kanal',
      'Fiyat',
      'Ödeme isteği',
      'Hipotez',
      'Hipotez kaydedilince değişmez.',
      'Hipotezi kaydet',
    ]) {
      expect(_inSheet(find.text(text)), findsOneWidget, reason: text);
    }
    final field = t.widget<TextField>(_field);
    expect(field.decoration!.hintText, 'Kim, neyi, neden yapacak?');
    expect(field.maxLength, hypothesisStatementMaxLength);
    expect(_selected(t), isNull);
    expect(_enabled(t), isFalse);

    await _tap(t, _inSheet(find.text(_l.cancel)));
    expect(find.byType(HypothesisSheet), findsNothing);
    expect(find.byType(IdeaDetailScreen), findsOneWidget);
    await h.dispose(t);
  });

  for (final kind in HypothesisKind.values) {
    testWidgets('kaydetme: ${kind.json}, cümle kırpılır, sayfa kapanır', (
      t,
    ) async {
      final (h, spy) = await _open(t);
      await _tap(t, _kind(kind));
      await _type(t, '  Kurucular aylık öder \n');
      await _tap(t, _submit);

      expect(find.byType(HypothesisSheet), findsNothing);
      expect(find.byType(IdeaDetailScreen), findsOneWidget);
      expect(spy.calls, 1);
      final saved = (await _saved(t, h)).single;
      expect(saved.kind, kind);
      expect(saved.statement, 'Kurucular aylık öder');
      expect(await _addedEvents(t, h), 1);
      await h.dispose(t);
    });
  }

  testWidgets('280 karakterlik cümle kaydedilir', (t) async {
    final (h, _) = await _open(t);
    final text = 'ş' * hypothesisStatementMaxLength;
    await _tap(t, _kind(HypothesisKind.price));
    await _type(t, text);
    await _tap(t, _submit);
    expect(find.byType(HypothesisSheet), findsNothing);
    expect((await _saved(t, h)).single.statement, text);
    await h.dispose(t);
  });

  testWidgets('alana sığan ama kod noktası sınırını aşan emoji alan hatası '
      'verir', (t) async {
    final (h, _) = await _open(t);
    // Aile emojisi: bir görünen karakter, yedi kod noktası.
    final text = '\u{1F468}\u200D\u{1F469}\u200D\u{1F467}\u200D\u{1F466}' * 41;
    await _tap(t, _kind(HypothesisKind.icp));
    await _type(t, text);
    expect(_text(t), text);
    await _tap(t, _submit);
    expect(_inSheet(find.text(_l.hypothesisStatementInvalid)), findsOneWidget);
    await _expectNothingSaved(t, h);
    await h.dispose(t);
  });

  testWidgets('eksik giriş: düğme pasif, depo çağrısı yok', (t) async {
    final (h, spy) = await _open(t);
    Future<void> expectDisabled() async {
      expect(_enabled(t), isFalse);
      await _tap(t, _submit);
      expect(spy.calls, 0);
    }

    await _type(t, 'Kurucular öder');
    await expectDisabled();
    await _type(t, '');
    await _tap(t, _kind(HypothesisKind.channel));
    await expectDisabled();
    await _type(t, ' \n  ');
    await expectDisabled();
    await _type(t, 'Kurucular öder');
    expect(_enabled(t), isTrue);
    await _expectNothingSaved(t, h);
    await h.dispose(t);
  });

  testWidgets('denetim karakteri: alan hatası, girilenler kalır, cümle '
      'değişince hata silinir', (t) async {
    final (h, _) = await _open(t);
    await _tap(t, _kind(HypothesisKind.problem));
    await _type(t, 'Kurucular\u0001 öder');
    await _tap(t, _submit);

    expect(
      _inSheet(
        find.text('Hipotez 1–280 karakter olmalı; denetim karakteri içeremez.'),
      ),
      findsOneWidget,
    );
    expect(_text(t), 'Kurucular\u0001 öder');
    expect(_selected(t), HypothesisKind.problem);
    await _expectNothingSaved(t, h);

    await _type(t, 'Kurucular öder');
    expect(_inSheet(find.text(_l.hypothesisStatementInvalid)), findsNothing);
    await _tap(t, _submit);
    expect((await _saved(t, h)).single.statement, 'Kurucular öder');
    await h.dispose(t);
  });

  for (final leavesGo in [true, false]) {
    testWidgets(
      leavesGo
          ? 'sayfa açıkken GO\'dan çıkan fikir: Yenile, kayıt yok'
          : 'hiç GO olmamış fikir: Yenile, kayıt yok',
      (t) async {
        final (h, _) = await _open(
          t,
          status: leavesGo ? IdeaStatus.go : IdeaStatus.pool,
        );
        if (leavesGo) {
          await h.db.customStatement(
            "UPDATE ideas SET status = 'pool', decided_at = NULL",
          );
        }
        await _tap(t, _kind(HypothesisKind.icp));
        await _type(t, 'Kurucular öder');
        await _tap(t, _submit);

        expect(_inSheet(find.byType(StaleNotice)), findsOneWidget);
        await _expectNothingSaved(t, h);

        await _tap(t, _inSheet(find.text(_l.refresh)));
        expect(find.byType(StaleNotice), findsNothing);
        expect(_text(t), 'Kurucular öder');
        expect(_selected(t), HypothesisKind.icp);
        expect(_enabled(t), isTrue);
        await h.dispose(t);
      },
    );
  }

  testWidgets('olmayan fikir: sayfa kapanır, /fikirler açılır', (t) async {
    final (h, spy) = await _open(t, sheetIdeaId: 'yok');
    await _tap(t, _kind(HypothesisKind.icp));
    await _type(t, 'Kurucular öder');
    await _tap(t, _submit);
    expect(spy.calls, 1);
    expect(find.byType(HypothesisSheet), findsNothing);
    expect(find.byType(IdeaDetailScreen), findsNothing);
    expect(routerLocation(t), '/fikirler');
    await _expectNothingSaved(t, h);
    await h.dispose(t);
  });

  testWidgets('beklenmeyen hata: kod görünür, bildirim kaldırılınca yeniden '
      'kaydedilir', (t) async {
    final (h, spy) = await _open(t);
    spy.onAdd = () => Future.error(StateError('disk'));
    await _tap(t, _kind(HypothesisKind.icp));
    await _type(t, 'Kurucular öder');
    await _tap(t, _submit);
    expect(_inSheet(find.byType(LoadFailure)), findsOneWidget);
    expect(find.text(_l.unexpectedError('hypothesis-add')), findsOneWidget);

    spy.onAdd = null;
    await _tap(t, _inSheet(find.text(_l.refresh)));
    expect(find.byType(LoadFailure), findsNothing);
    await _tap(t, _submit);
    expect(find.byType(HypothesisSheet), findsNothing);
    expect(await _saved(t, h), hasLength(1));
    await h.dispose(t);
  });

  testWidgets('320 genişlik ve metin 2.0: taşma yok', (t) async {
    t.view.physicalSize = const Size(640, 1136);
    t.view.devicePixelRatio = 2;
    addTearDown(t.view.reset);
    t.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    final spy = _SpyRepository(null)
      ..onAdd = () => Future.error(const ValidationError(IdeaField.statement));
    await pumpBelowScreen(
      t,
      overrides: [experimentRepositoryProvider.overrideWithValue(spy)],
    );
    unawaited(showHypothesisSheet(belowContext(t), 'i1'));
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
    await _tap(t, _kind(HypothesisKind.willingnessToPay));
    await _type(t, 'Uzun ' * 50);
    await _tap(t, _submit);
    expect(_inSheet(find.text(_l.hypothesisStatementInvalid)), findsOneWidget);
    expect(t.takeException(), isNull);

    spy.onAdd = () => Future.error(StateError('disk'));
    await _tap(t, _submit);
    expect(_inSheet(find.byType(LoadFailure)), findsOneWidget);
    expect(t.takeException(), isNull);

    spy.onAdd = () =>
        Future.error(const HypothesisStateError('i1', IdeaStatus.pool));
    await _tap(t, _submit);
    expect(_inSheet(find.byType(StaleNotice)), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  group('kayıt sürerken', () {
    final saved = Hypothesis(
      id: 'h1',
      ideaId: 'i1',
      kind: HypothesisKind.icp,
      statement: 'Kurucular öder',
      createdAt: _now,
    );

    /// Küçük uygulamada sayfayı açar ve kaydı bekleyen hâlde bırakır.
    Future<(_SpyRepository, Completer<Hypothesis>)> start(
      WidgetTester t, {
      int taps = 1,
    }) async {
      final gate = Completer<Hypothesis>();
      final spy = _SpyRepository(null)..onAdd = () => gate.future;
      await pumpBelowScreen(
        t,
        overrides: [experimentRepositoryProvider.overrideWithValue(spy)],
      );
      unawaited(showHypothesisSheet(belowContext(t), 'i1'));
      await t.pumpAndSettle();
      await _tap(t, _kind(HypothesisKind.icp));
      await _type(t, 'Kurucular öder');
      await t.ensureVisible(_submit);
      await t.pumpAndSettle();
      for (var i = 0; i < taps; i++) {
        await t.tap(_submit);
      }
      await t.pump();
      return (spy, gate);
    }

    testWidgets('çift dokunma tek çağrı; İptal ve kaydet pasif', (t) async {
      final (spy, gate) = await start(t, taps: 2);
      expect(spy.calls, 1);
      expect(_enabled(t), isFalse);
      final cancel = find.ancestor(
        of: _inSheet(find.text(_l.cancel)),
        matching: find.byType(TextButton),
      );
      expect(t.widget<TextButton>(cancel).onPressed, isNull);

      gate.complete(saved);
      await t.pumpAndSettle();
      expect(spy.calls, 1);
      expectBelowIntact(t);
    });

    final finishes = <String, void Function(Completer<Hypothesis>)>{
      'başarı': (g) => g.complete(saved),
      'bulunamadı': (g) => g.completeError(const NotFoundError('i1')),
      'beklenmeyen hata': (g) => g.completeError(StateError('disk')),
    };
    for (final MapEntry(key: name, value: finish) in finishes.entries) {
      for (final (how, close) in [
        ('kapanış animasyonunda', closeMidAnimation),
        ('söküldükten sonra', closeFully),
      ]) {
        testWidgets('$name, sayfa $how: alttaki ekran kapanmaz', (t) async {
          final (_, gate) = await start(t);
          await close(t, HypothesisSheet);
          finish(gate);
          await t.pumpAndSettle();
          expectBelowIntact(t);
        });
      }
    }
  });
}

/// Çağrıyı sayar; [onAdd] doluysa gerçek deponun yerine onu koşturur.
class _SpyRepository implements ExperimentRepository {
  _SpyRepository(this._inner);

  final ExperimentRepository? _inner;
  Future<Hypothesis> Function()? onAdd;
  int calls = 0;

  @override
  Future<Hypothesis> addHypothesis({
    required String ideaId,
    required HypothesisKind kind,
    required String statement,
  }) {
    calls++;
    return onAdd?.call() ??
        _inner!.addHypothesis(ideaId: ideaId, kind: kind, statement: statement);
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
