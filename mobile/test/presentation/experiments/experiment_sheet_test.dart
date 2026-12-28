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
import 'package:founder_os/presentation/common/stale_notice.dart';
import 'package:founder_os/presentation/experiments/experiment_providers.dart';
import 'package:founder_os/presentation/experiments/experiment_sheet.dart';
import 'package:founder_os/presentation/experiments/experiment_text.dart';
import 'package:founder_os/presentation/ideas/idea_detail_screen.dart';
import 'package:founder_os/presentation/ideas/ideas_screen.dart';
import 'package:founder_os/presentation/theme/app_colors.dart';

import '../../support/app_harness.dart';
import '../../support/fixed_clock.dart';
import '../../support/late_close_harness.dart';
import '../../support/router_location.dart';

final _now = DateTime.utc(2026, 12, 28, 12);
final _l = lookupAppLocalizations(const Locale('tr'));

const _textFields = [
  IdeaField.method,
  IdeaField.metric,
  IdeaField.unit,
  IdeaField.successValue,
  IdeaField.stopValue,
];

/// Geçerli bir giriş; "yüksek iyi" yönüyle birlikte kaydedilir.
const _valid = {
  IdeaField.method: 'On kurucuyla görüş',
  IdeaField.metric: 'Ödeme sözü',
  IdeaField.unit: 'kişi',
  IdeaField.successValue: '12,5',
  IdeaField.stopValue: '3',
};

Finder _inSheet(Finder f) =>
    find.descendant(of: find.byType(ExperimentSheet), matching: f);

Finder _field(IdeaField f) => find.byKey(ValueKey('experiment-${f.name}'));

Finder _direction(Direction d) => find.descendant(
  of: find.byType(ChoiceBoxes<Direction>),
  matching: find.text(directionText(_l, d)),
);

Finder _button(String label) => find.ancestor(
  of: _inSheet(find.text(label)),
  matching: find.byType(TextButton),
);

final Finder _submit = _inSheet(find.byType(PrimaryButton));

Future<void> _tap(WidgetTester t, Finder f) async {
  await t.ensureVisible(f);
  await t.pumpAndSettle();
  await t.tap(f);
  await t.pumpAndSettle();
}

Future<void> _type(WidgetTester t, IdeaField f, String text) async {
  await t.enterText(_field(f), text);
  await t.pump();
}

bool _enabled(WidgetTester t) =>
    t.widget<PrimaryButton>(_submit).onPressed != null;

String _text(WidgetTester t, IdeaField f) =>
    t.widget<TextField>(_field(f)).controller!.text;

String? _error(WidgetTester t, IdeaField f) =>
    t.widget<TextField>(_field(f)).decoration!.errorText;

Direction? _selected(WidgetTester t) => t
    .widget<ChoiceBoxes<Direction>>(find.byType(ChoiceBoxes<Direction>))
    .selected;

Future<DatePickerDialog> _openPicker(WidgetTester t) async {
  await _tap(t, _button(_l.experimentDeadlinePick));
  return t.widget<DatePickerDialog>(find.byType(DatePickerDialog));
}

/// Açık seçiciyi [day] ile (boşsa seçili günle) onaylar.
Future<void> _confirmPicker(WidgetTester t, [String? day]) async {
  final dialog = find.byType(DatePickerDialog);
  if (day != null) {
    await t.tap(find.descendant(of: dialog, matching: find.text(day)));
    await t.pumpAndSettle();
  }
  final ok = MaterialLocalizations.of(t.element(dialog)).okButtonLabel;
  await t.tap(find.descendant(of: dialog, matching: find.text(ok)));
  await t.pumpAndSettle();
  expect(dialog, findsNothing);
}

/// Yedi girişi doldurur; [values] metinleri değiştirir. [direction] boşsa yön,
/// [pickDay] false ise gün seçilmez.
Future<void> _fill(
  WidgetTester t, {
  Map<IdeaField, String> values = const {},
  Direction? direction = Direction.higherIsBetter,
  bool pickDay = true,
}) async {
  for (final f in _textFields) {
    await _type(t, f, values[f] ?? _valid[f]!);
  }
  if (direction != null) await _tap(t, _direction(direction));
  if (pickDay) {
    await _openPicker(t);
    await _confirmPicker(t, '30');
  }
}

