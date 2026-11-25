import 'package:flutter/material.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:founder_os/domain/team/team_job.dart';
import 'package:founder_os/l10n/app_localizations.dart';
import 'package:founder_os/presentation/brief/agent_bridge.dart';
import 'package:founder_os/presentation/common/clock_provider.dart';
import 'package:founder_os/presentation/common/status_tag.dart';
import 'package:founder_os/presentation/team/document_screen.dart';
import 'package:founder_os/presentation/theme/app_colors.dart';

import '../../support/fake_agent_bridge.dart';
import '../../support/fixed_clock.dart';
import '../../support/pump_app.dart';
import '../../support/team_details.dart';

void main() {
  final l = lookupAppLocalizations(const Locale('tr'));

  // Yerel 25 Kasım 16:00; belge yerel 15:02'de yazıldı.
  final now = DateTime(2026, 11, 25, 16).toUtc();

  Future<FakeAgentBridge> open(
    WidgetTester t,
    String body, {
    ProjectDocument? document,
  }) async {
    final bridge = FakeAgentBridge();
    t.view.physicalSize = const Size(780, 1688);
    t.view.devicePixelRatio = 2;
    addTearDown(t.view.reset);
    await pumpApp(
      t,
      DocumentScreen(
        document: document ?? ProjectDocument(title: 'Kapsam', body: body),
      ),
      overrides: [
        agentBridgeProvider.overrideWithValue(bridge),
        clockProvider.overrideWithValue(FixedClock(now)),
      ],
    );
    return bridge;
  }

  ProjectDocument written(
    String body, {
    TeamStage stage = TeamStage.scope,
    String agent = 'sef',
    DateTime? at,
  }) => ProjectDocument(
    title: 'Kapsam',
    body: body,
    agent: agent,
    stage: stage,
    projectName: 'Fatura Takibi',
    writtenAt: at ?? DateTime(2026, 11, 25, 15, 2).toUtc(),
  );

  testWidgets('üst bilgi: yazan rol, proje ve saat, öneri etiketi', (t) async {
    await open(t, '', document: written(scopeDoc));
    expect(find.text(l.documentWrittenBy(l.teamAgentChief)), findsOneWidget);
    expect(
      find.text(l.teamDotPair('Fatura Takibi', l.documentToday('15:02'))),
      findsOneWidget,
    );
    expect(find.bySemanticsLabel(l.teamAgentChief), findsOneWidget);
    final tag = t.widget<StatusTag>(find.byType(StatusTag));
    expect(tag.label, l.documentRecommendationGo);
    expect(tag.tone, StatusTone.go);
  });

  testWidgets('önceki günün belgesinde tarih ve saat', (t) async {
    await open(
      t,
      '',
      document: written('Metin', at: DateTime(2026, 11, 23, 9, 5).toUtc()),
    );
    expect(
      find.text(l.teamDotPair('Fatura Takibi', '23 Kasım 09:05')),
      findsOneWidget,
    );
    expect(find.byType(StatusTag), findsNothing);
  });

  testWidgets('inceleme belgesinde hüküm etiketi; başlıksız belgede yok', (
    t,
  ) async {
    await open(
      t,
      '',
      document: written(
        reviewDoc,
        stage: TeamStage.review,
        agent: 'inceleyici',
      ),
    );
    final tag = t.widget<StatusTag>(find.byType(StatusTag));
    expect(tag.label, l.documentVerdictMergeable);
    expect(tag.tone, StatusTone.go);
    await open(t, '', document: written('Düz metin', stage: TeamStage.review));
    expect(find.byType(StatusTag), findsNothing);
  });

  testWidgets('Markdown stilleri: başlık 15 SemiBold, paragraf 13 ikincil', (
    t,
  ) async {
    await open(t, '## Öneri\n\nGövde metni [bağlantı](https://x.test).\n');
    final sheet = t.widget<MarkdownBody>(find.byType(MarkdownBody)).styleSheet!;
    final c = AppColors.of(t.element(find.byType(MarkdownBody)));
    expect(sheet.h2?.fontSize, 15);
    expect(sheet.h2?.fontWeight, FontWeight.w600);
    expect(sheet.h2?.color, c.textPrimary);
    expect(sheet.p?.fontSize, 13);
    expect(sheet.p?.color, c.textSecondary);
    expect(sheet.a?.color, c.accent);
  });

  Finder richText(String s) => find.textContaining(s, findRichText: true);

  testWidgets('Markdown: başlık büyük, liste madde işaretiyle', (t) async {
    await open(t, '# Ana başlık\n\nGövde metni.\n\n- Birinci\n- İkinci\n');
    expect(find.text('Kapsam'), findsOneWidget);
    expect(richText('Ana başlık'), findsWidgets);
    expect(richText('Birinci'), findsWidgets);
    expect(find.text('•'), findsNWidgets(2));
    // Başlık satırı gövde satırından yüksek.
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
    t.widget<MarkdownBody>(find.byType(MarkdownBody)).onTapLink!(
      'Paraşüt',
      'https://parasut.com/fiyat',
      '',
    );
    await t.pumpAndSettle();
    expect(bridge.opened, [Uri.parse('https://parasut.com/fiyat')]);
    t.widget<MarkdownBody>(find.byType(MarkdownBody)).onTapLink!(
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
