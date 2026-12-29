import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:founder_os/domain/experiments/decision.dart';
import 'package:founder_os/domain/experiments/experiment.dart';
import 'package:founder_os/domain/ideas/idea.dart';
import 'package:founder_os/l10n/app_localizations.dart';
import 'package:founder_os/presentation/ideas/event_text.dart';

IdeaEvent _event(String type, Map<String, Object?> payload) => IdeaEvent(
  id: 1,
  type: type,
  actor: 'user',
  payload: payload,
  createdAt: DateTime.utc(2026, 11, 24, 12),
);

void main() {
  final l = lookupAppLocalizations(const Locale('tr'));

  test('eventText: her olay tipi Türkçe satıra çevrilir', () {
    final cases = <(String, Map<String, Object?>, String)>[
      (
        'idea.captured',
        {'title': 'Kalem SDK', 'importance': 2},
        'Fikir yakalandı',
      ),
      ('idea.importance_set', {'importance': 1}, 'Önem değişti: düşük'),
      ('idea.importance_set', {'importance': 2}, 'Önem değişti: orta'),
      ('idea.importance_set', {'importance': 3}, 'Önem değişti: yüksek'),
      ('research.started', {}, 'Araştırmaya alındı'),
      (
        'limit.overridden',
        {'rule': 'K4', 'reason': 'Rakip dün çıktı'},
        'K4 gerekçeyle aşıldı: Rakip dün çıktı',
      ),
      ('idea.decided', {'verdict': 'go', 'decisionId': 'd'}, 'Karar: Go'),
      ('idea.decided', {'verdict': 'no_go', 'decisionId': 'd'}, 'Karar: No-go'),
      ('idea.decided', {'verdict': 'parked', 'decisionId': 'd'}, 'Karar: Park'),
      (
        'idea.reopened',
        {'reason': 'Pazar değişti'},
        'Havuza geri alındı: Pazar değişti',
      ),
      ('brief.imported', {}, 'brief.imported'),
    ];
    for (final (type, payload, expected) in cases) {
      expect(eventText(l, _event(type, payload)), expected, reason: type);
    }
  });

  test('eventText: araştırma dosyası ve kanıt olayları Türkçe satır verir', () {
    final cases = <(String, Map<String, Object?>, String)>[
      (
        'brief.submitted',
        {'suggestionId': 's1', 'source': 'paste'},
        'Araştırma dosyası geldi',
      ),
      (
        'brief.accepted',
        {'suggestionId': 's1'},
        'Araştırma dosyası kabul edildi',
      ),
      (
        'brief.rejected',
        {'suggestionId': 's1', 'reason': 'Kaynaklar eski'},
        'Araştırma dosyası reddedildi: Kaynaklar eski',
      ),
      (
        'idea_evidence.added',
        {'evidenceId': 'e1', 'kind': 'manual', 'polarity': 'supports'},
        'Kanıt eklendi: destekler',
      ),
      (
        'idea_evidence.added',
        {'evidenceId': 'e1', 'kind': 'manual', 'polarity': 'contradicts'},
        'Kanıt eklendi: çelişir',
      ),
      (
        'idea_evidence.imported',
        {'suggestionId': 's1', 'added': 3, 'skipped': 0},
        'Dosyadan aktarıldı: 3 kanıt eklendi, 0 atlandı',
      ),
    ];
    for (final (type, payload, expected) in cases) {
      expect(eventText(l, _event(type, payload)), expected, reason: type);
    }
  });

  test('eventText: gerekçesiz ret satırı gerekçe yazmaz', () {
    final payloads = <Map<String, Object?>>[
      {},
      {'reason': null},
      {'reason': 7},
      {'reason': ''},
      {'reason': '  '},
    ];
    for (final payload in payloads) {
      expect(
        eventText(l, _event('brief.rejected', payload)),
        'Araştırma dosyası reddedildi',
        reason: '$payload',
      );
    }
  });

  test('eventText: bozuk kanıt olayı tür adını döndürür', () {
    final cases = <(String, Map<String, Object?>)>[
      ('idea_evidence.added', {}),
      ('idea_evidence.added', {'polarity': null}),
      ('idea_evidence.added', {'polarity': 'neutral'}),
      ('idea_evidence.added', {'polarity': 1}),
      ('idea_evidence.imported', {}),
      ('idea_evidence.imported', {'added': 3}),
      ('idea_evidence.imported', {'skipped': 1}),
      ('idea_evidence.imported', {'added': '3', 'skipped': 1}),
      ('idea_evidence.imported', {'added': 3, 'skipped': 1.5}),
    ];
    for (final (type, payload) in cases) {
      expect(eventText(l, _event(type, payload)), type, reason: '$payload');
    }
  });

  test('eventText: hipotez olayı beş türün beşini Türkçe yazar', () {
    const cases = {
      'icp': 'Hedef müşteri',
      'problem': 'Sorun',
      'channel': 'Kanal',
      'price': 'Fiyat',
      'willingness_to_pay': 'Ödeme isteği',
    };
    expect(cases.keys, HypothesisKind.values.map((k) => k.json));
    for (final MapEntry(key: kind, value: text) in cases.entries) {
      expect(
        eventText(
          l,
          _event('hypothesis.added', {'hypothesisId': 'h1', 'kind': kind}),
        ),
        'Hipotez eklendi: $text',
        reason: kind,
      );
    }
  });

  test('eventText: bozuk hipotez olayı tür adını döndürür', () {
    final payloads = <Map<String, Object?>>[
      {},
      {'hypothesisId': 'h1'},
      {'kind': null},
      {'kind': 1},
      {'kind': ''},
      {'kind': 'willingnessToPay'},
      {'kind': 'team'},
    ];
    for (final payload in payloads) {
      expect(
        eventText(l, _event('hypothesis.added', payload)),
        'hypothesis.added',
        reason: '$payload',
      );
    }
  });

  test('eventText: deney açma olayı kimlik yazmaz, veriyi okumaz', () {
    final payloads = <Map<String, Object?>>[
      {'experimentId': 'x1', 'hypothesisId': 'h1'},
      {},
    ];
    for (final payload in payloads) {
      expect(
        eventText(l, _event('experiment.added', payload)),
        'Deney açıldı',
        reason: '$payload',
      );
    }
  });

  test('eventText: deney sonucu ve kararı şimdilik tür adını döndürür', () {
    for (final type in ['experiment.result_recorded', 'experiment.decided']) {
      expect(eventText(l, _event(type, {'experimentId': 'x1'})), type);
    }
  });

  test('eventText: deney sonucu üç kaynak türünün üçünü Türkçe yazar', () {
    const cases = {
      'synthetic': 'Sentetik',
      'real': 'Gerçek',
      'unknown': 'Bilinmiyor',
    };
    expect(cases.keys, ResultSource.values.map((s) => s.json));
    for (final MapEntry(key: source, value: text) in cases.entries) {
      expect(
        eventText(
          l,
          _event('experiment.result_recorded', {
            'experimentId': 'x1',
            'source': source,
          }),
        ),
        'Deney sonucu yazıldı: $text',
        reason: source,
      );
    }
  });

  test('eventText: bozuk deney sonucu olayı tür adını döndürür', () {
    final payloads = <Map<String, Object?>>[
      {},
      {'experimentId': 'x1'},
      {'source': null},
      {'source': 1},
      {'source': ''},
      {'source': 'Real'},
      {'source': 'manual'},
    ];
    for (final payload in payloads) {
      expect(
        eventText(l, _event('experiment.result_recorded', payload)),
        'experiment.result_recorded',
        reason: '$payload',
      );
    }
  });

  test('eventText: deney kararı dört kararın dördünü Türkçe yazar', () {
    const cases = {
      'go': 'Devam',
      'pivot': 'Pivot',
      'stop': 'Bırak',
      'risk_proceed': 'Riskle ilerle',
    };
    expect(cases.keys, Decision.values.map((d) => d.json));
    for (final MapEntry(key: decision, value: text) in cases.entries) {
      expect(
        eventText(
          l,
          _event('experiment.decided', {
            'experimentId': 'x1',
            'decision': decision,
          }),
        ),
        'Deney kararı: $text',
        reason: decision,
      );
    }
  });

  test('eventText: bozuk deney kararı olayı tür adını döndürür', () {
    final payloads = <Map<String, Object?>>[
      {},
      {'experimentId': 'x1'},
      {'decision': null},
      {'decision': 1},
      {'decision': ''},
      {'decision': 'Go'},
      {'decision': 'riskProceed'},
      {'decision': 'no_go'},
    ];
    for (final payload in payloads) {
      expect(
        eventText(l, _event('experiment.decided', payload)),
        'experiment.decided',
        reason: '$payload',
      );
    }
  });
}
