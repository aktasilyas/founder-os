import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:founder_os/app/router.dart';
import 'package:founder_os/domain/brief/research_brief.dart';
import 'package:founder_os/domain/evidence/evidence.dart';
import 'package:founder_os/domain/experiments/decision.dart';
import 'package:founder_os/domain/experiments/experiment.dart';
import 'package:founder_os/domain/ideas/idea_status.dart';
import 'package:founder_os/l10n/app_localizations.dart';
import 'package:founder_os/presentation/common/app_buttons.dart';
import 'package:founder_os/presentation/common/choice_boxes.dart';
import 'package:founder_os/presentation/common/info_row.dart';
import 'package:founder_os/presentation/evidence/evidence_sheet.dart';
import 'package:founder_os/presentation/experiments/decision_choices.dart';
import 'package:founder_os/presentation/experiments/experiment_decision_screen.dart';
import 'package:founder_os/presentation/experiments/experiment_notice_row.dart';
import 'package:founder_os/presentation/experiments/experiment_screen.dart';
import 'package:founder_os/presentation/experiments/experiment_sheet.dart';
import 'package:founder_os/presentation/experiments/go_evidence_picker.dart';
import 'package:founder_os/presentation/experiments/hypothesis_sheet.dart';
import 'package:founder_os/presentation/experiments/result_sheet.dart';
import 'package:founder_os/presentation/ideas/idea_detail_screen.dart';
import 'package:founder_os/presentation/ideas/ideas_screen.dart';

import '../support/app_harness.dart';
import '../support/router_location.dart';

// V1-DENEY-4 uçtan uca: GO fikirden hipoteze, deneye, sonuca, karara ve
// "Projeye dönüştür"e tek oturumda gidilir. GO'dan sonraki her kayıt ekrandan
// yazılır; depo yalnız sonucu okumak için çağrılır. Yakalamadan GO'ya giden
// yol validation_candidacy_flow_test.dart içindedir.

/// 25 saatlik beklemeden sonra saat öğle vaktidir (28 Aralık, 12.00 UTC):
/// kanıt günü UTC gün başı yazılır, gün sınırı testi etkilemesin.
final _start = DateTime.utc(2026, 12, 27, 11);
final _l = lookupAppLocalizations(const Locale('tr'));

const _hypothesis = 'Kurucular aylık ödemeyi kabul eder';
const _metric = 'Ödeme sözü';
const _claim = 'Üç kurucu ödeme sözü verdi';
const _source = 'Görüşme notları';
const _deadline = '30 Aralık 2026';

final Finder _convert = find.byKey(const ValueKey('convert-to-project'));
final Finder _projectIdea = find.byKey(const ValueKey('new-project-idea'));
final Finder _saveDecision = _in<ExperimentDecisionScreen>(
  find.widgetWithText(PrimaryButton, _l.decisionSubmit),
);

Finder _in<T extends Widget>(Finder f) =>
    find.descendant(of: find.byType(T), matching: f);

Finder _choice<T extends Object>(String label) => find.descendant(
  of: find.byType(ChoiceBoxes<T>),
  matching: find.text(label),
);

Finder _option(Decision d) =>
    _in<DecisionChoices>(find.text(_l.experimentDecisionName(d.json)));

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

/// Adımların anları ayrışsın.
void _later(AppHarness h) => h.clock.advance(const Duration(minutes: 1));

