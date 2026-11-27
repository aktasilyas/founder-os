import 'package:flutter_test/flutter_test.dart';
import 'package:founder_os/domain/team/roadmap.dart';
import 'package:founder_os/domain/team/team_decoding.dart';
import 'package:founder_os/domain/team/team_job.dart';

import '../../support/team_fixture.dart';
import '../../support/team_k5_fixture.dart';

void main() {
  group('K5 ayrıntısı', () {
    final p = decodeProject(k5DetailJson());

    test('yol haritası sayıları ve süren madde çözülür', () {
      expect(p.roadmap!.total, 3);
      expect(p.roadmap!.merged, 1);
      expect(p.roadmap!.current!.seq, 2);
      expect(p.roadmap!.current!.title, 'Not listeleme');
      expect(p.roadmap!.current!.kind, TeamFeatureKind.feature);
    });

    test('dört madde eksiksiz çözülür, seq artan', () {
      expect(p.features.map((f) => f.seq), [1, 2, 3, 4]);
      expect(p.features.map((f) => f.state), [
        TeamFeatureState.merged,
        TeamFeatureState.active,
        TeamFeatureState.pending,
        TeamFeatureState.dropped,
      ]);
      final fix = p.features.last;
      expect(fix.kind, TeamFeatureKind.fix);
      expect(fix.title, 'Boş not hatası');
      expect(fix.summary, isNull);
      expect(fix.refSeq, 1);
      expect(p.features.first.summary, 'Yeni not eklenir.');
      expect(p.features.first.refSeq, isNull);
    });

    test('iki ajanlı kullanım çözülür', () {
      final u = p.usage!;
      expect(u.total.inputTokens, 3000);
      expect(u.total.costUsd, 1.5);
      expect(u.total.turns, 15);
      expect(u.byAgent.keys, containsAll(['mimar', 'gelistirici']));
      expect(u.byAgent['mimar']!.cacheReadTokens, 5000);
      expect(u.byAgent['mimar']!.cacheWriteTokens, 800);
      expect(u.byAgent['mimar']!.durationMs, 61000);
      expect(u.byAgent['gelistirici']!.outputTokens, 560);
    });

    test('plan işi ve yeni iş alanları çözülür', () {
      final plan = p.jobs.first;
      expect(plan.stage, TeamStage.plan);
      expect(plan.status, TeamJobStatus.approved);
      expect(plan.featureSeq, isNull);
      expect(plan.reason, TeamJobReason.initial);
      expect(plan.usage, isNull);
      expect(plan.quality, isNull);

      final develop = p.jobs.last;
      expect(develop.featureSeq, 2);
      expect(develop.reason, TeamJobReason.verifyFix);
      expect(develop.note, 'Testler kırmızı.');
      expect(develop.branch, 'fos/not-defteri/2');
      expect(develop.model, 'claude-opus-5-5-high');
      expect(develop.usage!.model, 'claude-opus-5-5');
      expect(develop.usage!.costUsd, 0.42);
      expect(develop.usage!.turns, 7);
      expect(develop.quality!.passed, isFalse);
      expect(develop.quality!.fixable, isTrue);
      expect(develop.quality!.issues, ['Birim testi eksik.', 'Lint uyarısı.']);
    });

    test('maliyet tam sayı gelse de çözülür', () {
      final u = decodeProject({
        ...k5DetailJson(),
        'usage': {'total': usageTotalsJson(costUsd: 0), 'byAgent': {}},
      }).usage!;
      expect(u.total.costUsd, 0.0);
    });

    test('olaydaki featureSeq çözülür, yoksa null', () {
      expect(decodeEvent({...eventJson(), 'featureSeq': 3}).featureSeq, 3);
      expect(
        decodeEvent({...eventJson(), 'featureSeq': null}).featureSeq,
        isNull,
      );
      expect(decodeEvent(eventJson()).featureSeq, isNull);
    });

    test('özet listesinde roadmap çözülür', () {
      final list = decodeProjectList([
        {...projectSummaryJson(), 'roadmap': roadmapJson()},
      ]);
      expect(list.single.roadmap!.merged, 1);
    });
  });

  group('K4 yanıtı (yeni alan yok)', () {
    final p = decodeProject(projectDetailJson());

    test('yeni alanlar boş ya da null olur', () {
      expect(p.roadmap, isNull);
      expect(p.features, isEmpty);
      expect(p.usage, isNull);
      for (final j in p.jobs) {
        expect(j.featureSeq, isNull);
        expect(j.reason, TeamJobReason.initial);
        expect(j.note, isNull);
        expect(j.branch, isNull);
        expect(j.model, isNull);
        expect(j.usage, isNull);
        expect(j.quality, isNull);
      }
    });
  });

  group('bilinmeyen değerler', () {
    test('bilinmeyen stage, kind, state, reason unknown olur', () {
      final p = decodeProject({
        ...k5DetailJson(),
        'stage': 'deploy',
        'roadmap': roadmapJson(
          current: {'seq': 2, 'title': 'X', 'kind': 'epic'},
        ),
        'features': [featureJson(kind: 'epic', state: 'paused')],
        'jobs': [k5JobJson(stage: 'deploy', reason: 'magic')],
      });
      expect(p.stage, TeamStage.unknown);
      expect(p.roadmap!.current!.kind, TeamFeatureKind.unknown);
      expect(p.features.single.kind, TeamFeatureKind.unknown);
      expect(p.features.single.state, TeamFeatureState.unknown);
      expect(p.jobs.single.stage, TeamStage.unknown);
      expect(p.jobs.single.reason, TeamJobReason.unknown);
    });

    test('kapı türü: tanınan değerler, null ve bilinmeyen', () {
      TeamGate? gate(Object? g) =>
          decodeProject({...projectSummaryJson(gate: g), 'jobs': <Object?>[]})
              .gateKind;
      expect(gate('kapsam'), TeamGate.kapsam);
      expect(gate('plan'), TeamGate.plan);
      expect(gate('birlestirme'), TeamGate.birlestirme);
      expect(gate(null), isNull);
      expect(gate('deploy'), TeamGate.unknown);
    });

    test('yeni aşama ve iş durumu adları tanınır', () {
      final p = decodeProject({
        ...projectSummaryJson(stage: 'spec'),
        'jobs': [k5JobJson(stage: 'plan', status: 'revised')],
      });
      expect(p.stage, TeamStage.spec);
      expect(p.jobs.single.stage, TeamStage.plan);
      expect(p.jobs.single.status, TeamJobStatus.revised);
    });
  });

  group('gevşek çözümleme (R7)', () {
    test('byAgent boş nesne olabilir', () {
      final u = decodeProject({
        ...k5DetailJson(),
        'usage': {'total': usageTotalsJson(), 'byAgent': <String, Object?>{}},
      }).usage!;
      expect(u.byAgent, isEmpty);
      expect(u.total.turns, 7);
    });

    test('bozuk yeni alanlar istisna atmaz', () {
      final p = decodeProject({
        ...k5DetailJson(),
        'roadmap': 'x',
        'features': 'x',
        'usage': 3,
        'jobs': [
          k5JobJson(
            featureSeq: 'a',
            note: 5,
            branch: 7,
            usage: 'x',
            quality: {'passed': 'evet'},
          ),
        ],
      });
      expect(p.roadmap, isNull);
      expect(p.features, isEmpty);
      expect(p.usage, isNull);
      final j = p.jobs.single;
      expect(j.featureSeq, isNull);
      expect(j.note, isNull);
      expect(j.branch, isNull);
      expect(j.usage, isNull);
      expect(j.quality, isNull);
    });

    test('bozuk madde atlanır, geri kalanı çözülür', () {
      final p = decodeProject({
        ...k5DetailJson(),
        'features': [
          'x',
          {'seq': 'a'},
          featureJson(seq: 5),
        ],
      });
      expect(p.features.map((f) => f.seq), [5]);
    });

    test('current yoksa ya da bozuksa null, boş yol haritası geçerlidir', () {
      TeamRoadmap? roadmapOf(Map<String, Object?> r) =>
          decodeProject({...k5DetailJson(), 'roadmap': r}).roadmap;
      expect(roadmapOf(roadmapJson(current: null))!.current, isNull);
      expect(roadmapOf(roadmapJson(current: {'seq': 'a'}))!.current, isNull);
      final empty = roadmapOf(roadmapJson(total: 0, merged: 0, current: null));
      expect(empty!.total, 0);
    });
  });
}
