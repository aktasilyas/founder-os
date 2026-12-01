import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:founder_os/presentation/settings/pair_sheet.dart';
import 'package:founder_os/presentation/settings/settings_providers.dart';

import '../../support/late_close_harness.dart';

/// ALPHA-A3b: eşleştirme sürerken kapatılan sayfa, eşleşme geç bitince
/// alttaki ekranı kapatmaz. Yalnız sahte denetleyici; köprü ve cihaz yok.
void main() {
  Future<_GatedSettings> open(WidgetTester tester) async {
    final controller = _GatedSettings();
    await pumpBelowScreen(
      tester,
      overrides: [settingsControllerProvider.overrideWith(() => controller)],
    );
    unawaited(showPairSheet(belowContext(tester)));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const ValueKey('pair-code')), '123456');
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('pair-submit')));
    await tester.pump();
    expect(controller.calls, 1);
    return controller;
  }

  for (final outcome in [PairOutcome.paired, PairOutcome.wrongCode]) {
    testWidgets('${outcome.name}: kapanış animasyonunda geç biten eşleşme '
        'alttaki ekranı kapatmaz', (tester) async {
      final controller = await open(tester);
      await closeMidAnimation(tester, PairSheet);
      controller.gate.complete(outcome);
      await tester.pumpAndSettle();
      expectBelowIntact(tester);
    });

    testWidgets('${outcome.name}: sayfa söküldükten sonra geç biten eşleşme '
        'alttaki ekranı kapatmaz', (tester) async {
      final controller = await open(tester);
      await closeFully(tester, PairSheet);
      controller.gate.complete(outcome);
      await tester.pumpAndSettle();
      expectBelowIntact(tester);
    });
  }
}

/// Depoya ve köprüye dokunmayan denetleyici; `pair` [gate]'i bekler.
class _GatedSettings extends SettingsController {
  final gate = Completer<PairOutcome>();
  int calls = 0;

  @override
  SettingsState build() => const SettingsState(loaded: true);

  @override
  Future<PairOutcome> pair(String code) {
    calls++;
    return gate.future;
  }
}