/// GO fikrin detayını, üstünde deney sayfasıyla açar.
Future<(AppHarness, _SpyRepository, String)> _open(
  WidgetTester t, {
  String? sheetHypothesisId,
}) async {
  final h = AppHarness(_now);
  final ms = _now.millisecondsSinceEpoch;
  await h.db.customStatement(
    'INSERT INTO ideas (id, owner_id, title, importance, status, created_at, '
    'pooled_at, research_started_at, decided_at) '
    "VALUES ('i1', 'local', 'Kalem SDK', 2, ?, ?, ?, ?, ?)",
    [IdeaStatus.go.dbValue, ms, ms, ms, ms],
  );
  final hypothesis = (await t.runAsync(
    () => h.experiments.addHypothesis(
      ideaId: 'i1',
      kind: HypothesisKind.price,
      statement: 'Kurucular öder',
    ),
  ))!;
  final spy = _SpyRepository(h.experiments);
  await h.pump(t, experimentRepo: spy);
  unawaited(
    ProviderScope.containerOf(t.element(find.byType(IdeasScreen)))
        .read(routerProvider)
        .push('/fikir/i1'),
  );
  await t.pumpAndSettle();
  unawaited(
    showExperimentSheet(
      t.element(find.byType(IdeaDetailScreen)),
      sheetHypothesisId ?? hypothesis.id,
    ),
  );
  await t.pumpAndSettle();
  expect(find.byType(ExperimentSheet), findsOneWidget);
  return (h, spy, hypothesis.id);
}

Future<List<Experiment>> _saved(
  WidgetTester t,
  AppHarness h,
  String hypothesisId,
) async => (await t.runAsync(
  () => h.experiments.watchExperiments(hypothesisId).first,
))!;

Future<int> _addedEvents(WidgetTester t, AppHarness h) async =>
    (await t.runAsync(() => h.db.select(h.db.events).get()))!
        .where((e) => e.type == 'experiment.added')
        .length;

Future<void> _expectNothingSaved(
  WidgetTester t,
  AppHarness h,
  String hypothesisId,
) async {
  expect(await _saved(t, h, hypothesisId), isEmpty);
  expect(await _addedEvents(t, h), 0);
}

/// Yazılanlar ve seçimler yerinde mi.
void _expectKept(
  WidgetTester t, {
  Map<IdeaField, String> values = const {},
  Direction direction = Direction.higherIsBetter,
  String day = '30 Aralık 2026',
}) {
  for (final f in _textFields) {
    expect(_text(t, f), values[f] ?? _valid[f], reason: f.name);
  }
  expect(_selected(t), direction);
  expect(_inSheet(find.text(day)), findsOneWidget);
}

