import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:founder_os/domain/team/team_errors.dart';
import 'package:founder_os/l10n/app_localizations.dart';
import 'package:founder_os/presentation/settings/settings_screen.dart';
import 'package:founder_os/presentation/team/team_providers.dart';

import '../../support/fake_team.dart';
import '../../support/pump_app.dart';

const _address = 'http://100.64.0.7:5080';

void main() {
  final l = lookupAppLocalizations(const Locale('tr'));
  late FakeTeamGateway gateway;
  late MemorySettingsStore store;

  Future<void> open(WidgetTester t, {String? address, String? token}) async {
    store = MemorySettingsStore(address: address, token: token);
    gateway = FakeTeamGateway();
    await pumpApp(
      t,
      const SettingsScreen(),
      overrides: [
        teamGatewayProvider.overrideWithValue(gateway),
        bridgeSettingsStoreProvider.overrideWithValue(store),
      ],
    );
  }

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
    expect(find.text(l.settingsStatusNotPaired), findsOneWidget);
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
    expect(find.text(l.settingsUnpair), findsOneWidget);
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
    expect(
      find.text(l.settingsStatusTried(l.settingsStatusConnected)),
      findsOneWidget,
    );
    expect(gateway.listCalls, 1);
  });

  testWidgets('Bağlantıyı dene: köprüye ulaşılamadı (health false)', (t) async {
    await open(t, address: _address, token: 'tok');
    gateway.healthy = false;
    await t.tap(find.text(l.settingsTest));
    await t.pumpAndSettle();
    expect(
      find.text(l.settingsStatusTried(l.settingsStatusUnreachable)),
      findsOneWidget,
    );
    expect(gateway.listCalls, 0);
  });

  testWidgets('Bağlantıyı dene: köprüye ulaşılamadı (istek hatası)', (t) async {
    await open(t, address: _address, token: 'tok');
    gateway.healthFailure = const Unreachable();
    await t.tap(find.text(l.settingsTest));
    await t.pumpAndSettle();
    expect(
      find.text(l.settingsStatusTried(l.settingsStatusUnreachable)),
      findsOneWidget,
    );
  });

  testWidgets('Bağlantıyı dene: belirteç geçersiz', (t) async {
    await open(t, address: _address, token: 'tok');
    gateway.listFailure = const Unauthorized();
    await t.tap(find.text(l.settingsTest));
    await t.pumpAndSettle();
    expect(
      find.text(l.settingsStatusTried(l.settingsStatusUnauthorized)),
      findsOneWidget,
    );
  });

  testWidgets('Eşleşmeyi kaldır belirteci siler, durum Eşleştirilmedi', (
    t,
  ) async {
    await open(t, address: _address, token: 'tok');
    expect(find.text(l.settingsStatusPaired), findsOneWidget);
    await t.tap(find.text(l.settingsUnpair));
    await t.pumpAndSettle();
    expect(store.token, isNull);
    expect(store.address, _address);
    expect(find.text(l.settingsStatusNotPaired), findsOneWidget);
    expect(find.text(l.settingsUnpair), findsNothing);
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
    expect(find.text(l.settingsStatusPaired), findsOneWidget);
    await typeAddress(t, 'http://100.64.0.9:5080');
    await t.tap(find.text(l.settingsTest));
    await t.pumpAndSettle();
    expect(store.token, isNull);
    expect(store.address, 'http://100.64.0.9:5080');
    expect(find.text(l.settingsStatusNotPaired), findsOneWidget);
    expect(gateway.listCalls, 0);
  });

  testWidgets('aynı adres kaydedilirse belirteç korunur', (t) async {
    await open(t, address: _address, token: 'tok');
    await typeAddress(t, '$_address/');
    await t.tap(find.text(l.settingsTest));
    await t.pumpAndSettle();
    expect(store.token, 'tok');
  });
}
