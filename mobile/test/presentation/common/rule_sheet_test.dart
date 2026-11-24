import 'package:flutter/material.dart';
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
  final cases = <String, Violation>{
    'K1': const K1Violation('i1'),
    'K3': const K3Violation(),
    'K4': const K4Violation(23),
    'K5': const K5Violation('p1', 8),
  };

  for (final entry in cases.entries) {
    testWidgets(
      'kural sayfası: ${entry.key} metni görünür, gerekçe boşken aşılamaz',
      (tester) async {
        String? result = 'unset';
        await pumpApp(
          tester,
          _Host(
            violations: [entry.value],
            researchingTitle: 'Kalem SDK',
            onResult: (r) => result = r,
          ),
        );
        await tester.tap(find.text('aç'));
        await tester.pumpAndSettle();

        expect(find.text(violationMessage(l, entry.value)), findsOneWidget);
        expect(find.byType(TextField), findsNothing);

        await tester.tap(find.text('Gerekçeyle aş'));
        await tester.pumpAndSettle();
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
    expect(find.text('Araştırmadaki fikir: Kalem SDK'), findsOneWidget);
    await tester.tap(find.text('Araştırmadakine git'));
    await tester.pumpAndSettle();
    expect(went, 1);
    expect(find.text('Bekle'), findsNothing);
  });
}