void main() {
  group('firstDeadlineDay', () {
    for (final (name, local, utc, expected) in [
      (
        'aynı gün',
        DateTime(2026, 12, 28, 15),
        DateTime.utc(2026, 12, 28, 12),
        DateTime.utc(2026, 12, 28),
      ),
      (
        'yerel gün ileride',
        DateTime(2026, 6, 11, 1),
        DateTime.utc(2026, 6, 10, 22),
        DateTime.utc(2026, 6, 11),
      ),
      (
        'yerel gün geride',
        DateTime(2026, 6, 10, 20),
        DateTime.utc(2026, 6, 11, 1),
        DateTime.utc(2026, 6, 11),
      ),
      (
        'yıl sonu, yerel gün ileride',
        DateTime(2027, 1, 1, 1),
        DateTime.utc(2026, 12, 31, 22),
        DateTime.utc(2027),
      ),
      (
        'yıl sonu, yerel gün geride',
        DateTime(2026, 12, 31, 20),
        DateTime.utc(2027, 1, 1, 1),
        DateTime.utc(2027),
      ),
    ]) {
      test(name, () {
        final day = firstDeadlineDay(local: local, utc: utc);
        expect(day, expected);
        expect(day.isUtc, isTrue);
      });
    }
  });

  testWidgets('metinler ve sınırlar görünür, yön ve gün seçilmemiş gelir', (
    t,
  ) async {
    final (h, _, _) = await _open(t);
    for (final text in [
      'Deney aç',
      'Vazgeç',
      'Yöntem',
      'Ölçüt',
      'Birim',
      'Hangisi iyi?',
      'Yüksek',
      'Düşük',
      'Başarı eşiği',
      'Bırakma eşiği',
      'Son gün',
      'Gün seç',
      'Ölçüt, eşikler ve son gün kaydedilince değişmez.',
      'Deneyi başlat',
    ]) {
      expect(_inSheet(find.text(text)), findsOneWidget, reason: text);
    }
    final fields = {
      for (final f in _textFields) f: t.widget<TextField>(_field(f)),
    };
    expect(fields.map((f, w) => MapEntry(f, w.maxLength)), {
      IdeaField.method: experimentMethodMaxLength,
      IdeaField.metric: experimentMetricMaxLength,
      IdeaField.unit: experimentUnitMaxLength,
      IdeaField.successValue: null,
      IdeaField.stopValue: null,
    });
    for (final f in [IdeaField.successValue, IdeaField.stopValue]) {
      expect(fields[f]!.keyboardType, TextInputType.text);
    }
    expect(_selected(t), isNull);
    expect(_inSheet(find.textContaining('2026')), findsNothing);
    expect(_enabled(t), isFalse);

    await _tap(t, _button(_l.cancel));
    expect(find.byType(ExperimentSheet), findsNothing);
    expect(find.byType(IdeaDetailScreen), findsOneWidget);
    await h.dispose(t);
  });

  for (final (direction, success, stop, successValue, stopValue) in [
    (Direction.higherIsBetter, ' 12,5 ', '-3', 12.5, -3.0),
    (Direction.lowerIsBetter, '2,25', '10,5', 2.25, 10.5),
  ]) {
    testWidgets('kaydetme: ${direction.json}, metinler kırpılır, sayfa '
        'kapanır', (t) async {
      final (h, spy, id) = await _open(t);
      await _fill(
        t,
        direction: direction,
        values: {
          IdeaField.method: '  On kurucuyla görüş \n',
          IdeaField.metric: ' Ödeme sözü ',
          IdeaField.unit: ' kişi ',
          IdeaField.successValue: success,
          IdeaField.stopValue: stop,
        },
      );
      await _tap(t, _submit);

      expect(find.byType(ExperimentSheet), findsNothing);
      expect(find.byType(IdeaDetailScreen), findsOneWidget);
      expect(spy.calls, 1);
      final saved = (await _saved(t, h, id)).single;
      expect(saved.method, 'On kurucuyla görüş');
      expect(saved.metric, 'Ödeme sözü');
      expect(saved.unit, 'kişi');
      expect(saved.direction, direction);
      expect(saved.successValue, successValue);
      expect(saved.stopValue, stopValue);
      expect(saved.deadline.toUtc(), DateTime.utc(2026, 12, 30));
      expect(await _addedEvents(t, h), 1);
      await h.dispose(t);
    });
  }

  testWidgets('280, 120 ve 40 karakterlik metinler kaydedilir', (t) async {
    final (h, _, id) = await _open(t);
    final values = {
      IdeaField.method: 'ş' * 280,
      IdeaField.metric: 'ğ' * 120,
      IdeaField.unit: 'ı' * 40,
    };
    await _fill(t, values: values);
    await _tap(t, _submit);
    expect(find.byType(ExperimentSheet), findsNothing);
    final saved = (await _saved(t, h, id)).single;
    expect(saved.method, values[IdeaField.method]);
    expect(saved.metric, values[IdeaField.metric]);
    expect(saved.unit, values[IdeaField.unit]);
    await h.dispose(t);
  });

  testWidgets('alana sığan ama kod noktası sınırını aşan emoji alan hatası '
      'verir', (t) async {
    final (h, _, id) = await _open(t);
    // Aile emojisi: bir görünen karakter, yedi kod noktası.
    final text = '\u{1F468}\u200D\u{1F469}\u200D\u{1F467}\u200D\u{1F466}' * 6;
    await _fill(t, values: {IdeaField.unit: text});
    expect(_text(t, IdeaField.unit), text);
    await _tap(t, _submit);
    expect(
      _error(t, IdeaField.unit),
      'Birim 1–40 karakter olmalı; denetim karakteri içeremez.',
    );
    await _expectNothingSaved(t, h, id);
    await h.dispose(t);
  });

  group('son gün', () {
    testWidgets('seçicinin sınırları; seçilen gün yazılır ve seçiciye geri '
        'gelir', (t) async {
      final (h, _, _) = await _open(t);
      var picker = await _openPicker(t);
      expect(picker.firstDate, DateTime(2026, 12, 28));
      expect(picker.lastDate, DateTime(2027, 12, 28));
      expect(picker.initialDate, DateTime(2026, 12, 28));
      await _confirmPicker(t, '30');
      expect(_inSheet(find.text('30 Aralık 2026')), findsOneWidget);
      expect(_button('Gün seç'), findsOneWidget);

      picker = await _openPicker(t);
      expect(picker.initialDate, DateTime(2026, 12, 30));
      // Vazgeçilen seçici eski günü bozmaz.
      Navigator.of(t.element(find.byType(DatePickerDialog))).pop();
      await t.pumpAndSettle();
      expect(_inSheet(find.text('30 Aralık 2026')), findsOneWidget);
      await h.dispose(t);
    });

    testWidgets('sayfa açıkken geçmişte kalan gün: hata, kayıt yok; seçici '
        'ilk günden açılır', (t) async {
      final (h, _, id) = await _open(t);
      await _fill(t);
      h.clock.advance(const Duration(days: 4));
      await _tap(t, _submit);

      final error = _inSheet(find.text('Son gün bugünden önce olamaz.'));
      expect(error, findsOneWidget);
      expect(
        t.widget<Text>(error).style!.color,
        AppColors.of(t.element(error)).statusNoGoFg,
      );
      _expectKept(t);
      await _expectNothingSaved(t, h, id);

      final picker = await _openPicker(t);
      expect(t.takeException(), isNull);
      expect(picker.firstDate, DateTime(2027));
      expect(picker.initialDate, DateTime(2027));
      await _confirmPicker(t);
      expect(error, findsNothing);
      await _tap(t, _submit);
      expect(
        (await _saved(t, h, id)).single.deadline.toUtc(),
        DateTime.utc(2027),
      );
      await h.dispose(t);
    });

    testWidgets('saat geri alınınca son günü aşan seçim son güne çekilir', (
      t,
    ) async {
      final (h, _, _) = await _open(t);
      await _openPicker(t);
      Navigator.of(t.element(find.byType(DatePickerDialog)))
          .pop(DateTime(2027, 12, 28));
      await t.pumpAndSettle();
      expect(_inSheet(find.text('28 Aralık 2027')), findsOneWidget);

      h.clock.advance(const Duration(days: -10));
      final picker = await _openPicker(t);
      expect(t.takeException(), isNull);
      expect(picker.lastDate, DateTime(2027, 12, 18));
      expect(picker.initialDate, DateTime(2027, 12, 18));
      await h.dispose(t);
    });
  });

  group('eksik giriş: düğme pasif, depo çağrısı yok:', () {
    Future<void> expectDisabled(WidgetTester t, _SpyRepository spy) async {
      expect(_enabled(t), isFalse);
      await _tap(t, _submit);
      expect(spy.calls, 0);
    }

    for (final f in _textFields) {
      testWidgets(f.name, (t) async {
        final (h, spy, id) = await _open(t);
        await _fill(t);
        expect(_enabled(t), isTrue);
        for (final empty in ['', '   ']) {
          await _type(t, f, empty);
          await expectDisabled(t, spy);
        }
        await _type(t, f, _valid[f]!);
        expect(_enabled(t), isTrue);
        await _expectNothingSaved(t, h, id);
        await h.dispose(t);
      });
    }

    testWidgets('yön', (t) async {
      final (h, spy, id) = await _open(t);
      await _fill(t, direction: null);
      await expectDisabled(t, spy);
      await _expectNothingSaved(t, h, id);
      await h.dispose(t);
    });

    testWidgets('gün', (t) async {
      final (h, spy, id) = await _open(t);
      await _fill(t, pickDay: false);
      await expectDisabled(t, spy);
      await _expectNothingSaved(t, h, id);
      await h.dispose(t);
    });
  });

  for (final (success, stop) in [
    ('1.000', '3'),
    ('12,5', 'abc'),
    ('abc', '1.000'),
  ]) {
    testWidgets('sayı hatası: "$success" ve "$stop"', (t) async {
      final (h, spy, id) = await _open(t);
      final values = {
        IdeaField.successValue: success,
        IdeaField.stopValue: stop,
      };
      await _fill(t, values: values);
      await _tap(t, _submit);

      String? expected(String text) => text == '1.000' || text == 'abc'
          ? 'Geçerli bir sayı yaz; ondalık için virgül kullan, nokta kullanma.'
          : null;
      expect(_error(t, IdeaField.successValue), expected(success));
      expect(_error(t, IdeaField.stopValue), expected(stop));
      expect(spy.calls, 0);
      _expectKept(t, values: values);
      expect(_enabled(t), isTrue);

      // Bir alan değişince bütün hatalar silinir.
      await _type(t, IdeaField.metric, 'Ödeme');
      expect(_error(t, IdeaField.successValue), isNull);
      expect(_error(t, IdeaField.stopValue), isNull);
      await _expectNothingSaved(t, h, id);
      await h.dispose(t);
    });
  }

  for (final (direction, success, stop, name) in [
    (Direction.higherIsBetter, '5', '5', 'eşit'),
    (Direction.higherIsBetter, '5', '5,5', 'ters'),
    (Direction.lowerIsBetter, '5', '5', 'eşit'),
    (Direction.lowerIsBetter, '5,5', '5', 'ters'),
  ]) {
    testWidgets('eşik sırası: ${direction.json}, $name', (t) async {
      final (h, _, id) = await _open(t);
      final values = {
        IdeaField.successValue: success,
        IdeaField.stopValue: stop,
      };
      await _fill(t, direction: direction, values: values);
      await _tap(t, _submit);

      expect(
        _error(t, IdeaField.stopValue),
        'Bırakma eşiği başarı eşiğinden kötü olmalı.',
      );
      expect(_error(t, IdeaField.successValue), isNull);
      _expectKept(t, values: values, direction: direction);
      await _expectNothingSaved(t, h, id);

      // Yön değişince de hata silinir.
      await _tap(
        t,
        _direction(Direction.values.firstWhere((d) => d != direction)),
      );
      expect(_error(t, IdeaField.stopValue), isNull);
      await h.dispose(t);
    });
  }

  for (final (field, message) in [
    (
      IdeaField.method,
      'Yöntem 1–280 karakter olmalı; denetim karakteri içeremez.',
    ),
    (
      IdeaField.metric,
      'Ölçüt 1–120 karakter olmalı; denetim karakteri içeremez.',
    ),
    (IdeaField.unit, 'Birim 1–40 karakter olmalı; denetim karakteri içeremez.'),
  ]) {
    testWidgets('denetim karakteri: ${field.name}', (t) async {
      final (h, _, id) = await _open(t);
      final values = {field: 'ki\u0001şi'};
      await _fill(t, values: values);
      await _tap(t, _submit);

      for (final f in _textFields) {
        expect(_error(t, f), f == field ? message : isNull, reason: f.name);
      }
      _expectKept(t, values: values);
      await _expectNothingSaved(t, h, id);

      await _type(t, field, 'kişi');
      expect(_error(t, field), isNull);
      await _tap(t, _submit);
      expect(await _saved(t, h, id), hasLength(1));
      await h.dispose(t);
    });
  }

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

  testWidgets('olmayan hipotez: sayfa kapanır, /fikirler açılır', (t) async {
    final (h, spy, id) = await _open(t, sheetHypothesisId: 'yok');
    await _fill(t);
    await _tap(t, _submit);
    expect(spy.calls, 1);
    expect(find.byType(ExperimentSheet), findsNothing);
    expect(find.byType(IdeaDetailScreen), findsNothing);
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
      spy.onAdd = () => Future.error(error);
      await _fill(t);
      await _tap(t, _submit);
      expect(_inSheet(find.byType(LoadFailure)), findsOneWidget);
      expect(find.text(_l.unexpectedError('experiment-add')), findsOneWidget);

      spy.onAdd = null;
      await _tap(t, _inSheet(find.text(_l.refresh)));
      expect(find.byType(LoadFailure), findsNothing);
      await _tap(t, _submit);
      expect(find.byType(ExperimentSheet), findsNothing);
      expect(await _saved(t, h, id), hasLength(1));
      await h.dispose(t);
    });
  }

  /// Küçük uygulamada, alttaki ekranın üstünde sayfayı açar.
  Future<_SpyRepository> openBelow(WidgetTester t) async {
    final spy = _SpyRepository(null);
    await pumpBelowScreen(
      t,
      overrides: [
        experimentRepositoryProvider.overrideWithValue(spy),
        clockProvider.overrideWithValue(FixedClock(_now)),
      ],
    );
    unawaited(showExperimentSheet(belowContext(t), 'h1'));
    await t.pumpAndSettle();
    return spy;
  }

  testWidgets('320 genişlik ve metin 2.0: taşma yok', (t) async {
    t.view.physicalSize = const Size(640, 1136);
    t.view.devicePixelRatio = 2;
    addTearDown(t.view.reset);
    t.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    final spy = await openBelow(t);
    expect(t.takeException(), isNull);

    await _fill(
      t,
      values: {
        IdeaField.method: 'Uzun ' * 50,
        IdeaField.successValue: 'abc',
        IdeaField.stopValue: '1.000',
      },
    );
    expect(_inSheet(find.text('30 Aralık 2026')), findsOneWidget);
    await _tap(t, _submit);
    expect(_error(t, IdeaField.successValue), isNotNull);
    expect(_error(t, IdeaField.stopValue), isNotNull);
    expect(t.takeException(), isNull);

    await _type(t, IdeaField.successValue, '5');
    await _type(t, IdeaField.stopValue, '3');
    for (final field in [
      IdeaField.method,
      IdeaField.metric,
      IdeaField.unit,
      IdeaField.stopValue,
    ]) {
      spy.onAdd = () => Future.error(ValidationError(field));
      await _tap(t, _submit);
      expect(_error(t, field), isNotNull, reason: field.name);
      expect(t.takeException(), isNull);
    }

    spy.onAdd = () => Future.error(const ValidationError(IdeaField.deadline));
    await _tap(t, _submit);
    expect(_inSheet(find.text(_l.experimentDeadlineInvalid)), findsOneWidget);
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
    final saved = Experiment(
      id: 'e1',
      hypothesisId: 'h1',
      method: 'On kurucuyla görüş',
      metric: 'Ödeme sözü',
      unit: 'kişi',
      direction: Direction.higherIsBetter,
      successValue: 12.5,
      stopValue: 3,
      deadline: DateTime.utc(2026, 12, 30),
      createdAt: _now,
    );

    /// Sayfayı doldurur ve kaydı bekleyen hâlde bırakır.
    Future<(_SpyRepository, Completer<Experiment>)> start(
      WidgetTester t, {
      int taps = 1,
    }) async {
      final gate = Completer<Experiment>();
      final spy = await openBelow(t);
      spy.onAdd = () => gate.future;
      await _fill(t);
      await t.ensureVisible(_submit);
      await t.pumpAndSettle();
      for (var i = 0; i < taps; i++) {
        await t.tap(_submit);
      }
      await t.pump();
      return (spy, gate);
    }

    testWidgets('çift dokunma tek çağrı; Vazgeç, Gün seç ve kaydet pasif', (
      t,
    ) async {
      final (spy, gate) = await start(t, taps: 2);
      expect(spy.calls, 1);
      expect(_enabled(t), isFalse);
      for (final label in [_l.cancel, _l.experimentDeadlinePick]) {
        expect(t.widget<TextButton>(_button(label)).onPressed, isNull);
      }

      gate.complete(saved);
      await t.pumpAndSettle();
      expect(spy.calls, 1);
      expectBelowIntact(t);
    });

    final finishes = <String, void Function(Completer<Experiment>)>{
      'başarı': (g) => g.complete(saved),
      'bulunamadı': (g) => g.completeError(const NotFoundError('h1')),
      'alan hatası': (g) =>
          g.completeError(const ValidationError(IdeaField.deadline)),
      'beklenmeyen hata': (g) => g.completeError(StateError('disk')),
    };
    for (final MapEntry(key: name, value: finish) in finishes.entries) {
      for (final (how, close) in [
        ('kapanış animasyonunda', closeMidAnimation),
        ('söküldükten sonra', closeFully),
      ]) {
        testWidgets('$name, sayfa $how: alttaki ekran kapanmaz', (t) async {
          final (_, gate) = await start(t);
          await close(t, ExperimentSheet);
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
  Future<Experiment> Function()? onAdd;
  int calls = 0;

  @override
  Future<Experiment> addExperiment({
    required String hypothesisId,
    required String method,
    required String metric,
    required String unit,
    required Direction direction,
    required double successValue,
    required double stopValue,
    required DateTime deadline,
  }) {
    calls++;
    return onAdd?.call() ??
        _inner!.addExperiment(
          hypothesisId: hypothesisId,
          method: method,
          metric: metric,
          unit: unit,
          direction: direction,
          successValue: successValue,
          stopValue: stopValue,
          deadline: deadline,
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
