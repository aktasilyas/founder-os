import 'dart:convert';

/// Geçerli en küçük araştırma dosyası (iki rakip); [over] üst düzey alanları
/// değiştirir.
Map<String, Object?> briefJson(
  String ideaId, {
  Map<String, Object?> over = const {},
}) => {
  'ideaId': ideaId,
  'summary': 'Orta kesimde fiyatı açık yazan kimse yok.',
  'problem': {
    'who': 'Flutter ekipleri',
    'pain': 'PDF işaretleme için hazır paket pahalı',
    'currentAlternatives': <Object>[],
  },
  'demandSignals': <Object>[],
  'trends': <Object>[],
  'competitors': [
    {
      'name': 'Rakip A',
      'gaps': <Object>[],
      'sourceUrl': 'https://rakip-a.example.com/fiyat',
      'accessedAt': '2026-11-24',
    },
    {
      'name': 'Rakip B',
      'gaps': <Object>[],
      'sourceUrl': 'https://rakip-b.example.com/',
      'accessedAt': '2026-11-24',
    },
  ],
  'complaints': <Object>[],
  'regulatory': <Object>[],
  'platformOptions': <Object>[],
  'risks': <Object>[],
  'openQuestions': <Object>[],
  'recommendation': {
    'verdict': 'go',
    'rationale': 'Orta kesim boş.',
    'confidence': 'medium',
  },
  'searchLog': <Object>[],
  ...over,
};

/// İki şema hatalı dosya: `competitors.0.sourceUrl` ve
/// `recommendation.rationale` (KAPSAM §5.3 örneği).
Map<String, Object?> briefJsonWithTwoIssues(String ideaId) {
  final base = briefJson(ideaId);
  final competitors = [
    for (final c in base['competitors']! as List<Object?>)
      Map<String, Object?>.of(c! as Map<String, Object?>),
  ];
  competitors[0]['sourceUrl'] = 'https://';
  return briefJson(
    ideaId,
    over: {
      'competitors': competitors,
      'recommendation': {
        'verdict': 'go',
        'rationale': '',
        'confidence': 'medium',
      },
    },
  );
}

/// Ajanın tüm yanıtı: açıklama, ```json bloğu ve sonrası.
String agentReply(Map<String, Object?> json) =>
    'Araştırmayı bitirdim, özet aşağıda.\n\n'
    '```json\n${const JsonEncoder.withIndent('  ').convert(json)}\n```\n\n'
    'Kararı sen ver.';
