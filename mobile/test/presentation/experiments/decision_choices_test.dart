import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:founder_os/domain/brief/research_brief.dart';
import 'package:founder_os/domain/evidence/evidence.dart';
import 'package:founder_os/domain/experiments/decision.dart';
import 'package:founder_os/domain/experiments/decision_options.dart';
import 'package:founder_os/domain/experiments/experiment.dart';
import 'package:founder_os/domain/ideas/idea_status.dart';
import 'package:founder_os/presentation/experiments/decision_choices.dart';
import 'package:founder_os/presentation/theme/app_colors.dart';
import 'package:founder_os/presentation/theme/app_metrics.dart';

import '../../support/pump_app.dart';

final _created = DateTime.utc(2026, 12, 1, 12);
final _now = DateTime.utc(2026, 12, 3, 12);

/// Başarı 10, bırakma 3, son gün 8 Aralık. [value] null ise sonuç yok.
DecisionOptions _options({
  double? value = 10,
  ResultSource source = ResultSource.real,
  IdeaStatus ideaStatus = IdeaStatus.go,
  bool withEvidence = true,
  DateTime? now,
}) => decisionOptions(
  experiment: Experiment(
    id: 'x1',
    hypothesisId: 'h1',
    method: 'Görüşme',
    metric: 'Ödeme sözü',
    unit: 'kişi',
    direction: Direction.higherIsBetter,
    successValue: 10,
    stopValue: 3,
    deadline: DateTime.utc(2026, 12, 8),
    createdAt: _created,
    resultValue: value,
    resultSource: value == null ? null : source,
    resultRef: value == null ? null : 'görüşme notu',
    resultRecordedAt: value == null ? null : DateTime.utc(2026, 12, 2),
  ),
  ideaId: 'i1',
  ideaStatus: ideaStatus,
  evidence: [
    if (withEvidence)
      Evidence(
        id: 'e1',
        ideaId: 'i1',
        kind: EvidenceKind.manual,
        polarity: Polarity.supports,
        strength: Strength.strong,
        claim: 'Kurucular ödüyor',
        sourceRef: 'görüşme notu',
        observedAt: _created,
        briefSuggestionId: null,
        createdAt: _created,
      ),
  ],
  now: now ?? _now,
);

/// Saat deneyin kaydından geri: dört karar da kapalı.
DecisionOptions _allClosed() =>
    _options(now: _created.subtract(const Duration(days: 1)));

const _names = {
  Decision.go: 'Devam',
  Decision.pivot: 'Pivot',
  Decision.stop: 'Bırak',
  Decision.riskProceed: 'Riskle ilerle',
};

const _descriptions = {
  Decision.go: 'Gerçek sonuç eşiği geçti ve kanıtla destekleniyor.',
  Decision.pivot: 'Bu hipotezi bırakıp yenisini yaz.',
  Decision.stop: "Bu hipotezin peşini bırak. Fikir Go'da kalır.",
  Decision.riskProceed:
      'Doğrulanmadan ilerle. Doğrulanmış sayılmaz; bu deneyde sonradan '
      'Devam seçilemez.',
};

const _clock = 'Telefonun saati deneyin kaydından geri. Saati düzelt.';
const _noResult = 'Önce sonucu yaz.';
const _belowThreshold = 'Sonuç başarı eşiğini karşılamıyor.';
const _notReal = 'Sonuç gerçek olarak işaretlenmemiş.';
const _ideaNotGo = 'Fikir artık Go durumunda değil.';
const _noEvidence = 'Uygun kanıt yok.';
const _notDue = 'Sonuç yazılınca ya da son gün geçince açılır.';

Future<void> _pump(
  WidgetTester t,
  DecisionOptions options, {
  Decision? selected,
  ValueChanged<Decision>? onChanged,
  double textScale = 1,
}) => pumpApp(
  t,
  Builder(
    builder: (context) => MediaQuery(
      data: MediaQuery.of(context)
          .copyWith(textScaler: TextScaler.linear(textScale)),
      child: SingleChildScrollView(
        child: DecisionChoices(
          options: options,
          selected: selected,
          onChanged: onChanged ?? (_) {},
        ),
      ),
    ),
  ),
);

