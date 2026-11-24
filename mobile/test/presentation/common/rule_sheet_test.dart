import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:founder_os/domain/ideas/violation.dart';
import 'package:founder_os/l10n/app_localizations.dart';
import 'package:founder_os/presentation/common/rule_sheet.dart';
import 'package:founder_os/presentation/common/violation_text.dart';

import '../../support/pump_app.dart';

class _Host extends StatelessWidget {
  const _Host({
    required this.violations,
    required this.onResult,
    this.researchingTitle,
    this.onGo,
  });

  final List<Violation> violations;
  final void Function(String?) onResult;
  final String? researchingTitle;
  final VoidCallback? onGo;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: TextButton(
        onPressed: () async {
          final r = await showRuleSheet(
            context,
            violations: violations,
            researchingTitle: researchingTitle,
            onGoToResearching: onGo,
          );
          onResult(r);
        },
        child: const Text('aç'),
      ),
    );
  }
}

FilledButton _button(WidgetTester t, String label) => t.widget<FilledButton>(
  find.ancestor(of: find.text(label), matching: find.byType(FilledButton)),
);

void main() {
  final l = lookupAppLocalizations(const Locale('tr'));
  final cases =
      <String, ({Violation v, String title, String body, String? code})>{
        'K1': (
          v: const K1Violation('i1'),
          title: 'Araştırmada zaten bir fikir var',
          body: 'Aynı anda tek fikir araştırılır. Önce onu karara bağla.',
          code: 'K1',
        ),
        'K3': (
          v: const K3Violation(),
          title: 'Kabul edilmiş araştırma dosyası yok',
          body:
              'Go kararı araştırmaya dayanır. No-go ve park her zaman serbest.',
          code: 'K3',
        ),
        'K4': (
          v: const K4Violation(23),
          title: 'Bu fikir havuzda yeni',
          body:
              '23 saat sonra araştırmaya alınabilir. Bekleme, hevesi gerçek '
              'ihtiyaçtan ayırmak için var.',
          code: 'K4',
        ),
        'K5': (
          v: const K5Violation('p1', 8),
          title: 'Bir projede 8 gündür kanıt yok',
          body:
              'Yeni araştırma başlamadan önce o işi ilerlet ya da dürüstçe '
              'duraklat.',
          code: 'K5',
        ),
        'K5 kanıtsız': (
          v: const K5Violation('p1', null),
          title: 'Bir projede hiç kanıt yok',
          body:
              'Yeni araştırma başlamadan önce o işi ilerlet ya da dürüstçe '
              'duraklat.',
          code: 'K5',
        ),
      };

  for (final entry in cases.entries) {
    testWidgets(
      'kural sayfası: ${entry.key} başlık ve tek paragraf gövde görünür, '
      'kod etiketi yok; gerekçe alanı açık, boşken aşılamaz',
      (tester) async {
        String? result = 'unset';
        final c = entry.value;
        await pumpApp(
          tester,
          _Host(
            violations: [c.v],
            researchingTitle: 'Kalem SDK',
            onResult: (r) => result = r,
          ),
        );
        await tester.tap(find.text('aç'));
        await tester.pumpAndSettle();

        expect(find.text(c.title), findsOneWidget);
        expect(find.text(c.body), findsOneWidget);
        expect(find.text(c.code!), findsNothing);
        expect(find.text(violationMessage(l, c.v)), findsNothing);

        // Gerekçe alanı baştan açık; boşken "Gerekçeyle aş" pasif.
        expect(find.byType(TextField), findsOneWidget);
        expect(_button(tester, 'Gerekçeyle aş').onPressed, isNull);

        await tester.enterText(find.byType(TextField), '   ');
        await tester.pump();
        expect(_button(tester, 'Gerekçeyle aş').onPressed, isNull);

        await tester.enterText(find.byType(TextField), 'Rakip dün çıktı');
        await tester.pump();
        expect(_button(tester, 'Gerekçeyle aş').onPressed, isNotNull);

        await tester.tap(find.text('Gerekçeyle aş'));
        await tester.pumpAndSettle();
        expect(find.byType(TextField), findsNothing);
        expect(result, 'Rakip dün çıktı');
      },
    );
  }

  testWidgets('Bekle: sayfa kapanır ve sonuç null', (tester) async {
    String? result = 'unset';
    await pumpApp(
      tester,
      _Host(violations: const [K3Violation()], onResult: (r) => result = r),
    );
    await tester.tap(find.text('aç'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Bekle'));
    await tester.pumpAndSettle();
    expect(find.text('Bekle'), findsNothing);
    expect(result, isNull);
  });

  testWidgets('birden çok ihlal sırasıyla aynı sayfada', (tester) async {
    await pumpApp(
      tester,
      _Host(
        violations: const [K1Violation('i1'), K4Violation(5)],
        onResult: (_) {},
      ),
    );
    await tester.tap(find.text('aç'));
    await tester.pumpAndSettle();
    final k1 = tester.getTopLeft(
      find.text(ruleTitle(l, const K1Violation('i1'))),
    );
    final k4 = tester.getTopLeft(find.text(ruleTitle(l, const K4Violation(5))));
    expect(k1.dy, lessThan(k4.dy));
  });

  testWidgets('K1: araştırmadaki fikrin adı ve ona gitme eylemi görünür', (
    tester,
  ) async {
    var went = 0;
    await pumpApp(
      tester,
      _Host(
        violations: const [K1Violation('i1')],
        researchingTitle: 'Kalem SDK',
        onGo: () => went++,
        onResult: (_) {},
      ),
    );
    await tester.tap(find.text('aç'));
    await tester.pumpAndSettle();
    // İlgili öğe kutuda (başlık ve chevron); eylem "Fikre git".
    expect(find.text('Kalem SDK'), findsOneWidget);
    expect(find.byIcon(LucideIcons.chevron_right), findsOneWidget);
    await tester.tap(find.text('Fikre git'));
    await tester.pumpAndSettle();
    expect(went, 1);
    expect(find.text('Bekle'), findsNothing);
  });
}
