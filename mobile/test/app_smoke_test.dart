import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:founder_os/l10n/app_localizations.dart';

import 'support/app_harness.dart';

void main() {
  testWidgets('uygulama Fikirler sekmesiyle açılır', (tester) async {
    final l = lookupAppLocalizations(const Locale('tr'));
    final h = AppHarness(DateTime.utc(2026, 12, 1, 12));
    await h.pump(tester);
    expect(find.text(l.navIdeas), findsOneWidget);
    expect(find.text(l.firstRunTitle), findsOneWidget);
    await h.dispose(tester);
  });
}