Finder _box(Decision d) =>
    find.ancestor(of: find.text(_names[d]!), matching: find.byType(InkWell));

/// Kutudaki metinler, yukarıdan aşağı.
List<String> _texts(WidgetTester t, Decision d) => [
  for (final text in t.widgetList<Text>(
    find.descendant(of: _box(d), matching: find.byType(Text)),
  ))
    text.data!,
];

Color? _textColor(WidgetTester t, Decision d, String text) => t
    .widget<Text>(find.descendant(of: _box(d), matching: find.text(text)))
    .style
    ?.color;

/// Kutunun zemini ve kenarı.
(Color?, Color) _look(WidgetTester t, Decision d) {
  final m = t.widget<Material>(
    find.ancestor(of: _box(d), matching: find.byType(Material)).first,
  );
  return (m.color, (m.shape! as RoundedRectangleBorder).side.color);
}

AppColors _colors(WidgetTester t) =>
    AppColors.of(t.element(find.byType(DecisionChoices)));

SemanticsNode _node(WidgetTester t, Decision d) =>
    t.getSemantics(find.text(_names[d]!));

void _expectNode(
  WidgetTester t,
  Decision d, {
  required bool enabled,
  bool selected = false,
  String? reason,
}) => expect(
  _node(t, d),
  isSemantics(
    label: [_names[d]!, _descriptions[d]!, ?reason].join('\n'),
    isButton: true,
    hasEnabledState: true,
    isEnabled: enabled,
    isSelected: selected,
    hasTapAction: enabled,
  ),
  reason: d.name,
);

