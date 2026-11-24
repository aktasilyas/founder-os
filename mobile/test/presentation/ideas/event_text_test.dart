import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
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
}
