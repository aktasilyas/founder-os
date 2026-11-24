import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:founder_os/presentation/brief/agent_bridge.dart';

import '../../support/fake_agent_bridge.dart';

void main() {
  group('AgentBridge sözleşmesi (FakeAgentBridge)', () {
    test('copyText sonrası readClipboardText aynı metni döner', () async {
      final bridge = FakeAgentBridge();
      expect(await bridge.readClipboardText(), isNull);

      await bridge.copyText('Founder OS araştırma istemi');

      expect(await bridge.readClipboardText(), 'Founder OS araştırma istemi');
      expect(bridge.copied, ['Founder OS araştırma istemi']);
    });

    test('initialShare bir kez verilir, resetShare sonrası null', () async {
      final bridge = FakeAgentBridge(initial: const SharedText('{"a":1}'));

      final first = await bridge.initialShare();
      expect(first, isA<SharedText>());
      expect((first! as SharedText).text, '{"a":1}');

      await bridge.resetShare();

      expect(await bridge.initialShare(), isNull);
      expect(bridge.resetCount, 1);
    });

    test('shareText ve openExternal çağrıları kaydedilir', () async {
      final bridge = FakeAgentBridge();
      await bridge.shareText('istem');
      final opened = await bridge.openExternal(Uri.parse('https://a.example'));

      expect(bridge.shared, ['istem']);
      expect(opened, isTrue);
      expect(bridge.opened, [Uri.parse('https://a.example')]);
    });

    test(
      'pickJsonFile test verdiği dosyayı ya da okunamaz hatasını döner',
      () async {
        final bridge = FakeAgentBridge(
          picked: const PickedFile('brief.json', '{}'),
        );
        final file = await bridge.pickJsonFile();
        expect(file?.name, 'brief.json');
        expect(file?.text, '{}');

        bridge.pickUnreadable = true;
        await expectLater(
          bridge.pickJsonFile(),
          throwsA(isA<PickedFileUnreadable>()),
        );

        bridge
          ..pickUnreadable = false
          ..pickTooLarge = true;
        await expectLater(
          bridge.pickJsonFile(),
          throwsA(isA<PickedFileTooLarge>()),
        );

        bridge
          ..pickTooLarge = false
          ..picked = null;
        expect(await bridge.pickJsonFile(), isNull);
      },
    );

    test('incomingShares testin gönderdiği paylaşımları yayar', () async {
      final bridge = FakeAgentBridge();
      final received = <IncomingShare>[];
      final sub = bridge.incomingShares().listen(received.add);

      bridge
        ..emitShare(const SharedFile('b.json', '{}'))
        ..emitShare(const SharedUnreadable());
      await pumpEventQueue();

      expect(received, hasLength(2));
      expect((received[0] as SharedFile).name, 'b.json');
      expect(received[1], isA<SharedUnreadable>());
      await sub.cancel();
      await bridge.dispose();
    });
  });

  test('openExternal tam http(s) olmayan adresi açmaz', () async {
    final bridge = FakeAgentBridge();
    expect(
      await bridge.openExternal(Uri.parse('javascript:alert(1)')),
      isFalse,
    );
    expect(await bridge.openExternal(Uri.parse('https://ornek')), isFalse);
    expect(bridge.opened, isEmpty);
    expect(await bridge.openExternal(Uri.parse('https://a.example')), isTrue);
    expect(bridge.opened, [Uri.parse('https://a.example')]);
  });

  test('sınırı aşan paylaşım SharedTooLarge olarak gelir', () async {
    final bridge = FakeAgentBridge(initial: const SharedTooLarge());
    expect(await bridge.initialShare(), isA<SharedTooLarge>());
  });

  test('agentBridgeProvider override edilmezse UnimplementedError', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    expect(
      () => container.read(agentBridgeProvider),
      throwsA(
        isA<Object>().having(
          (e) => e.toString(),
          'hata',
          contains('agentBridgeProvider'),
        ),
      ),
    );
  });
}
