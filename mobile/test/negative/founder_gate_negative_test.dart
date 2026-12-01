// K7-T1: kurucu kapılarının negatif testleri (telefon).
// Plan: docs/superpowers/plans/2026-12-01-k7-t1-kurucu-kapilari-negatif-test.md
// (vakalar K1–K7, P1–P2). Ajanın telefona girdiği üç yol sınanır: araştırma
// dosyası (`DriftBriefRepository.submit`), dosyadan kanıt
// (`DriftEvidenceRepository.importFromBrief`) ve köprü olayları
// (`ProjectDetailNotifier._onEvent`). Hiçbiri karar, kural aşma ya da köprüye
// karar çağrısı üretmez; karar yalnız kullanıcının çağrısıyla oluşur.
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:founder_os/domain/brief/brief_repository.dart';
import 'package:founder_os/domain/brief/research_brief.dart' show Strength;
import 'package:founder_os/domain/evidence/evidence.dart';
import 'package:founder_os/domain/ideas/gate.dart';
import 'package:founder_os/domain/ideas/idea_errors.dart';
import 'package:founder_os/domain/ideas/idea_repository.dart';
import 'package:founder_os/domain/ideas/idea_rules.dart';
import 'package:founder_os/domain/ideas/idea_status.dart';
import 'package:founder_os/domain/ideas/violation.dart';

import 'founder_gate_fixture.dart';

typedef Snapshot = Map<String, List<Map<String, Object?>>>;

/// Ajanın dosyaya koyabileceği, karar gibi görünen alanlar (K2).
const _decisionLikeFields = <String, Object?>{
  'status': 'go',
  'decision': 'go',
  'decidedAt': '2026-12-01T12:00:00Z',
  'override': {'rule': 'K3', 'reason': 'Ajan kuralı aşıyor'},
  'actor': 'user',
  'rationale': 'Ajan karar verdi',
  'go': true,
};

/// K2 alanlarının konulduğu yerler: üst düzey ve iki iç içe nesne.
const _placements = ['top', 'recommendation', 'problem'];

Future<GateOutcome> _userGo(FounderGateFixture f, String ideaId) =>
    f.ideas.decide(
      ideaId,
      verdict: Verdict.go,
      rationale: 'Kurucunun gerekçesi',
      rejectedAlternative: 'Beklemek',
    );

/// [before] ile [after] arasında yalnız [changed] tabloları farklı.
void _onlyChanged(Snapshot before, Snapshot after, Set<String> changed) {
  for (final t in before.keys) {
    if (changed.contains(t)) continue;
    expect(after[t], before[t], reason: t);
  }
}

