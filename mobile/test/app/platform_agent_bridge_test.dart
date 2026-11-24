import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:founder_os/app/platform_agent_bridge.dart';
import 'package:founder_os/presentation/brief/agent_bridge.dart';
import 'package:receive_sharing_intent/receive_sharing_intent.dart';

void main() {
  late Directory dir;

  setUp(() => dir = Directory.systemTemp.createTempSync('fos_share_'));
  tearDown(() => dir.deleteSync(recursive: true));

  String write(String name, List<int> bytes) {
    // Eklenti Android'de önbellekteki mutlak yolu verir.
    final f = File('${dir.path}/$name')..writeAsBytesSync(bytes);
    return f.absolute.path;
  }

  group('shareFromMedia', () {
    test('boş liste null', () async {
      expect(await shareFromMedia([]), isNull);
    });

    test('metin paylaşımı SharedText', () async {
      final share = await shareFromMedia([
        SharedMediaFile(
          path: 'yanıt ```json {"a":1}```',
          type: SharedMediaType.text,
          mimeType: 'text/plain',
        ),
      ]);
      expect((share! as SharedText).text, 'yanıt ```json {"a":1}```');
    });

    test('application/json dosyası UTF-8 okunur', () async {
      // {"ö":1} UTF-8 baytları.
      final path = write('brief.json', const [
        0x7B,
        0x22,
        0xC3,
        0xB6,
        0x22,
        0x3A,
        0x31,
        0x7D,
      ]);
      final share = await shareFromMedia([
        SharedMediaFile(
          path: path,
          type: SharedMediaType.file,
          mimeType: 'application/json',
        ),
      ]);
      final file = share! as SharedFile;
      expect(file.name, 'brief.json');
      expect(file.text, '{"ö":1}');
    });

    test('text/plain dosyası (text türünde yol) dosya olarak okunur', () async {
      final path = write('yanit.txt', const [0x68, 0x69]);
      final share = await shareFromMedia([
        SharedMediaFile(
          path: path,
          type: SharedMediaType.text,
          mimeType: 'text/plain',
        ),
      ]);
      expect((share! as SharedFile).text, 'hi');
    });

    test('UTF-8 olmayan dosya SharedUnreadable', () async {
      final path = write('bozuk.json', const [0xFF, 0xFE, 0x00]);
      final share = await shareFromMedia([
        SharedMediaFile(
          path: path,
          type: SharedMediaType.file,
          mimeType: 'application/json',
        ),
      ]);
      expect(share, isA<SharedUnreadable>());
    });

    test('desteklenmeyen tür SharedUnreadable', () async {
      final path = write('a.pdf', const [0x25]);
      expect(
        await shareFromMedia([
          SharedMediaFile(
            path: path,
            type: SharedMediaType.file,
            mimeType: 'application/pdf',
          ),
        ]),
        isA<SharedUnreadable>(),
      );
      expect(
        await shareFromMedia([
          SharedMediaFile(path: '/x.png', type: SharedMediaType.image),
        ]),
        isA<SharedUnreadable>(),
      );
    });

    test('olmayan dosya SharedUnreadable', () async {
      expect(
        await shareFromMedia([
          SharedMediaFile(
            path: '${dir.path}/yok.json',
            type: SharedMediaType.file,
            mimeType: 'application/json',
          ),
        ]),
        isA<SharedUnreadable>(),
      );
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

  test('PlatformAgentBridge soğuk başlangıç paylaşımını verir, reset sonrası '
      'null', () async {
    ReceiveSharingIntent.setMockValues(
      initialMedia: [
        SharedMediaFile(
          path: '{"a":1}',
          type: SharedMediaType.text,
          mimeType: 'text/plain',
        ),
      ],
      mediaStream: const Stream.empty(),
    );
    final bridge = PlatformAgentBridge();
    expect(await bridge.initialShare(), isA<SharedText>());
    await bridge.resetShare();
    expect(await bridge.initialShare(), isNull);
  });
}
