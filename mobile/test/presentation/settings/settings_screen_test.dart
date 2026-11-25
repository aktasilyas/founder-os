import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:founder_os/domain/team/team_errors.dart';
import 'package:founder_os/l10n/app_localizations.dart';
import 'package:founder_os/presentation/common/clock_provider.dart';
import 'package:founder_os/presentation/common/status_tag.dart';
import 'package:founder_os/presentation/settings/settings_providers.dart';
import 'package:founder_os/presentation/settings/settings_screen.dart';
import 'package:founder_os/presentation/team/team_providers.dart';

import '../../support/fake_team.dart';
import '../../support/fixed_clock.dart';
import '../../support/pump_app.dart';

const _address = 'http://100.64.0.7:5080';

void main() {
  final l = lookupAppLocalizations(const Locale('tr'));
  late FakeTeamGateway gateway;
  late MemorySettingsStore store;

  /// Bağlantı durumu kartındaki metin.
  Finder status(String text) => find.descendant(
    of: find.byKey(const ValueKey('bridge-status')),
    matching: find.text(text),
  );

  Future<void> openMenu(WidgetTester t) async {
    await t.tap(find.byTooltip(l.settingsMenu));
    await t.pumpAndSettle();
  }

  Future<void> open(WidgetTester t, {String? address, String? token}) async {
    store = MemorySettingsStore(address: address, token: token);
    gateway = FakeTeamGateway();
    await pumpApp(
      t,
      const SettingsScreen(),
      overrides: [
        clockProvider.overrideWithValue(
          FixedClock(DateTime.utc(2026, 11, 25, 15)),
        ),
        teamGatewayProvider.overrideWithValue(gateway),
        bridgeSettingsStoreProvider.overrideWithValue(store),
      ],
    );
  }

  String connectedHint(String ago) =>
      l.teamDotPair(l.settingsConnectedHint, l.settingsTriedAgo(ago));

  Future<void> typeAddress(WidgetTester t, String text) async {
    await t.enterText(find.byKey(const ValueKey('bridge-address')), text);
    await t.pumpAndSettle();
  }

  Future<void> enterCode(WidgetTester t, String code) async {
    await t.tap(find.text(l.settingsPair));
    await t.pumpAndSettle();
    await t.enterText(find.byKey(const ValueKey('pair-code')), code);
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('pair-submit')));
    await t.pumpAndSettle();
  }

  testWidgets('kayıtlı adres alana gelir, eşleşme yoksa durum Eşleştirilmedi', (
    t,
  ) async {
    await open(t, address: _address);
    expect(find.text(_address), findsOneWidget);
    expect(status(l.settingsStatusNotPaired), findsOneWidget);
    expect(status(l.settingsNotPairedHint), findsOneWidget);
  });

  testWidgets('geçersiz adres alan altında hata verir, kaydedilmez', (t) async {
    await open(t);
    await typeAddress(t, 'ftp://x');
    await t.tap(find.text(l.settingsPair));
    await t.pumpAndSettle();
    expect(find.text(l.settingsAddressInvalid), findsOneWidget);
    expect(store.saveAddressCalls, 0);
    expect(find.text(l.pairInstruction), findsNothing);
  });

  testWidgets('geçerli adres kaydedilir ve sondaki / atılır', (t) async {
    await open(t);
    await typeAddress(t, '  $_address/ ');
    await t.testTextInput.receiveAction(TextInputAction.done);
    await t.pumpAndSettle();
    expect(store.address, _address);
    expect(find.text(l.settingsAddressInvalid), findsNothing);
  });

  testWidgets('Eşleştir: kod girilir, pair çağrılır, belirteç yazılır', (
    t,
  ) async {
    await open(t);
    await typeAddress(t, _address);
    await t.tap(find.text(l.settingsPair));
    await t.pumpAndSettle();
    expect(find.text(l.pairInstruction), findsOneWidget);
    await t.enterText(find.byKey(const ValueKey('pair-code')), '123456');
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('pair-submit')));
    await t.pumpAndSettle();

    expect(gateway.pairCalls, [(_address, '123456')]);
    expect(store.token, gateway.pairToken);
    expect(find.text(l.pairInstruction), findsNothing);
    expect(
      find.descendant(
        of: find.byType(SnackBar),
        matching: find.text(l.pairedNotice),
      ),
      findsOneWidget,
    );
    expect(find.byTooltip(l.settingsMenu), findsOneWidget);
    expect(find.text(l.settingsRepair), findsOneWidget);
    // Belirteç hiçbir widget metninde yok.
    expect(find.textContaining(gateway.pairToken), findsNothing);
    expect(
      find.byWidgetPredicate(
        (w) =>
            w is EditableText && w.controller.text.contains(gateway.pairToken),
      ),
      findsNothing,
    );
  });

  testWidgets('kod 6 hane olmadan Eşleştir pasif', (t) async {
    await open(t, address: _address);
    await t.tap(find.text(l.settingsPair));
    await t.pumpAndSettle();
    await t.enterText(find.byKey(const ValueKey('pair-code')), '123');
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('pair-submit')));
    await t.pumpAndSettle();
    expect(gateway.pairCalls, isEmpty);
  });

  testWidgets('yanlış kod: K3-EKRANLAR iletisi, sayfa açık, belirteç yok', (
    t,
  ) async {
    await open(t, address: _address);
    gateway.pairFailure = const Rejected('Kod yanlış.');
    await enterCode(t, '000000');
    expect(find.text(l.pairWrongCode), findsOneWidget);
    expect(find.text(l.pairInstruction), findsOneWidget);
    expect(store.token, isNull);
  });

  testWidgets('eşleştirmede köprüye ulaşılamazsa ilgili ileti çıkar', (
    t,
  ) async {
    await open(t, address: _address);
    gateway.pairFailure = const Unreachable();
    await enterCode(t, '123456');
    expect(find.text(l.bridgeUnreachableHint), findsOneWidget);
  });

  testWidgets('Bağlantıyı dene: bağlı', (t) async {
    await open(t, address: _address, token: 'tok');
    await t.tap(find.text(l.settingsTest));
    await t.pumpAndSettle();
    expect(status(l.settingsStatusConnected), findsOneWidget);
    expect(status(connectedHint(l.teamAgoNow)), findsOneWidget);
    expect(gateway.listCalls, 1);
  });

  testWidgets('Bağlantıyı dene: köprüye ulaşılamadı (health false)', (t) async {
    await open(t, address: _address, token: 'tok');
    gateway.healthy = false;
    await t.tap(find.text(l.settingsTest));
    await t.pumpAndSettle();
    expect(status(l.settingsStatusUnreachable), findsOneWidget);
    expect(status(l.settingsUnreachableHint), findsOneWidget);
    expect(gateway.listCalls, 0);
  });

  testWidgets('Bağlantıyı dene: köprüye ulaşılamadı (istek hatası)', (t) async {
    await open(t, address: _address, token: 'tok');
    gateway.healthFailure = const Unreachable();
    await t.tap(find.text(l.settingsTest));
    await t.pumpAndSettle();
    expect(status(l.settingsStatusUnreachable), findsOneWidget);
  });

  testWidgets('Bağlantıyı dene: belirteç geçersiz', (t) async {
    await open(t, address: _address, token: 'tok');
    gateway.listFailure = const Unauthorized();
    await t.tap(find.text(l.settingsTest));
    await t.pumpAndSettle();
    expect(status(l.settingsStatusUnauthorized), findsOneWidget);
    expect(status(l.settingsUnauthorizedHint), findsOneWidget);
  });

  testWidgets('Eşleşmeyi kaldır belirteci siler, durum Eşleştirilmedi', (
    t,
  ) async {
    await open(t, address: _address, token: 'tok');
    expect(status(l.settingsStatusPaired), findsOneWidget);
    await openMenu(t);
    await t.tap(find.text(l.settingsUnpair));
    await t.pumpAndSettle();
    expect(store.token, isNull);
    expect(store.address, _address);
    expect(status(l.settingsStatusNotPaired), findsOneWidget);
    expect(find.byTooltip(l.settingsMenu), findsNothing);
  });

  testWidgets('eşleşme kaldırılınca ya da adres değişince deneme anı silinir', (
    t,
  ) async {
    SettingsState read() =>
        ProviderScope.containerOf(t.element(find.byType(SettingsScreen)))
            .read(settingsControllerProvider);

    await open(t, address: _address, token: 'tok');
    await t.tap(find.text(l.settingsTest));
    await t.pumpAndSettle();
    expect(read().checkedAt, isNotNull);
    await openMenu(t);
    await t.tap(find.text(l.settingsUnpair));
    await t.pumpAndSettle();
    expect(read().checkedAt, isNull);
    expect(read().tried, isFalse);

    await open(t, address: _address, token: 'tok');
    await t.tap(find.text(l.settingsTest));
    await t.pumpAndSettle();
    expect(read().checkedAt, isNotNull);
    await typeAddress(t, 'http://100.64.0.9:5080');
    await t.testTextInput.receiveAction(TextInputAction.done);
    await t.pumpAndSettle();
    expect(read().checkedAt, isNull);
  });

  testWidgets('Eşleştir düğmesine çift dokunuş tek alt sayfa açar', (t) async {
    await open(t, address: _address);
    final button = find.text(l.settingsPair);
    await t.tap(button);
    await t.tap(button, warnIfMissed: false);
    await t.pumpAndSettle();
    expect(find.text(l.pairInstruction), findsOneWidget);
    expect(find.byKey(const ValueKey('pair-code')), findsOneWidget);
  });

  testWidgets('adres başka bir değere değişirse belirteç silinir', (t) async {
    await open(t, address: _address, token: 'tok');
    expect(status(l.settingsStatusPaired), findsOneWidget);
    await typeAddress(t, 'http://100.64.0.9:5080');
    await t.tap(find.text(l.settingsTest));
    await t.pumpAndSettle();
    expect(store.token, isNull);
    expect(store.address, 'http://100.64.0.9:5080');
    expect(status(l.settingsStatusNotPaired), findsOneWidget);
    expect(gateway.listCalls, 0);
  });

  testWidgets('aynı adres kaydedilirse belirteç korunur', (t) async {
    await open(t, address: _address, token: 'tok');
    await typeAddress(t, '$_address/');
    await t.tap(find.text(l.settingsTest));
    await t.pumpAndSettle();
    expect(store.token, 'tok');
  });

  testWidgets('eşleşmişken: Eşleştirme satırı, Eşleşti etiketi, düğmeler', (
    t,
  ) async {
    await open(t, address: _address, token: 'tok');
    expect(find.text(l.settingsPairingTitle), findsOneWidget);
    expect(find.text(l.settingsPairedLine), findsOneWidget);
    expect(find.widgetWithText(StatusTag, l.settingsPairedTag), findsOneWidget);
    expect(find.text(l.settingsRepair), findsOneWidget);
    expect(find.text(l.settingsPair), findsNothing);
    expect(find.text(l.settingsTest), findsOneWidget);
    expect(find.text(l.settingsPairNote), findsOneWidget);
    expect(find.text(l.settingsAddressLabel), findsOneWidget);
    expect(status(l.settingsPairedHint), findsOneWidget);
  });

  testWidgets('eşleşmemişken: Eşleştir düğmesi, etiket yok, menü yok', (
    t,
  ) async {
    await open(t, address: _address);
    expect(find.text(l.settingsPair), findsOneWidget);
    expect(find.text(l.settingsRepair), findsNothing);
    expect(find.text(l.settingsPairedTag), findsNothing);
    expect(find.byTooltip(l.settingsMenu), findsNothing);
    // Eşleştirme satırında da "Eşleştirilmedi" yazar.
    expect(find.text(l.settingsStatusNotPaired), findsNWidgets(2));
  });

  testWidgets('Yeniden eşleştir eşleştirme sayfasını açar', (t) async {
    await open(t, address: _address, token: 'tok');
    await t.tap(find.text(l.settingsRepair));
    await t.pumpAndSettle();
    expect(find.text(l.pairInstruction), findsOneWidget);
  });

  testWidgets('dört bağlantı durumu kendi zemin renginde', (t) async {
    Color colorOf() {
      final box = t.widget<DecoratedBox>(
        find
            .descendant(
              of: find.byKey(const ValueKey('bridge-status')),
              matching: find.byType(DecoratedBox),
            )
            .first,
      );
      return (box.decoration as BoxDecoration).color!;
    }

    await open(t, address: _address);
    final notPaired = colorOf();
    await open(t, address: _address, token: 'tok');
    await t.tap(find.text(l.settingsTest));
    await t.pumpAndSettle();
    final connected = colorOf();
    gateway.healthy = false;
    await t.tap(find.text(l.settingsTest));
    await t.pumpAndSettle();
    final unreachable = colorOf();
    gateway
      ..healthy = true
      ..listFailure = const Unauthorized();
    await t.tap(find.text(l.settingsTest));
    await t.pumpAndSettle();
    final unauthorized = colorOf();
    expect({notPaired, connected, unreachable}.length, 3);
    expect(unauthorized, notPaired);
  });

  testWidgets('metin ölçeği 2.0 ve 320 dp: taşma yok', (t) async {
    t.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    t.view.physicalSize = const Size(640, 1688);
    t.view.devicePixelRatio = 2;
    addTearDown(t.view.reset);
    await open(t, address: _address, token: 'tok');
    expect(t.takeException(), isNull);
  });
}