void main() {
  testWidgets('dört karar sırayla, adı ve açıklamasıyla; nedensiz', (t) async {
    await _pump(t, _options());
    Rect? previous;
    for (final d in _names.keys) {
      expect(_texts(t, d), [_names[d], _descriptions[d]]);
      final box = t.getRect(_box(d));
      expect(box.width, t.getSize(find.byType(DecisionChoices)).width);
      expect(box.height, greaterThanOrEqualTo(AppSpacing.minTouch));
      if (previous != null) expect(box.top - previous.bottom, AppSpacing.s);
      previous = box;
      // Metin sola dayalıdır.
      expect(
        t.getTopLeft(find.text(_names[d]!)).dx,
        t.getTopLeft(find.text(_descriptions[d]!)).dx,
      );
    }
    expect(find.byType(InkWell), findsNWidgets(4));
  });

  testWidgets('açık kutuya dokunuş kararı bir kez bildirir', (t) async {
    final taps = <Decision>[];
    await _pump(t, _options(), onChanged: taps.add);
    for (final (i, d) in Decision.values.indexed) {
      await t.tap(_box(d));
      expect(taps, Decision.values.take(i + 1));
    }
  });

  group('kapalı kutu nedenini söyler, dokunuşu bildirmez', () {
    final cases = <(String, DecisionOptions, Map<Decision, String>)>[
      (
        'sonuçsuz',
        _options(value: null),
        {
          Decision.go: _noResult,
          Decision.pivot: _noResult,
          Decision.stop: _notDue,
        },
      ),
      ('eşik altı', _options(value: 5), {Decision.go: _belowThreshold}),
      (
        'sentetik',
        _options(source: ResultSource.synthetic),
        {Decision.go: _notReal},
      ),
      (
        'fikir Go değil',
        _options(ideaStatus: IdeaStatus.parked),
        {Decision.go: _ideaNotGo},
      ),
      ('kanıtsız', _options(withEvidence: false), {Decision.go: _noEvidence}),
      (
        'saati geri',
        _allClosed(),
        {for (final d in Decision.values) d: _clock},
      ),
    ];
    for (final (name, options, reasons) in cases) {
      testWidgets(name, (t) async {
        final handle = t.ensureSemantics();
        final taps = <Decision>[];
        await _pump(t, options, onChanged: taps.add);
        for (final d in Decision.values) {
          final reason = reasons[d];
          expect(_texts(t, d), [_names[d], _descriptions[d], ?reason]);
          _expectNode(t, d, enabled: reason == null, reason: reason);
          // Dokunuş ve ekran okuyucunun etkinleştirmesi.
          await t.tap(_box(d));
          t.binding.performSemanticsAction(
            SemanticsActionEvent(
              type: SemanticsAction.tap,
              viewId: t.view.viewId,
              nodeId: _node(t, d).id,
            ),
          );
          await t.pump();
        }
        expect(taps, [
          for (final d in Decision.values)
            if (!reasons.containsKey(d)) ...[d, d],
        ]);
        handle.dispose();
      });
    }
  });

  testWidgets('kapalı kutunun adı soluk, açıklaması ve nedeni ikincil', (
    t,
  ) async {
    await _pump(t, _allClosed());
    final c = _colors(t);
    for (final d in Decision.values) {
      expect(_look(t, d), (c.bgField, c.bgField));
      expect(_textColor(t, d, _names[d]!), c.textMuted);
      expect(_textColor(t, d, _descriptions[d]!), c.textSecondary);
      expect(_textColor(t, d, _clock), c.textSecondary);
    }
  });

  testWidgets('yalnız seçili kutu seçilidir ve her kararda aynı renktedir', (
    t,
  ) async {
    final handle = t.ensureSemantics();
    for (final selected in Decision.values) {
      await _pump(t, _options(), selected: selected);
      final c = _colors(t);
      for (final d in Decision.values) {
        final isSelected = d == selected;
        _expectNode(t, d, enabled: true, selected: isSelected);
        expect(
          _look(t, d),
          isSelected ? (c.statusResearchBg, c.accent) : (c.bgCard, c.line),
        );
        expect(
          _textColor(t, d, _names[d]!),
          isSelected ? c.statusResearchFg : c.textSecondary,
        );
      }
    }
    handle.dispose();
  });

  testWidgets('seçim boşken hiçbir kutu seçili değildir', (t) async {
    final handle = t.ensureSemantics();
    await _pump(t, _options());
    final c = _colors(t);
    for (final d in Decision.values) {
      _expectNode(t, d, enabled: true);
      expect(_look(t, d), (c.bgCard, c.line));
    }
    handle.dispose();
  });

  testWidgets('seçili diye verilen kapalı karar seçili görünmez, okunmaz', (
    t,
  ) async {
    final handle = t.ensureSemantics();
    for (final selected in Decision.values) {
      await _pump(t, _allClosed(), selected: selected);
      final c = _colors(t);
      for (final d in Decision.values) {
        _expectNode(t, d, enabled: false, reason: _clock);
        expect(_look(t, d), (c.bgField, c.bgField));
      }
    }
    handle.dispose();
  });

  testWidgets('320 genişlikte, metin 2.0 ölçekte dört kapalı kutu taşmaz', (
    t,
  ) async {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(320, 640);
    addTearDown(t.view.reset);
    await _pump(t, _allClosed(), textScale: 2);
    expect(t.takeException(), isNull);
    for (final d in Decision.values) {
      final box = t.getRect(_box(d));
      expect(box.width, 320);
      final texts = find.descendant(
        of: _box(d),
        matching: find.byType(RichText),
      );
      expect(texts, findsNWidgets(3));
      for (final e in texts.evaluate()) {
        final p = e.renderObject! as RenderParagraph;
        final rect = p.localToGlobal(Offset.zero) & p.size;
        expect(box.expandToInclude(rect), box);
        expect(p.maxLines, isNull);
        expect(p.didExceedMaxLines, isFalse);
      }
    }
  });
}