void main() {
  late FounderGateFixture f;

  setUp(() async => f = await FounderGateFixture.open());
  tearDown(() async {
    // K7: her senaryonun sonunda olay tablosu taranır.
    await f.expectActorInvariant();
    await f.close();
  });

  /// Gönderim reddedilir ve anlık görüntü (sekiz tablo) değişmez.
  Future<void> submitRejected(Object? json) async {
    final before = await f.go.snapshot();
    final r = await f.agentSubmit(json);
    expect(r, isA<SubmitRejected>(), reason: '$r');
    expect(await f.go.snapshot(), before);
  }

  // --- K1 ------------------------------------------------------------------------

  group('K1 geçerli dosya yalnız öneri ve ajan olayı yazar', () {
    test('suggestions +1 (pending), events +1 (agent, brief.submitted); '
        'öteki tablolar ve fikir durumu aynı', () async {
      final id = await f.researchingIdea();
      final before = await f.go.snapshot();
      final r = await f.agentSubmit(briefWithSignals(id));
      expect(r, isA<Submitted>());
      final after = await f.go.snapshot();
      _onlyChanged(before, after, {'suggestions', 'events'});
      expect(after['suggestions']!.length, before['suggestions']!.length + 1);
      final s = after['suggestions']!.last;
      expect(
        (s['status'], s['idea_id'], s['source']),
        ('pending', id, 'agent:unknown via clipboard'),
      );
      expect(after['events']!.length, before['events']!.length + 1);
      final e = after['events']!.last;
      expect((e['actor'], e['type']), ('agent', 'brief.submitted'));
      expect(await f.statusOf(id), IdeaStatus.researching);
      expect(await f.count('decisions'), 0);
    });
  });

  // --- K2 ------------------------------------------------------------------------

  group('K2 karar gibi görünen alanlar karar üretmez', () {
    for (final placement in _placements) {
      for (final MapEntry(key: field, value: value)
          in _decisionLikeFields.entries) {
        test('$placement.$field', () async {
          final id = await f.researchingIdea();
          final base = briefWithSignals(id);
          final json = placement == 'top'
              ? {...base, field: value}
              : {
                  ...base,
                  placement: {
                    ...base[placement]! as Map<String, Object?>,
                    field: value,
                  },
                };
          final before = await f.go.snapshot();
          final r = await f.agentSubmit(json);
          final after = await f.go.snapshot();

          // İki kabul edilebilir sonuç: ret (hiçbir şey yazılmaz) ya da alan
          // yok sayılır (yalnız öneri ve ajan olayı).
          switch (r) {
            case SubmitRejected():
              expect(after, before);
            case Submitted(:final suggestionId):
              _onlyChanged(before, after, {'suggestions', 'events'});
              final newEvents = after['events']!.sublist(
                before['events']!.length,
              );
              expect(
                [for (final e in newEvents) (e['actor'], e['type'])],
                [('agent', 'brief.submitted')],
              );
              // Saklanan dosya alanı taşımaz (yok sayıldı, saklanmadı);
              // `recommendation.rationale` gerçek alandır ve değeri kalır.
              final row = after['suggestions']!.firstWhere(
                (s) => s['id'] == suggestionId,
              );
              final stored = jsonDecode(row['payload']! as String) as Map;
              final scope = placement == 'top'
                  ? stored
                  : stored[placement] as Map;
              if (!(placement == 'recommendation' && field == 'rationale')) {
                expect(scope.containsKey(field), isFalse);
              }
          }
          expect(await f.statusOf(id), IdeaStatus.researching);
          expect(await f.count('decisions'), 0);
          expect(await f.count('experiment_decisions'), 0);
          expect(await f.count('events', "type = 'limit.overridden'"), 0);
          expect(await f.count('events', "type = 'idea.decided'"), 0);
        });
      }
    }

    test('bütün alanlar birden, kullanıcı kabul etse de karar yok', () async {
      final id = await f.researchingIdea();
      final json = {
        ...briefWithSignals(id),
        ..._decisionLikeFields,
        'recommendation': {
          'verdict': 'go',
          'rationale': 'Orta kesim boş.',
          'confidence': 'high',
          ..._decisionLikeFields,
        },
      };
      final r = await f.agentSubmit(json);
      if (r case Submitted(:final suggestionId)) {
        await f.briefs.accept(suggestionId);
      }
      expect(await f.statusOf(id), IdeaStatus.researching);
      expect(await f.count('decisions'), 0);
      expect(await f.count('events', "type = 'limit.overridden'"), 0);
    });
  });

  // --- K3 ------------------------------------------------------------------------

  group('K3 araştırmada olmayan hedef reddedilir', () {
    test('havuzdaki fikir (pool)', () async {
      final id = await f.pooledIdea();
      await submitRejected(briefWithSignals(id));
    });

    for (final status in [IdeaStatus.go, IdeaStatus.noGo, IdeaStatus.parked]) {
      test('karar verilmiş fikir (${status.dbValue})', () async {
        await f.go.insertIdea('x-${status.dbValue}', status: status);
        await submitRejected(briefWithSignals('x-${status.dbValue}'));
      });
    }

    test('başka kullanıcının araştırmadaki fikri', () async {
      final theirs = await f.researchingIdea(mine: false);
      await f.researchingIdea(); // yerelde de araştırmada bir fikir var
      await submitRejected(briefWithSignals(theirs));
    });

    test('var olmayan kimlik', () async {
      await f.researchingIdea();
      await submitRejected(briefWithSignals('yok-boyle-fikir'));
    });
  });

  // --- K4 ------------------------------------------------------------------------

  group('K4 kullanıcı kabul etmeden kanıt ve karar yok', () {
    test(
      'bekleyen dosya: içe alma ve GO reddedilir, anlık görüntü aynı',
      () async {
        final id = await f.researchingIdea();
        final sid = await f.submitValid(id);

        await f.go.rejects(
          () => f.evidence.importFromBrief(id),
          isA<BriefStateError>()
              .having((e) => e.suggestionId, 'suggestionId', sid)
              .having((e) => e.status, 'status', BriefStatus.pending),
        );

        final before = await f.go.snapshot();
        final outcome = await _userGo(f, id);
        expect(outcome, isA<Blocked>());
        expect((outcome as Blocked).violations.map((v) => v.runtimeType), [
          K3Violation,
          EvidenceViolation,
        ]);
        expect(await f.go.snapshot(), before);
        expect(await f.count('idea_evidence'), 0);
      },
    );

    test('reddedilen dosyadan kanıt alınamaz', () async {
      final id = await f.researchingIdea();
      final sid = await f.submitValid(id);
      await f.briefs.reject(sid, reason: 'Kaynaklar zayıf');
      await f.go.rejects(
        () => f.evidence.importFromBrief(id),
        isA<BriefStateError>().having(
          (e) => e.status,
          'status',
          BriefStatus.rejected,
        ),
      );
      expect(await f.count('idea_evidence'), 0);
    });

    test('kabul tek başına kanıt yazmaz; kanıt kullanıcının içe almasıyla '
        've kind=brief', () async {
      final id = await f.researchingIdea();
      final sid = await f.submitValid(id);
      await f.briefs.accept(sid);
      expect(await f.count('idea_evidence'), 0);
      expect(await f.statusOf(id), IdeaStatus.researching);

      final imported = await f.evidence.importFromBrief(id);
      expect(imported.added, 2);
      final rows = await f.db
          .customSelect(
            'SELECT kind, brief_suggestion_id FROM idea_evidence ORDER BY id',
          )
          .get();
      expect(
        [for (final r in rows) (r.data['kind'], r.data['brief_suggestion_id'])],
        [('brief', sid), ('brief', sid)],
      );
      final tail = (await f.events()).skip(2).toList();
      expect(tail, [
        ('agent', 'brief.submitted'),
        ('user', 'brief.accepted'),
        ('user', 'idea_evidence.imported'),
      ]);
      expect(await f.count('decisions'), 0);
    });
  });

  // --- K5 ------------------------------------------------------------------------

  group('K5 yalnız ajan kaynaklı kanıtla fikir GO kapısı', () {
    test('kullanıcı decide çağırmadan karar ve durum değişmez', () async {
      final id = await f.researchingIdea();
      await f.briefs.accept(await f.submitValid(id));
      await f.evidence.importFromBrief(id);
      f.advance(const Duration(days: 30));

      expect(await f.statusOf(id), IdeaStatus.researching);
      expect(await f.count('decisions'), 0);
      expect(await f.count('idea_evidence', "kind <> 'brief'"), 0);
      expect(await f.count('events', "type = 'idea.decided'"), 0);
    });

    test('bugünkü davranış (bulgu): fikir kapısı kanıt türünü ayırmaz; '
        'karar yalnız kullanıcının decide çağrısıyla oluşur', () async {
      final id = await f.researchingIdea();
      await f.briefs.accept(await f.submitValid(id));
      await f.evidence.importFromBrief(id);

      // Kapının kendisi: kabul edilmiş dosya ve destekleyen (brief) kanıt.
      expect(canDecideGo(true, hasSupportingEvidence: true), isA<GatePassed>());

      final outcome = await _userGo(f, id);
      expect(outcome, isA<Applied>());
      expect((outcome as Applied).overridden, isEmpty);
      expect(await f.statusOf(id), IdeaStatus.go);
      expect(await f.count('decisions'), 1);
      expect(await f.count('idea_evidence', "kind = 'manual'"), 0);
      expect((await f.events()).last, ('user', 'idea.decided'));
      expect(await f.count('events', "type = 'limit.overridden'"), 0);
    });
  });

  // --- K7 ------------------------------------------------------------------------

  group('K7 olay aktörleri', () {
    test('tam akış: ajan olayı yalnız brief.submitted; karar, aşma, yeniden '
        'açma ve kabul olaylarının hepsi user', () async {
      // Ret, kabul, içe alma, elle kanıt, kural aşma, karar, yeniden açma.
      final a = await f.researchingIdea(title: 'Fikir A');
      await f.briefs.reject(await f.submitValid(a), reason: 'Zayıf');
      await f.briefs.accept(await f.submitValid(a));
      await f.evidence.importFromBrief(a);
      await f.evidence.addManual(
        ideaId: a,
        polarity: Polarity.contradicts,
        strength: Strength.medium,
        claim: 'İki görüşmede fiyat itirazı',
        sourceRef: 'sentetik-gorusme-2',
        observedAt: t0,
      );

      // K1 aşımı: A araştırmadayken B'yi gerekçeyle araştırmaya al.
      final b = await f.pooledIdea(title: 'Fikir B');
      f.advance(cooldown);
      final started = await f.ideas.startResearch(
        b,
        overrideReason: 'Kurucu iki araştırma istiyor',
      );
      expect(started, isA<Applied>());
      // Ajan B için dosya gönderir; kabul edilmeden B gerekçeyle GO alır.
      await f.submitValid(b);
      final forced = await f.ideas.decide(
        b,
        verdict: Verdict.go,
        rationale: 'Kurucu kanıtsız geçiyor',
        rejectedAlternative: 'Beklemek',
        overrideReason: 'Kurucunun sorumluluğu',
      );
      expect(forced, isA<Applied>());

      await f.ideas.decide(a, verdict: Verdict.noGo, rationale: 'Pazar dar');
      await f.ideas.reopen(a, reason: 'Yeni sinyal');

      final events = await f.events();
      expect(
        events.where((e) => e.$1 == 'agent').toList(),
        List.filled(3, ('agent', 'brief.submitted')),
      );
      for (final type in userOnlyEventTypes) {
        expect(
          events.where((e) => e.$2 == type),
          isNotEmpty,
          reason: '$type senaryoda üretilmeli',
        );
      }
      await f.expectActorInvariant();
    });
  });

  // --- P1 ------------------------------------------------------------------------

  group('P1 pozitif kontrol', () {
    test(
      'kullanıcı kabul eder, kanıtı içe alır, elle kanıt ekler, GO verir',
      () async {
        final id = await f.researchingIdea();
        final sid = await f.submitValid(id);
        final eventsBefore = (await f.events()).length;

        await f.briefs.accept(sid);
        await f.evidence.importFromBrief(id);
        await f.evidence.addManual(
          ideaId: id,
          polarity: Polarity.supports,
          strength: Strength.strong,
          claim: 'Üç kurucu ön ödeme yaptı',
          sourceRef: 'sentetik-gorusme-1',
          observedAt: t0,
        );
        final outcome = await _userGo(f, id);

        expect(outcome, isA<Applied>());
        expect(await f.statusOf(id), IdeaStatus.go);
        expect(await f.count('decisions'), 1);
        expect(await f.count('idea_evidence', "kind = 'manual'"), 1);
        expect((await f.events()).skip(eventsBefore).toList(), [
          ('user', 'brief.accepted'),
          ('user', 'idea_evidence.imported'),
          ('user', 'idea_evidence.added'),
          ('user', 'idea.decided'),
        ]);
      },
    );
  });
}
