import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:founder_os/app/app.dart';
import 'package:founder_os/domain/ideas/idea_status.dart';
import 'package:founder_os/l10n/app_localizations.dart';

import '../support/app_harness.dart';

// Figma çerçevesindeki saat: 24 Kasım; öğle UTC her saat diliminde aynı gün.
final _now = DateTime.utc(2026, 11, 24, 12);

// Figma'daki durum çubuğu payı (9:41 satırı).
const _statusBar = 44.0;

/// Figma örnek verisi: biri araştırmada, ikisi 1 saatlik havuzda.
Future<AppHarness> _figmaSample() async {
  final h = AppHarness(_now.subtract(const Duration(hours: 26)));
  final research = await h.repo.capture(
    title: "Flutter için kalem ve PDF işaretleme SDK'sı (ücretli paket)",
    importance: Importance.high,
  );
  h.clock.advance(const Duration(hours: 25));
  await h.repo.startResearch(research.id);
  await h.repo.capture(
    title: 'Microsoft Fabric kapasite ve maliyet bekçisi',
    pitch:
        'Fabric kapasitesi beklenmedik biçimde doluyor ya da boşa ödeniyor; '
        'ekipler faturayı ve kısıtlamayı olaydan sonra fark ediyor.',
    importance: Importance.medium,
  );
  await h.repo.capture(
    title:
        'Flutter uygulamaları için mağaza uyum kiti '
        '(gizlilik beyanı, rıza, hesap silme)',
    pitch:
        'Play Veri Güvenliği formu, gizlilik manifesti ve hesap silme akışı '
        'tek pakette.',
    importance: Importance.low,
  );
  h.clock.advance(const Duration(hours: 1));
  return h;
}

/// A10 örnek verisi: Go bugün (24 Kasım), No-go 22 Kasım, Park 20 Kasım (12 Ocak'ta
/// yeniden bak).
Future<AppHarness> _decidedSample() async {
  final h = AppHarness(DateTime.utc(2026, 11, 19, 12));
  final go = await h.repo.capture(
    title: "Flutter için kalem ve PDF işaretleme SDK'sı",
    importance: Importance.high,
  );
  final noGo = await h.repo.capture(
    title: 'Dijital davetiye ve LCV',
    importance: Importance.medium,
  );
  final park = await h.repo.capture(
    title: 'Pazaryeri soru asistanı',
    importance: Importance.low,
  );
  h.clock.advance(const Duration(days: 1));
  await h.repo.decide(
    park.id,
    verdict: Verdict.parked,
    rationale: 'Bankalar paket olarak dağıtıyor; pazar netleşince bakılır.',
    revisitAt: DateTime.utc(2027, 1, 12),
  );
  h.clock.advance(const Duration(days: 2));
  await h.repo.decide(
    noGo.id,
    verdict: Verdict.noGo,
    rationale: 'Ücretsiz Türkçe araçlar var; misafir verisi tutmak gerekir.',
  );
  await h.repo.startResearch(go.id);
  h.clock.advance(const Duration(days: 2));
  await h.repo.decide(
    go.id,
    verdict: Verdict.go,
    rationale: 'Orta kesim boş, çizim motoru hazır.',
    rejectedAlternative: 'Önce Fabric bekçisini araştırmak',
    overrideReason: "Araştırma dosyası M2'de geliyor",
  );
  return h;
}

/// Golden'da imleç yanıp sönmesin; gölgeler Figma'daki gibi bulanık çizilsin
/// (test ortamı gölgeleri varsayılan olarak keskin çizer). Bayraklar test
/// gövdesi bitmeden geri alınır; çerçeve bunu denetler.
void _golden(String name, Future<void> Function(WidgetTester) body) {
  testWidgets(name, (tester) async {
    EditableText.debugDeterministicCursor = true;
    debugDisableShadows = false;
    try {
      await body(tester);
    } finally {
      EditableText.debugDeterministicCursor = false;
      debugDisableShadows = true;
    }
  });
}

void main() {
  final l = lookupAppLocalizations(const Locale('tr'));

  _golden('A1 · Fikirler', (tester) async {
    final h = await _figmaSample();
    await h.pump(tester, topInset: _statusBar);
    await expectLater(find.byType(FounderOsApp), matchesGoldenFile('A1.png'));
    await h.dispose(tester);
  });

  _golden('A2 · Fikir yakala', (tester) async {
    final h = await _figmaSample();
    await h.pump(tester, topInset: _statusBar);
    await tester.tap(find.byTooltip(l.navCapture));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('capture-title')),
      'Not uygulamasına sesli özet',
    );
    await tester.pumpAndSettle();
    await expectLater(find.byType(FounderOsApp), matchesGoldenFile('A2.png'));
    await h.dispose(tester);
  });

  _golden('C1 · İlk açılış', (tester) async {
    final h = AppHarness(_now);
    await h.pump(tester, topInset: _statusBar);
    await expectLater(find.byType(FounderOsApp), matchesGoldenFile('C1.png'));
    await h.dispose(tester);
  });

  _golden('A9 · Karar ver', (tester) async {
    final h = await _figmaSample();
    await h.pump(tester, topInset: _statusBar);
    await tester.tap(find.text(l.decide));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('verdict-go')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('decision-rationale')),
      'Orta kesim boş, çizim motoru hazır. İlk iş fiyatı açık yazan tek '
      'sayfalık tanıtım.',
    );
    await tester.enterText(
      find.byKey(const ValueKey('decision-rejected')),
      'Önce Fabric bekçisini araştırmak',
    );
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    await expectLater(find.byType(FounderOsApp), matchesGoldenFile('A9.png'));
    await h.dispose(tester);
  });

  _golden('A10 · Karara bağlanan', (tester) async {
    final h = await _decidedSample();
    await h.pump(tester, topInset: _statusBar);
    await tester.tap(find.byKey(const ValueKey('counter-decided')));
    await tester.pumpAndSettle();
    await expectLater(find.byType(FounderOsApp), matchesGoldenFile('A10.png'));
    await h.dispose(tester);
  });
}
