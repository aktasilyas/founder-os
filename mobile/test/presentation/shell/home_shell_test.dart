import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:founder_os/l10n/app_localizations.dart';

import '../../support/app_harness.dart';

void main() {
  final l = lookupAppLocalizations(const Locale('tr'));

  testWidgets('alt gezinme: hazır olmayan sekme bilgi satırı gösterir', (
    tester,
  ) async {
    final h = AppHarness(DateTime.utc(2026, 12, 1, 12));
    await h.pump(tester);
    expect(find.text(l.notReady), findsNothing);

    await tester.tap(find.text(l.navToday));
    await tester.pumpAndSettle();
    expect(find.text(l.notReady), findsOneWidget);

    await tester.tap(find.text(l.navIdeas));
    await tester.pumpAndSettle();
    expect(find.text(l.firstRunAction), findsOneWidget);

    await h.dispose(tester);
  });

  testWidgets(
    'alt gezinme: yakalama düğmesi hazır olmayan sekmeden de açılır',
    (tester) async {
      final h = AppHarness(DateTime.utc(2026, 12, 1, 12));
      await h.pump(tester);

      await tester.tap(find.text(l.navSettings));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip(l.navCapture));
      await tester.pumpAndSettle();
      expect(find.text(l.captureTitle), findsOneWidget);

      await h.dispose(tester);
    },
  );
}