/// Fikri depo çağrılarıyla GO'ya getirir ve ayrıntısını açar.
Future<(AppHarness, String)> _openGoIdea(WidgetTester t) async {
  final h = AppHarness(_start);
  final idea = await h.repo.capture(
    title: 'Kalem SDK',
    pitch: 'PDF işaretleme paketi.',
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
  await h.pump(t);
  // Uzun ekran: bölümler tembel listede kurulmuş olsun.
  t.view.physicalSize = const Size(780, 4000);
  unawaited(
    ProviderScope.containerOf(t.element(find.byType(IdeasScreen)))
        .read(routerProvider)
        .push('/fikir/${idea.id}'),
  );
  await t.pumpAndSettle();
  return (h, idea.id);
}

/// Fikir ayrıntısı açık: uyarı [notice], "Projeye dönüştür" etkin, fikir hâlâ
/// `go` ve proje açılmamış.
Future<void> _expectDetail(
  WidgetTester t,
  AppHarness h,
  String ideaId,
  String notice,
) async {
  expect(routerLocation(t), '/fikir/$ideaId');
  expect(find.byType(IdeaDetailScreen), findsOneWidget);
  final row = t.widget<InfoRow>(_in<ExperimentNoticeRow>(find.byType(InfoRow)));
  expect(row.text, notice);
  expect(t.widget<PrimaryButton>(_convert).onPressed, isNotNull);
  final idea = (await t.runAsync(() => h.repo.watchIdea(ideaId).first))!;
  expect(idea.status, IdeaStatus.go);
  expect(h.team.createCalls, isEmpty);
}

Future<void> _addHypothesis(WidgetTester t, AppHarness h) async {
  _later(h);
  await _tap(t, find.byKey(const ValueKey('hypothesis-add')));
  await _tap(
    t,
    _choice<HypothesisKind>(_l.hypothesisKind(HypothesisKind.price.json)),
  );
  await _type(
    t,
    find.byKey(const ValueKey('hypothesis-statement')),
    _hypothesis,
  );
  await _tap(t, _in<HypothesisSheet>(find.text(_l.hypothesisSubmit)));
  expect(find.byType(HypothesisSheet), findsNothing);
}

/// Başarı en az 10, bırakma en çok 3 kişi; son gün 30 Aralık.
Future<void> _addExperiment(WidgetTester t, AppHarness h) async {
  _later(h);
  await _tap(t, find.text(_l.experimentAdd));
  for (final (field, text) in [
    ('method', 'On beş kurucuyla görüş'),
    ('metric', _metric),
    ('unit', 'kişi'),
    ('successValue', '10'),
    ('stopValue', '3'),
  ]) {
    await _type(t, find.byKey(ValueKey('experiment-$field')), text);
  }
  await _tap(
    t,
    _choice<Direction>(_l.experimentDirection(Direction.higherIsBetter.json)),
  );
  await _tap(t, _in<ExperimentSheet>(find.text(_l.experimentDeadlinePick)));
  final ok = MaterialLocalizations.of(t.element(find.byType(DatePickerDialog)))
      .okButtonLabel;
  await _tap(t, _in<DatePickerDialog>(find.text('30')));
  await _tap(t, _in<DatePickerDialog>(find.text(ok)));
  expect(_in<ExperimentSheet>(find.text(_deadline)), findsOneWidget);
  await _tap(t, _in<ExperimentSheet>(find.text(_l.experimentSubmit)));
  expect(find.byType(ExperimentSheet), findsNothing);
}

/// Deney satırından "Deney" ekranını açar ve sonucu yazar.
Future<void> _recordResult(
  WidgetTester t,
  AppHarness h, {
  required String value,
  required ResultSource source,
}) async {
  _later(h);
  await _openExperiment(t);
  await _tap(t, find.widgetWithText(PrimaryButton, _l.experimentResultTitle));
  await _type(t, find.byKey(const ValueKey('result-value')), value);
  await _tap(t, _choice<ResultSource>(_l.experimentResultSource(source.json)));
  await _type(t, find.byKey(const ValueKey('result-ref')), 'Görüşme 3');
  await _tap(t, _in<ResultSheet>(find.text(_l.experimentResultSubmit)));
  expect(find.byType(ResultSheet), findsNothing);
  expect(
    _in<ExperimentScreen>(find.text(_l.experimentResultLine(value, 'kişi'))),
    findsOneWidget,
  );
}

Future<void> _openExperiment(WidgetTester t) async {
  await _tap(t, find.text(_l.experimentMeta(_metric, _deadline)));
  expect(find.byType(ExperimentScreen), findsOneWidget);
}

Future<void> _openDecision(WidgetTester t) async {
  await _tap(
    t,
    _in<ExperimentScreen>(find.widgetWithText(SecondaryButton, _l.decide)),
  );
  expect(find.byType(ExperimentDecisionScreen), findsOneWidget);
}

Future<void> _back<T extends Widget>(WidgetTester t) async {
  await _tap(t, _in<T>(find.byTooltip(_l.back)));
  expect(find.byType(T), findsNothing);
}

/// Açık kanıt sayfasını destekleyen, orta güçte kanıtla doldurup kaydeder.
Future<void> _fillEvidence(WidgetTester t) async {
  expect(find.byType(EvidenceSheet), findsOneWidget);
  await _tap(t, _choice<Polarity>(_l.evidenceSupports));
  await _tap(t, _choice<Strength>(_l.evidenceStrength(Strength.medium.json)));
  await _type(t, find.byKey(const ValueKey('evidence-claim')), _claim);
  await _type(t, find.byKey(const ValueKey('evidence-source')), _source);
  await _tap(t, _in<EvidenceSheet>(find.text(_l.evidenceSubmit)));
  expect(find.byType(EvidenceSheet), findsNothing);
}

Future<void> _typeRationale(WidgetTester t, String text) => _type(
  t,
  _in<ExperimentDecisionScreen>(
    find.byWidgetPredicate(
      (w) =>
          w is TextField &&
          w.decoration?.labelText == _l.decisionRationaleLabel,
    ),
  ),
  text,
);

bool _canSave(WidgetTester t) =>
    t.widget<PrimaryButton>(_saveDecision).onPressed != null;

Decision? _selected(WidgetTester t) =>
    t.widget<DecisionChoices>(find.byType(DecisionChoices)).selected;

/// Fikrin tek deneyinin kararı; verilmediyse null.
Future<ExperimentDecision?> _decision(
  WidgetTester t,
  AppHarness h,
  String ideaId,
) => t.runAsync<ExperimentDecision?>(() async {
  final hypotheses = await h.experiments.watchHypotheses(ideaId).first;
  final experiments = await h.experiments
      .watchExperiments(hypotheses.single.id)
      .first;
  return h.experiments.watchDecision(experiments.single.id).first;
});

/// Fikrin olay kaydındaki hipotez ve deney olayları, yazılış sırasıyla.
Future<List<String>> _experimentEvents(
  WidgetTester t,
  AppHarness h,
  String ideaId,
) async => [
  for (final e in (await t.runAsync(() => h.repo.watchHistory(ideaId).first))!)
    if (e.type.startsWith('hypothesis.') || e.type.startsWith('experiment.'))
      e.type,
];

void main() {
  testWidgets('uçtan uca, Devam: hipotez, deney, gerçek sonuç, kanıt ve karar '
      'ekrandan yazılır; her adımda uyarı değişir, proje sayfası kanıtla '
      'açılır ve gönderilmeden proje oluşmaz', (t) async {
    final (h, id) = await _openGoIdea(t);
    await _expectDetail(t, h, id, _l.experimentNoticeNoHypothesis);

    await _addHypothesis(t, h);
    await _expectDetail(t, h, id, _l.experimentNoticeUntested(_hypothesis));

    await _addExperiment(t, h);
    await _expectDetail(
      t,
      h,
      id,
      _l.experimentNoticeRunning(_deadline, _hypothesis),
    );

    // Başarı eşiğinde: eşitlik eşiği karşılar.
    await _recordResult(t, h, value: '10', source: ResultSource.real);
    await _back<ExperimentScreen>(t);
    await _expectDetail(t, h, id, _l.experimentNoticeSucceeded(_hypothesis));

    // Kanıt yokken "Devam" kapalı; kanıt karar ekranından eklenir.
    _later(h);
    await _openExperiment(t);
    await _openDecision(t);
    expect(find.text(_l.experimentDecisionNoEvidence), findsOneWidget);
    await _tap(
      t,
      _in<GoEvidencePicker>(
        find.widgetWithText(SecondaryButton, _l.evidenceAdd),
      ),
    );
    await _fillEvidence(t);
    await _tap(t, _option(Decision.go));
    expect(_selected(t), Decision.go);
    await _typeRationale(t, 'On kurucu ödeme sözü verdi.');

    // Kanıt seçilmeden kaydedilemez.
    expect(_canSave(t), isFalse);
    await _tap(t, _saveDecision);
    expect(await _decision(t, h, id), isNull);
    await _tap(t, _in<GoEvidencePicker>(find.text(_claim)));
    expect(_canSave(t), isTrue);
    await _tap(t, _saveDecision);
    expect(find.byType(ExperimentDecisionScreen), findsNothing);
    expect((await _decision(t, h, id))?.decision, Decision.go);

    await _back<ExperimentScreen>(t);
    await _expectDetail(t, h, id, _l.experimentNoticeContinued(_hypothesis));

    await _tap(t, _convert);
    expect(
      t.widget<TextField>(_projectIdea).controller!.text,
      contains(
        _l.projectSeedEvidenceLine(
          _l.evidenceSupports,
          _l.evidenceStrength(Strength.medium.json),
          _source,
          _claim,
        ),
      ),
    );
    expect(h.team.createCalls, isEmpty);
    expect(await _experimentEvents(t, h, id), [
      'hypothesis.added',
      'experiment.added',
      'experiment.result_recorded',
      'experiment.decided',
    ]);
    expect(t.takeException(), isNull);
    await h.dispose(t);
  });

  testWidgets('uçtan uca, Bırak: başarısız deney ve bırakma kararı fikri '
      'düşürmez; kurucu gönderince fikre bağlı tek proje açılır', (t) async {
    final (h, id) = await _openGoIdea(t);
    await _addHypothesis(t, h);
    await _addExperiment(t, h);
    await _recordResult(t, h, value: '3', source: ResultSource.real);
    await _back<ExperimentScreen>(t);
    await _expectDetail(t, h, id, _l.experimentNoticeFailed(_hypothesis));

    _later(h);
    await _openExperiment(t);
    await _openDecision(t);
    await _tap(t, _option(Decision.stop));
    await _typeRationale(t, 'Yalnız üç kişi söz verdi.');
    await _tap(t, _saveDecision);
    expect(find.byType(ExperimentDecisionScreen), findsNothing);
    expect((await _decision(t, h, id))?.decision, Decision.stop);

    await _back<ExperimentScreen>(t);
    await _expectDetail(t, h, id, _l.experimentNoticeStopped(_hypothesis));

    await _tap(t, _convert);
    expect(_projectIdea, findsOneWidget);
    expect(h.team.createCalls, isEmpty);
    await _tap(t, find.byKey(const ValueKey('new-project-submit')));
    expect(h.team.createCalls, hasLength(1));
    expect(h.team.createSourceIds, [id]);
    expect(routerLocation(t), '/proje/${h.team.createCalls.single.$1}');
    final idea = (await t.runAsync(() => h.repo.watchIdea(id).first))!;
    expect(idea.status, IdeaStatus.go);
    expect(t.takeException(), isNull);
    await h.dispose(t);
  });

  testWidgets('uçtan uca, sentetik sonuç: eşik geçilse ve uygun kanıt olsa da '
      '"Devam" kapalıdır, dokunmak seçmez ve karar yazılmaz', (t) async {
    final (h, id) = await _openGoIdea(t);
    await _addHypothesis(t, h);
    await _addExperiment(t, h);
    _later(h);
    await _tap(t, find.byKey(const ValueKey('evidence-add')));
    await _fillEvidence(t);
    await _recordResult(t, h, value: '12', source: ResultSource.synthetic);
    await _back<ExperimentScreen>(t);
    await _expectDetail(
      t,
      h,
      id,
      _l.experimentNoticeUnverifiedSuccess(_hypothesis),
    );

    await _openExperiment(t);
    await _openDecision(t);
    // Neden kanıt değil, sonucun gerçek olmamasıdır.
    expect(
      _in<DecisionChoices>(find.text(_l.experimentDecisionNotReal)),
      findsOneWidget,
    );
    expect(find.text(_l.experimentDecisionNoEvidence), findsNothing);
    await _typeRationale(t, 'Eşik geçildi.');
    await _tap(t, _option(Decision.go));
    expect(_selected(t), isNull);
    expect(_canSave(t), isFalse);
    await _tap(t, _saveDecision);
    expect(find.byType(ExperimentDecisionScreen), findsOneWidget);
    expect(await _decision(t, h, id), isNull);
    expect(await _experimentEvents(t, h, id), [
      'hypothesis.added',
      'experiment.added',
      'experiment.result_recorded',
    ]);
    expect(h.team.createCalls, isEmpty);
    expect(t.takeException(), isNull);
    await h.dispose(t);
  });
}
