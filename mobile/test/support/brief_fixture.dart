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

/// Figma A8 örnek verisi (üç rakip, iki şikâyet, dört sorgu); [over] üst
/// düzey alanları değiştirir. Örnek metinler gerçek araştırma değildir.
Map<String, Object?> richBriefJson(
  String ideaId, {
  Map<String, Object?> over = const {},
}) => {
  'ideaId': ideaId,
  'summary':
      'Orta kesimde açık fiyatlı, kalem odaklı bir kit yok. Kurumsal '
      "SDK'lar teklifle satılıyor, ücretsiz paketler temel kalıyor. "
      'Talebin büyüklüğü belirsiz.',
  'problem': {
    'who': 'Flutter ile eğitim, saha formu ve not uygulaması yapan ekipler',
    'pain':
        'Kalem ve PDF işaretleme için ya temel paketlere ya da teklifle '
        "satılan kurumsal SDK'lara mahkûmlar",
    'currentAlternatives': [
      'Nutrient',
      'Syncfusion',
      "pub.dev'deki ücretsiz paketler",
    ],
  },
  'demandSignals': [
    {
      'sourceUrl': 'https://pub.dev/packages?q=pdf+annotation',
      'accessedAt': '2026-11-24',
      'claim': 'Ücretsiz işaretleme paketleri düzenli güncelleniyor',
      'strength': 'medium',
    },
    {
      'sourceUrl': 'https://www.reddit.com/r/FlutterDev/',
      'accessedAt': '2026-11-24',
      'claim': 'Kalem gecikmesi şikâyetleri forumlarda tekrar ediyor',
      'strength': 'weak',
    },
  ],
  'trends': [
    {
      'sourceUrl': 'https://trends.google.com/trends/explore?q=flutter',
      'accessedAt': '2026-11-24',
      'term': '"flutter pdf annotation" araması son 12 ayda yatay',
      'direction': 'flat',
    },
  ],
  'competitors': [
    {
      'sourceUrl': 'https://www.nutrient.io/sdk/flutter/',
      'accessedAt': '2026-11-24',
      'name': 'Nutrient',
      'pricing': 'yalnızca teklifle',
      'gaps': ['küçük ekip için pahalı ve yavaş satın alma'],
    },
    {
      'sourceUrl': 'https://pub.dev/packages/syncfusion_flutter_pdfviewer',
      'accessedAt': '2026-11-24',
      'name': 'Syncfusion',
      'pricing': 'küçük ekiplere ücretsiz topluluk lisansı',
      'gaps': ['kalem desteği sınırlı'],
    },
    {
      'sourceUrl': 'https://www.compdf.com/flutter',
      'accessedAt': '2026-11-24',
      'name': 'ComPDF',
      'pricing': 'teklifle',
      'gaps': ['kalem odaklı değil'],
    },
  ],
  'complaints': [
    {
      'sourceUrl': 'https://github.com/flutter/flutter/issues',
      'accessedAt': '2026-11-24',
      'theme': 'Kalem gecikmesi',
      'paraphrase':
          "Çizgi parmağın gerisinde kalıyor; düşük uçlu Android'de daha "
          'belirgin.',
    },
    {
      'sourceUrl': 'https://www.reddit.com/r/FlutterDev/',
      'accessedAt': '2026-11-24',
      'theme': 'Fiyat belirsizliği',
      'paraphrase': 'Fiyatı öğrenmek için satışla görüşmek gerekiyor.',
    },
  ],
  'regulatory': [
    {
      'sourceUrl': 'https://www.kvkk.gov.tr/',
      'accessedAt': '2026-11-24',
      'topic': 'Kişisel veri',
      'risk': 'SDK kullanıcı verisi toplamazsa yük doğmaz',
      'mitigation': 'telemetri yok, lisans doğrulaması çevrimdışı',
    },
  ],
  'platformOptions': [
    {
      'platform': 'pub.dev paketi ve lisans anahtarı',
      'why': 'alıcı zaten orada arıyor',
      'tradeoff': 'korsan kullanıma açık',
    },
    {
      'platform': 'Kaynak kodlu lisans',
      'why': 'kurumsal alıcı kaynak ister',
      'tradeoff': 'destek yükü artar',
    },
  ],
  'risks': [
    'Ücretsiz topluluk lisansı küçük ekipleri tutabilir',
    'Her Flutter sürümünde uyum bakımı',
    'Tek kişilik destek yükü',
  ],
  'openQuestions': [
    'Kaç ekip yıllık lisansa para verir?',
    'Kalem desteği rakipte gerçekte ne düzeyde?',
  ],
  'recommendation': {
    'verdict': 'go',
    'rationale':
        "Kurumsal SDK'lar teklifle satılıyor, ücretsiz paketler temel "
        'kalıyor. Aradaki boşluk küçük bir ekibin açık fiyatlı bir kitle '
        'girebileceği kadar net. Talebin büyüklüğü ucuz bir sınamayla '
        'ölçülmeli.',
    'confidence': 'medium',
  },
  'searchLog': [
    'flutter pdf annotation sdk pricing',
    'flutter stylus latency issue',
    'syncfusion community license terms',
    'flutter handwriting package',
  ],
  ...over,
};
