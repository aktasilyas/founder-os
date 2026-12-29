import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:founder_os/app/router.dart';
import 'package:founder_os/domain/brief/brief_repository.dart';
import 'package:founder_os/domain/brief/research_brief.dart';
import 'package:founder_os/domain/evidence/evidence.dart';
import 'package:founder_os/domain/evidence/evidence_repository.dart';
import 'package:founder_os/domain/experiments/decision.dart';
import 'package:founder_os/domain/experiments/experiment.dart';
import 'package:founder_os/domain/experiments/experiment_repository.dart';
import 'package:founder_os/domain/ideas/idea_status.dart';
import 'package:founder_os/domain/ideas/project_seed.dart';
import 'package:founder_os/domain/team/team_errors.dart';
import 'package:founder_os/presentation/team/project_detail_screen.dart';
import 'package:founder_os/l10n/app_localizations.dart';
import 'package:founder_os/presentation/common/info_row.dart';
import 'package:founder_os/presentation/common/status_tag.dart';
import 'package:founder_os/presentation/experiments/experiment_notice_row.dart';
import 'package:founder_os/presentation/ideas/ideas_screen.dart';
import 'package:founder_os/presentation/theme/app_metrics.dart';

import '../../support/app_harness.dart';
import '../../support/brief_fixture.dart';
import '../../support/evidence_fixture.dart';
import '../../support/fake_evidence.dart';
import '../../support/team_projects.dart';
import '../../support/router_location.dart';

final _start = DateTime(2026, 11, 28, 12).toUtc();
const _title = 'Kalem SDK';
const _pitch = 'PDF işaretleme paketi.';
const _rationale = 'Orta kesim boş.';
const _summary = 'Orta kesimde fiyatı açık yazan kimse yok.';

final _button = find.byKey(const ValueKey('convert-to-project'));
final _goTo = find.byKey(const ValueKey('go-to-project'));
final _name = find.byKey(const ValueKey('new-project-name'));
final _ideaField = find.byKey(const ValueKey('new-project-idea'));
final _submit = find.byKey(const ValueKey('new-project-submit'));

enum _Brief { none, pending, accepted }

/// Havuza girer, 25 saat sonra araştırmaya alınır; [brief] gelir, sonra
/// [verdict] kararı verilir. Kimliği döner.
Future<String> _decided(
  AppHarness h, {
  Verdict verdict = Verdict.go,
  _Brief brief = _Brief.accepted,
  String title = _title,
}) async {
  final idea = await h.repo.capture(
    title: title,
    pitch: _pitch,
    importance: Importance.high,
  );
  h.clock.advance(const Duration(hours: 25));
  await h.repo.startResearch(idea.id);
  if (brief != _Brief.none) {
    final submitted = await h.briefs.submit(
      briefJson(idea.id),
      via: ImportVia.clipboard,
    ) as Submitted;
    if (brief == _Brief.accepted) {
      await h.briefs.accept(submitted.suggestionId);
    }
  }
  await h.repo.decide(
    idea.id,
    verdict: verdict,
    rationale: _rationale,
    rejectedAlternative: verdict == Verdict.go ? 'Önce başka fikir' : null,
    revisitAt: verdict == Verdict.parked ? DateTime.utc(2027, 1, 12) : null,
    overrideReason: 'Test',
  );
  return idea.id;
}

Future<void> _open(WidgetTester t, AppHarness h, String id) async {
  await h.pump(t);
  unawaited(
    ProviderScope.containerOf(t.element(find.byType(IdeasScreen)))
        .read(routerProvider)
        .push('/fikir/$id'),
  );
  await t.pumpAndSettle();
}

/// [_open] gibi, kanıt deposu [repo] ile.
Future<void> _openWithEvidence(
  WidgetTester t,
  AppHarness h,
  String id,
  EvidenceRepository repo,
) async {
  await h.pump(t, evidenceRepo: repo);
  unawaited(
    ProviderScope.containerOf(t.element(find.byType(IdeasScreen)))
        .read(routerProvider)
        .push('/fikir/$id'),
  );
  await t.pumpAndSettle();
}

String _text(WidgetTester t, Finder f) =>
    t.widget<TextField>(f).controller!.text;

final _notice = find.byType(ExperimentNoticeRow);
final _noticeRow = find.descendant(of: _notice, matching: find.byType(InfoRow));

(String, StatusTone) _noticeOf(WidgetTester t) {
  final row = t.widget<InfoRow>(_noticeRow);
  return (row.text, row.tone);
}

