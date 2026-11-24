import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:founder_os/app/platform_agent_bridge.dart';
import 'package:founder_os/domain/brief/brief_extraction.dart';
import 'package:founder_os/presentation/brief/agent_bridge.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('shareFromMessage', () {
    test('null mesaj null', () {
      expect(shareFromMessage(null), isNull);
    });

    test('metin paylaşımı SharedText', () {
      final share = shareFromMessage({
        'kind': 'text',
        'text': 'yanıt ```json {"a":1}```',
      });
      expect((share! as SharedText).text, 'yanıt ```json {"a":1}```');
    });

    test('dosya baytları UTF-8 çözülür', () {
      // {"ö":1} UTF-8 baytları.
      final share = shareFromMessage({
        'kind': 'file',
        'name': 'brief.json',
        'bytes': Uint8List.fromList(const [
          0x7B, 0x22, 0xC3, 0xB6, 0x22, 0x3A, 0x31, 0x7D, //
        ]),
      });
      final file = share! as SharedFile;
      expect(file.name, 'brief.json');
      expect(file.text, '{"ö":1}');
    });

    test('UTF-8 olmayan dosya SharedUnreadable', () {
      expect(
        shareFromMessage({
          'kind': 'file',
          'name': 'bozuk.json',
          'bytes': Uint8List.fromList(const [0xFF, 0xFE, 0x00]),
        }),
        isA<SharedUnreadable>(),
      );
    });

    test('sınırı aşan paylaşım SharedTooLarge', () {
      expect(shareFromMessage({'kind': 'tooLarge'}), isA<SharedTooLarge>());
    });

    test('bozuk ya da bilinmeyen mesaj SharedUnreadable, hata atmaz', () {
      for (final msg in <Object?>[
        {'kind': 'unreadable'},
        {'kind': 'text'},
        {'kind': 'text', 'text': 3},
        {'kind': 'file', 'name': 'a.json'},
        {'kind': 'file', 'bytes': 'yazı'},
        {'kind': 'resim'},
        <Object?, Object?>{},
        'düz metin',
        42,
      ]) {
        expect(shareFromMessage(msg), isA<SharedUnreadable>(), reason: '$msg');
      }
    });

    test('dosya adı yoksa varsayılan ad', () {
      final share = shareFromMessage({
        'kind': 'file',
        'bytes': Uint8List.fromList(const [0x7B, 0x7D]),
      });
      expect((share! as SharedFile).text, '{}');
    });
  });

  test(
    'decodeUtf8OrNull BOM ile başlayan metni çözer, geçersiz baytta null',
    () {
      // dart:convert baştaki BOM'u atar; kalsa da extractBriefJson atardı.
      expect(decodeUtf8OrNull(const [0xEF, 0xBB, 0xBF, 0x7B, 0x7D]), '{}');
      expect(decodeUtf8OrNull(const [0xC3]), isNull);
    },
  );

  group('readCapped', () {
    Stream<Uint8List> chunks(int count, int size) =>
        Stream.fromIterable([for (var i = 0; i < count; i++) Uint8List(size)]);

    test('sınır içinde tüm baytlar', () async {
      final bytes = await readCapped(chunks(3, 10), cap: 30);
      expect(bytes, hasLength(30));
    });

    test('sınır aşılınca null ve akış bırakılır', () async {
      var cancelled = false;
      final controller = StreamController<Uint8List>(
        onCancel: () => cancelled = true,
      );
      final result = readCapped(controller.stream, cap: 15);
      controller
        ..add(Uint8List(10))
        ..add(Uint8List(10));
      expect(await result, isNull);
      expect(cancelled, isTrue);
    });

    test('bilinen boyut sınırı aşıyorsa okunmaz', () async {
      var listened = false;
      final controller = StreamController<Uint8List>(
        onListen: () => listened = true,
      );
      expect(
        await readCapped(controller.stream, cap: 15, knownSize: 16),
        isNull,
      );
      expect(listened, isFalse);
    });

    test('okuma sınırı BOM payıyla 1 MB', () {
      expect(maxImportReadBytes, maxBriefBytes + 3);
    });
  });

  group('PlatformAgentBridge', () {
    const method = MethodChannel('founder_os/share');
    final calls = <String>[];
    Object? initial;

    setUp(() {
      calls.clear();
      initial = {'kind': 'text', 'text': '{"a":1}'};
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(method, (call) async {
            calls.add(call.method);
            switch (call.method) {
              case 'getInitialShare':
                return initial;
              case 'reset':
                initial = null;
                return null;
            }
            return null;
          });
    });

    tearDown(
      () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(method, null),
    );

    test('soğuk başlangıç paylaşımı verir, reset sonrası null', () async {
      final bridge = PlatformAgentBridge();
      expect(await bridge.initialShare(), isA<SharedText>());
      await bridge.resetShare();
      expect(await bridge.initialShare(), isNull);
      expect(calls, ['getInitialShare', 'reset', 'getInitialShare']);
    });

    test('kanal hatası initialShare için null, hata atmaz', () async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
            method,
            (call) async => throw PlatformException(code: 'x'),
          );
      expect(await PlatformAgentBridge().initialShare(), isNull);
    });

    test('openExternal tam http(s) olmayan adresi açmaz', () async {
      final bridge = PlatformAgentBridge();
      for (final link in [
        'javascript:alert(1)',
        'intent://x#Intent;end',
        'file:///data/data/x',
        'https://',
        'https://ornek',
        'ftp://a.example/x',
      ]) {
        expect(
          await bridge.openExternal(Uri.parse(link)),
          isFalse,
          reason: link,
        );
      }
    });
  });

  group('isSafeExternalLink', () {
    test('yalnız tam http(s) link', () {
      expect(isSafeExternalLink(Uri.parse('https://a.example/yol')), isTrue);
      expect(isSafeExternalLink(Uri.parse('http://a.example')), isTrue);
      expect(isSafeExternalLink(Uri.parse('mailto:a@b.com')), isFalse);
      expect(isSafeExternalLink(Uri.parse('content://x/y')), isFalse);
    });
  });
}
