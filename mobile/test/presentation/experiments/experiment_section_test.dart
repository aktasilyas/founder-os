import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:founder_os/app/router.dart';
import 'package:founder_os/domain/experiments/experiment.dart';
import 'package:founder_os/domain/experiments/experiment_repository.dart';
import 'package:founder_os/domain/ideas/idea_status.dart';
import 'package:founder_os/l10n/app_localizations.dart';
import 'package:founder_os/presentation/common/app_buttons.dart';
import 'package:founder_os/presentation/common/load_failure.dart';
import 'package:founder_os/presentation/evidence/evidence_section.dart';
import 'package:founder_os/presentation/experiments/experiment_providers.dart';
import 'package:founder_os/presentation/experiments/experiment_section.dart';
import 'package:founder_os/presentation/experiments/hypothesis_sheet.dart';
import 'package:founder_os/presentation/ideas/idea_detail_screen.dart';
import 'package:founder_os/presentation/ideas/ideas_screen.dart';
import 'package:founder_os/presentation/ideas/widgets/history_list.dart';
import 'package:founder_os/presentation/theme/app_theme.dart';

import '../../support/app_harness.dart';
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
}

/// Yalnız hipotez akışını veren depo; öteki çağrılar beklenmez.
class _FakeRepository implements ExperimentRepository {
  _FakeRepository(this._hypotheses);

  final Stream<List<Hypothesis>> Function() _hypotheses;

  @override
  Stream<List<Hypothesis>> watchHypotheses(String ideaId) => _hypotheses();

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError(invocation.memberName.toString());
}
