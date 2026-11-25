import 'package:flutter/material.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:founder_os/l10n/app_localizations.dart';
import 'package:founder_os/presentation/brief/agent_bridge.dart';
import 'package:founder_os/presentation/team/document_screen.dart';

import '../../support/fake_agent_bridge.dart';
import '../../support/pump_app.dart';

void main() {
  final l = lookupAppLocalizations(const Locale('tr'));

  Future<FakeAgentBridge> open(WidgetTester t, String body) async {
    final bridge = FakeAgentBridge();
    t.view.physicalSize = const Size(780, 1688);
    t.view.devicePixelRatio = 2;
    addTearDown(t.view.reset);
    await pumpApp(
      t,
      DocumentScreen(
        document: ProjectDocument(title: 'Kapsam', body: body),
      ),
      overrides: [agentBridgeProvider.overrideWithValue(bridge)],
    );
    return bridge;
  }

  Finder richText(String s) => find.textContaining(s, findRichText: true);

  testWidgets('Markdown: başlık büyük, liste madde işaretiyle', (t) async {
    await open(t, '# Ana başlık\n\nGövde metni.\n\n- Birinci\n- İkinci\n');
    expect(find.text('Kapsam'), findsOneWidget);
    expect(richText('Ana başlık'), findsWidgets);
    expect(richText('Birinci'), findsWidgets);
    expect(find.text('•'), findsNWidgets(2));
    // Başlık satırı (titleL, 28) gövde satırından (body, 20) yüksek.
    double height(String s) => t.getSize(richText(s).last).height;
    expect(height('Ana başlık'), greaterThan(height('Gövde metni.')));
  });

  testWidgets('30 KB belge açılır ve kaydırılır', (t) async {
    final body = StringBuffer();
    for (var i = 0; body.length < 30 * 1024; i++) {
      body.writeln('## Bölüm $i\n\nSatır $i: ${'metin ' * 30}\n');
    }
    await open(t, body.toString());
    expect(t.takeException(), isNull);
    await t.drag(find.byType(Scrollable).first, const Offset(0, -3000));
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
  });

  testWidgets('kopyala panoya yazar ve "Kopyalandı" der', (t) async {
    final bridge = await open(t, 'Kopyalanacak metin');
    await t.tap(find.byTooltip(l.documentCopy));
    await t.pumpAndSettle();
    expect(bridge.copied, ['Kopyalanacak metin']);
    expect(find.text(l.documentCopied), findsOneWidget);
  });

  testWidgets('bağlantı dış tarayıcı köprüsünü çağırır; javascript: açılmaz', (
    t,
  ) async {
    final bridge = await open(
      t,
      'Kaynak: [Paraşüt](https://parasut.com/fiyat)',
    );
    expect(richText('Paraşüt'), findsWidgets);
    // Seçilebilir metinde bağlantı Markdown'ın onTapLink'iyle açılır.
    t.widget<Markdown>(find.byType(Markdown)).onTapLink!(
      'Paraşüt',
      'https://parasut.com/fiyat',
      '',
    );
    await t.pumpAndSettle();
    expect(bridge.opened, [Uri.parse('https://parasut.com/fiyat')]);
    t.widget<Markdown>(find.byType(Markdown)).onTapLink!(
      'x',
      'javascript:alert(1)',
      '',
    );
    expect(bridge.opened, hasLength(1));
  });

  testWidgets('görsel indirilmez, alt metni görünür', (t) async {
    final bridge = await open(t, '![Ekran görüntüsü](https://x.test/a.png)');
    expect(find.text('Ekran görüntüsü'), findsOneWidget);
    expect(find.byType(Image), findsNothing);
    expect(bridge.opened, isEmpty);
  });
}
