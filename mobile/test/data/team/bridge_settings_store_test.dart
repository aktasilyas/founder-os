import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:founder_os/data/team/bridge_settings_store.dart';
import 'package:founder_os/domain/team/bridge_settings.dart';

void main() {
  group('normalizeBaseUrl', () {
    const cases = <String, String?>{
      'http://100.64.0.1:5080': 'http://100.64.0.1:5080',
      'http://100.64.0.1:5080/': 'http://100.64.0.1:5080',
      '  http://pc.tailnet.ts.net:5080//  ': 'http://pc.tailnet.ts.net:5080',
      'HTTPS://Pc.Example.com/': 'https://pc.example.com',
      'http://host/base/': 'http://host/base',
      '': null,
      '   ': null,
      '100.64.0.1:5080': null,
      'ftp://host': null,
      'http://': null,
      'http://host?x=1': null,
      'http://host#a': null,
      'http://u:p@host': null,
      'http://ho st': null,
    };
    cases.forEach((input, expected) {
      test('"$input" -> $expected', () {
        expect(normalizeBaseUrl(input), expected);
      });
    });
  });

  group('SecureBridgeSettingsStore', () {
    late FlutterSecureStorage secure;
    late SecureBridgeSettingsStore store;

    setUp(() {
      FlutterSecureStorage.setMockInitialValues({});
      secure = const FlutterSecureStorage();
      store = SecureBridgeSettingsStore(secure);
    });

    test('boşken read null', () async {
      expect(await store.read(), isNull);
    });

    test('yalnız adres varsa read null, readAddress adresi verir', () async {
      await store.saveAddress('http://h:1');
      expect(await store.read(), isNull);
      expect(await store.readAddress(), 'http://h:1');
    });

    test(
      'adres ve belirteçle read dolu; belirteç güvenli depoya yazılır',
      () async {
        await store.saveAddress('http://h:1');
        await store.saveToken('gizli-belirtec');
        final s = await store.read();
        expect(s!.baseUrl, 'http://h:1');
        expect(s.token, 'gizli-belirtec');
        expect((await secure.readAll()).values, contains('gizli-belirtec'));
      },
    );

    test('clearToken sonrası read null, adres kalır', () async {
      await store.saveAddress('http://h:1');
      await store.saveToken('t');
      await store.clearToken();
      expect(await store.read(), isNull);
      expect(await store.readAddress(), 'http://h:1');
    });

    test('toString belirteci göstermez', () {
      const s = BridgeSettings(baseUrl: 'http://h', token: 'gizli');
      expect(s.toString(), isNot(contains('gizli')));
    });
  });
}