/// Deney deposu [repo] ile açar. Deney bölümünün göstergesi dönebildiği için
/// ekranın durulması beklenmez.
Future<void> _openWithExperiments(
  WidgetTester t,
  AppHarness h,
  String id,
  ExperimentRepository repo,
) async {
  await h.pump(t, experimentRepo: repo);
  unawaited(
    ProviderScope.containerOf(t.element(find.byType(IdeasScreen)))
        .read(routerProvider)
        .push('/fikir/$id'),
  );
  await _pumpFrames(t);
}

Future<void> _pumpFrames(WidgetTester t) async {
  for (var i = 0; i < 12; i++) {
    await t.pump(const Duration(milliseconds: 50));
  }
}

/// Yalnız hipotez okumasını veren depo.
class _HypothesesOnly implements ExperimentRepository {
  _HypothesesOnly(this._hypotheses);

  final Stream<List<Hypothesis>> Function() _hypotheses;

  @override
  Stream<List<Hypothesis>> watchHypotheses(String ideaId) => _hypotheses();

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError(invocation.memberName.toString());
}

void main() {
  final l = lookupAppLocalizations(const Locale('tr'));

  testWidgets('go fikirde düğme sayfayı fikir, gerekçe ve kabul edilmiş '
      'araştırma özetiyle doldurur; 390 px taşmaz', (t) async {
    final h = AppHarness(_start);
    final id = await _decided(h);
    await _open(t, h, id);

    expect(find.text(l.convertToProject), findsOneWidget);
    await t.tap(_button);
    await t.pumpAndSettle();

    expect(_text(t, _name), _title);
    expect(
      _text(t, _ideaField),
      '$_title\n\n$_pitch\n\n'
      '${l.projectSeedRationale(_rationale)}\n\n'
      '${l.projectSeedBriefSummary(_summary)}',
    );
    expect(t.takeException(), isNull);
    // Kurucu göndermeden proje açılmaz.
    expect(h.team.createCalls, isEmpty);
    await h.dispose(t);
  });

  testWidgets('kurucu gönderince proje açılır ve proje ekranına gidilir', (
    t,
  ) async {
    final h = AppHarness(_start);
    final id = await _decided(h);
    await _open(t, h, id);
    await t.tap(_button);
    await t.pumpAndSettle();
    await t.enterText(_name, 'Kalem');
    await t.pumpAndSettle();
    await t.tap(_submit);
    await t.pumpAndSettle();

    expect(h.team.createCalls, hasLength(1));
    final (pid, name, idea, reason) = h.team.createCalls.single;
    expect((pid, name, reason), ('kalem', 'Kalem', null));
    expect(h.team.createSourceIds, [id]);
    expect(idea, contains(l.projectSeedRationale(_rationale)));
    expect(routerLocation(t), '/proje/kalem');
    await h.dispose(t);
  });

  testWidgets('bekleyen dosyanın özeti alınmaz', (t) async {
    final h = AppHarness(_start);
    final id = await _decided(h, brief: _Brief.pending);
    await _open(t, h, id);
    await t.tap(_button);
    await t.pumpAndSettle();
    expect(
      _text(t, _ideaField),
      '$_title\n\n$_pitch\n\n${l.projectSeedRationale(_rationale)}',
    );
    await h.dispose(t);
  });

  testWidgets('dosyasız go fikirde metin özetsiz', (t) async {
    final h = AppHarness(_start);
    final id = await _decided(h, brief: _Brief.none);
    await _open(t, h, id);
    await t.tap(_button);
    await t.pumpAndSettle();
    expect(_text(t, _ideaField), isNot(contains(_summary)));
    await h.dispose(t);
  });

  testWidgets('iki yönde kanıt güç sırasıyla metnin sonuna gelir; adresin '
      'yolu ve sorgusu yazılmaz', (t) async {
    final h = AppHarness(_start);
    final id = await _decided(h);
    await addEvidence(h.db, h.clock, id, claim: 'Üç ekip\naynı sorunu anlattı');
    await addEvidence(
      h.db,
      h.clock,
      id,
      polarity: Polarity.contradicts,
      strength: Strength.strong,
      claim: 'Ücretsiz seçenek yeterli',
      sourceRef: 'https://www.ornek.com/gizli/yol?anahtar=deger#parca',
    );
    await _open(t, h, id);
    await t.tap(_button);
    await t.pumpAndSettle();

    final text = _text(t, _ideaField);
    expect(
      text,
      '$_title\n\n$_pitch\n\n'
      '${l.projectSeedRationale(_rationale)}\n\n'
      '${l.projectSeedBriefSummary(_summary)}\n\n'
      'Kanıtlar:\n'
      '- Çelişir · Güçlü · ornek.com: Ücretsiz seçenek yeterli\n'
      '- Destekler · Orta · Görüşme notları: Üç ekip aynı sorunu anlattı',
    );
    for (final part in ['https', 'gizli', 'anahtar', 'parca']) {
      expect(text, isNot(contains(part)));
    }
    expect(t.takeException(), isNull);
    expect(h.team.createCalls, isEmpty);
    await h.dispose(t);
  });

  testWidgets('kanıt okunamazsa sayfa kanıtsız açılır', (t) async {
    final h = AppHarness(_start);
    final id = await _decided(h);
    await addEvidence(h.db, h.clock, id);
    await _openWithEvidence(
      t,
      h,
      id,
      FakeEvidenceRepository(forIdea: () => Stream.error(StateError('disk'))),
    );
    await t.tap(_button);
    await t.pumpAndSettle();
    expect(
      _text(t, _ideaField),
      '$_title\n\n$_pitch\n\n'
      '${l.projectSeedRationale(_rationale)}\n\n'
      '${l.projectSeedBriefSummary(_summary)}',
    );
    expect(t.takeException(), isNull);
    await h.dispose(t);
  });

  testWidgets('uzun başlık ada 80 birime kırpılır', (t) async {
    final h = AppHarness(_start);
    final id = await _decided(h, title: 'a' * 120);
    await _open(t, h, id);
    await t.tap(_button);
    await t.pumpAndSettle();
    expect(_text(t, _name), '${'a' * 79}$clipMark');
    await h.dispose(t);
  });

  for (final verdict in [Verdict.noGo, Verdict.parked]) {
    testWidgets('${verdict.name} fikirde düğme yok', (t) async {
      final h = AppHarness(_start);
      final id = await _decided(h, verdict: verdict);
      await _open(t, h, id);
      expect(find.text(l.reopen), findsOneWidget);
      expect(_button, findsNothing);
      await h.dispose(t);
    });
  }

  testWidgets('havuzdaki ve araştırmadaki fikirde düğme yok', (t) async {
    final h = AppHarness(_start);
    final pool = await h.repo.capture(
      title: 'Havuz fikri',
      importance: Importance.low,
    );
    h.clock.advance(const Duration(hours: 25));
    final research = await h.repo.capture(
      title: 'Araştırma fikri',
      importance: Importance.low,
    );
    await h.repo.startResearch(research.id, overrideReason: 'Test');
    await _open(t, h, pool.id);
    expect(find.text(l.startResearch), findsOneWidget);
    expect(_button, findsNothing);
    final router = ProviderScope.containerOf(
      t.element(find.byType(IdeasScreen, skipOffstage: false)),
    ).read(routerProvider);
    unawaited(router.push('/fikir/${research.id}'));
    await t.pumpAndSettle();
    expect(_button, findsNothing);
    await h.dispose(t);
  });

  group('fikir ile proje bağı (RADAR-2b)', () {
    testWidgets('eşleşen aktif proje varsa "Projeye git" o projeyi açar; '
        '390 px taşmaz', (t) async {
      t.view.physicalSize = const Size(390, 844);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      final h = AppHarness(_start);
      final id = await _decided(h);
      h.team.projects = [
        summary('baska', sourceIdeaId: 'baska-fikir'),
        summary('kalem', sourceIdeaId: id),
      ];
      await _open(t, h, id);

      expect(find.text(l.goToProject), findsOneWidget);
      expect(_button, findsNothing);
      await t.tap(_goTo);
      await t.pumpAndSettle();
      expect(routerLocation(t), '/proje/kalem');
      expect(h.team.createCalls, isEmpty);
      expect(t.takeException(), isNull);
      await h.dispose(t);
    });

    testWidgets('özel karakterli proje kimliği güvenle kodlanır', (t) async {
      const odd = 'a b/ç?#%';
      final h = AppHarness(_start);
      final id = await _decided(h);
      h.team.projects = [summary(odd, sourceIdeaId: id)];
      await _open(t, h, id);
      await t.tap(_goTo);
      await t.pumpAndSettle();
      expect(routerLocation(t), '/proje/${Uri.encodeComponent(odd)}');
      expect(
        t
            .widget<ProjectDetailScreen>(find.byType(ProjectDetailScreen))
            .projectId,
        odd,
      );
      await h.dispose(t);
    });

    testWidgets('eşleşen proje yalnız arşivliyse "Projeye dönüştür" kalır', (
      t,
    ) async {
      final h = AppHarness(_start);
      final id = await _decided(h);
      h.team.projects = [
        summary(
          'kalem',
          sourceIdeaId: id,
          archivedAt: DateTime.utc(2026, 11, 29),
        ),
      ];
      await _open(t, h, id);
      expect(find.text(l.convertToProject), findsOneWidget);
      expect(_goTo, findsNothing);
      await h.dispose(t);
    });

    testWidgets('eski köprü (alan yok) bugünkü gibi "Projeye dönüştür"', (
      t,
    ) async {
      final h = AppHarness(_start);
      final id = await _decided(h);
      h.team.projects = [summary('kalem')];
      await _open(t, h, id);
      expect(_button, findsOneWidget);
      expect(_goTo, findsNothing);
      await h.dispose(t);
    });

    for (final failure in const <TeamFailure>[
      Unreachable(),
      NotConfigured(),
      Unauthorized(),
    ]) {
      testWidgets('liste hatası (${failure.runtimeType}) "Projeye dönüştür"; '
          'köprü hatası görünmez', (t) async {
        final h = AppHarness(_start);
        final id = await _decided(h);
        h.team.listFailure = failure;
        await _open(t, h, id);
        expect(_button, findsOneWidget);
        expect(_goTo, findsNothing);
        expect(find.text(l.bridgeUnreachableHint), findsNothing);
        expect(find.text(l.bridgeNotConfigured), findsNothing);
        expect(find.text(l.bridgeUnauthorized), findsNothing);
        await h.dispose(t);
      });
    }

    for (final verdict in [Verdict.noGo, Verdict.parked]) {
      testWidgets('${verdict.name} fikirde eşleşen proje olsa da iki düğme '
          'de yok', (t) async {
        final h = AppHarness(_start);
        final id = await _decided(h, verdict: verdict);
        h.team.projects = [summary('kalem', sourceIdeaId: id)];
        await _open(t, h, id);
        expect(_button, findsNothing);
        expect(_goTo, findsNothing);
        await h.dispose(t);
      });
    }
  });

  group('deney uyarısı (V1-DENEY-3c)', () {
    Future<Experiment> addExperiment(AppHarness h, String hypothesisId) =>
        h.experiments.addExperiment(
          hypothesisId: hypothesisId,
          method: 'Görüşme',
          metric: 'Ödeme sözü',
          unit: 'kişi',
          direction: Direction.higherIsBetter,
          successValue: 10,
          stopValue: 3,
          deadline: DateTime.utc(2026, 12, 30),
        );

    testWidgets('satır düğmenin üstünde; hipotez, deney, sonuç ve karar '
        'yazılınca ekran yenilenmeden değişir', (t) async {
      final h = AppHarness(_start);
      final id = await _decided(h);
      await _open(t, h, id);
      expect(_noticeOf(t), (l.experimentNoticeNoHypothesis, StatusTone.hold));
      expect(
        t.getTopLeft(_button).dy - t.getBottomLeft(_noticeRow).dy,
        AppSpacing.s,
      );

      final hypothesis = await h.experiments.addHypothesis(
        ideaId: id,
        kind: HypothesisKind.price,
        statement: 'Kurucular öder',
      );
      await t.pumpAndSettle();
      expect(_noticeOf(t), (
        l.experimentNoticeUntested('Kurucular öder'),
        StatusTone.hold,
      ));

      final experiment = await addExperiment(h, hypothesis.id);
      await t.pumpAndSettle();
      expect(_noticeOf(t).$1, startsWith('Deney sürüyor, son gün '));
      expect(_noticeOf(t).$2, StatusTone.research);

      await h.experiments.recordResult(
        experimentId: experiment.id,
        value: 2,
        source: ResultSource.real,
        ref: 'Görüşme notları',
      );
      await t.pumpAndSettle();
      expect(_noticeOf(t), (
        l.experimentNoticeFailed('Kurucular öder'),
        StatusTone.noGo,
      ));

      await h.experiments.decide(
        experimentId: experiment.id,
        decision: Decision.stop,
        rationale: 'Kimse ödemedi.',
      );
      await t.pumpAndSettle();
      expect(_noticeOf(t), (
        l.experimentNoticeStopped('Kurucular öder'),
        StatusTone.noGo,
      ));
      await h.dispose(t);
    });

    for (final (name, hypotheses, row) in [
      (
        'yüklenirken',
        () => StreamController<List<Hypothesis>>().stream,
        findsNothing,
      ),
      (
        'okunamazken',
        () => Stream<List<Hypothesis>>.error(Exception('disk')),
        findsOneWidget,
      ),
    ]) {
      testWidgets('deneyler $name düğme etkindir ve sayfayı açar; proje '
          'kendiliğinden oluşmaz', (t) async {
        final h = AppHarness(_start);
        final id = await _decided(h);
        await _openWithExperiments(t, h, id, _HypothesesOnly(hypotheses));
        expect(_noticeRow, row);
        expect(find.text(l.experimentNoticeLoadFailed), row);
        expect(find.text(l.experimentNoticeNoHypothesis), findsNothing);

        await t.tap(_button);
        await _pumpFrames(t);
        expect(_text(t, _name), _title);
        expect(h.team.createCalls, isEmpty);
        await h.dispose(t);
      });
    }

    testWidgets('"Projeye git" varken satır yok; köprü listesi okunamazsa '
        'satır kalır', (t) async {
      final h = AppHarness(_start);
      final id = await _decided(h);
      h.team.projects = [summary('kalem', sourceIdeaId: id)];
      await _open(t, h, id);
      expect(_goTo, findsOneWidget);
      expect(_notice, findsNothing);
      await h.dispose(t);

      final broken = AppHarness(_start);
      final other = await _decided(broken);
      broken.team.listFailure = const Unreachable();
      await _open(t, broken, other);
      expect(_button, findsOneWidget);
      expect(_noticeRow, findsOneWidget);
      await broken.dispose(t);
    });

    for (final status in [
      IdeaStatus.pool,
      IdeaStatus.researching,
      IdeaStatus.noGo,
      IdeaStatus.parked,
    ]) {
      testWidgets('${status.dbValue} durumundaki fikirde satır yok', (t) async {
        final h = AppHarness(_start);
        final String id;
        if (status.isDecided) {
          id = await _decided(
            h,
            verdict: status == IdeaStatus.noGo ? Verdict.noGo : Verdict.parked,
          );
        } else {
          id = (await h.repo.capture(
            title: _title,
            importance: Importance.low,
          )).id;
          if (status == IdeaStatus.researching) {
            await h.repo.startResearch(id, overrideReason: 'Test');
          }
        }
        await _open(t, h, id);
        expect(find.text(_title), findsWidgets);
        expect(_notice, findsNothing);
        await h.dispose(t);
      });
    }

    testWidgets('390 px ve metin 2.0: en uzun cümle taşmaz, düğme görünür ve '
        'dokunulur', (t) async {
      t.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
      final h = AppHarness(_start);
      final id = await _decided(h);
      for (var i = 0; i < 12; i++) {
        final hypothesis = await h.experiments.addHypothesis(
          ideaId: id,
          kind: HypothesisKind.price,
          statement:
              'Kurucular bunun için her ay ödeme yapmayı kabul eder ' * 3,
        );
        if (i > 0) continue;
        final experiment = await addExperiment(h, hypothesis.id);
        await h.experiments.recordResult(
          experimentId: experiment.id,
          value: 2,
          source: ResultSource.real,
          ref: 'Görüşme notları',
        );
        await h.experiments.decide(
          experimentId: experiment.id,
          decision: Decision.riskProceed,
          rationale: 'Beklemek pahalı.',
        );
      }
      await _open(t, h, id);
      expect(t.takeException(), isNull);
      final (text, tone) = _noticeOf(t);
      expect(text, startsWith('Riskle ilerleme kararı verdin;'));
      expect(text, contains(l.experimentNoticeResultFailed));
      expect(text, endsWith(l.experimentNoticeRemaining(11)));
      expect(tone, StatusTone.hold);
      expect(t.getTopLeft(_noticeRow).dy, greaterThan(0));
      expect(t.getBottomLeft(_button).dy, lessThanOrEqualTo(844));

      await t.tap(_button);
      await t.pumpAndSettle();
      expect(_text(t, _name), _title);
      expect(t.takeException(), isNull);
      await h.dispose(t);
    });
  });
}
