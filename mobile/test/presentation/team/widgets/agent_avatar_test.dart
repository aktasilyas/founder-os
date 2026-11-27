import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:founder_os/presentation/team/widgets/agent_avatar.dart';
import 'package:founder_os/presentation/theme/app_colors.dart';

import '../../../support/pump_app.dart';

/// Yalnız PNG'ler yüklenemez; manifest gerçeğinden gelir.
class _EmptyBundle extends CachingAssetBundle {
  @override
  Future<ByteData> load(String key) => key.endsWith('.png')
      ? Future.error(FlutterError('yok: $key'))
      : rootBundle.load(key);
}

Color _bg(WidgetTester t) {
  final box = t.widget<DecoratedBox>(
    find
        .descendant(
          of: find.byType(AgentAvatar),
          matching: find.byType(DecoratedBox),
        )
        .first,
  );
  return (box.decoration as BoxDecoration).color!;
}

void main() {
  const c = AppColors.light;

  testWidgets('her rol: görsel ve zemin rengi', (t) async {
    final cases = <String, (Color, String)>{
      'arastirmaci': (c.statusPoolBg, 'assets/office/avatar_arastirmaci.png'),
      'sef': (c.statusResearchBg, 'assets/office/avatar_sef.png'),
      'gelistirici': (c.statusHoldBg, 'assets/office/avatar_gelistirici.png'),
      'inceleyici': (c.statusGoBg, 'assets/office/avatar_inceleyici.png'),
    };
    for (final e in cases.entries) {
      await pumpApp(t, AgentAvatar(agent: e.key, size: 40));
      expect(_bg(t), e.value.$1, reason: e.key);
      final image = t.widget<Image>(find.byType(Image));
      expect((image.image as ResizeImage).imageProvider, isA<AssetImage>());
      expect(
        ((image.image as ResizeImage).imageProvider as AssetImage).assetName,
        e.value.$2,
      );
    }
  });

  testWidgets('köprü K, bilinmeyen ajan ilk harf, görsel yok', (t) async {
    await pumpApp(t, const AgentAvatar(agent: 'kopru', size: 28));
    expect(find.text('K'), findsOneWidget);
    expect(find.byType(Image), findsNothing);
    expect(_bg(t), c.bgField);

    await pumpApp(t, const AgentAvatar(agent: 'tasarimci', size: 28));
    expect(find.text('T'), findsOneWidget);
    expect(_bg(t), c.bgField);

    await pumpApp(t, const AgentAvatar(agent: '', size: 28));
    expect(find.text('?'), findsOneWidget);
  });

  testWidgets('mimar: "M" statusResearchBg üstünde statusResearchFg ile', (
    t,
  ) async {
    await pumpApp(t, const AgentAvatar(agent: 'mimar', size: 40));
    expect(find.byType(Image), findsNothing);
    expect(find.text('M'), findsOneWidget);
    expect(t.widget<Text>(find.text('M')).style?.color, c.statusResearchFg);
    expect(_bg(t), c.statusResearchBg);
    expect(find.bySemanticsLabel('Mimar'), findsOneWidget);
  });

  testWidgets('kullanıcı: baş harfler statusResearchBg üstünde', (t) async {
    await pumpApp(
      t,
      const AgentAvatar(agent: 'kullanici', size: 32, userInitials: 'AB'),
    );
    expect(find.text('AB'), findsOneWidget);
    expect(_bg(t), c.statusResearchBg);

    await pumpApp(t, const AgentAvatar(agent: 'kullanici', size: 32));
    expect(find.text('S'), findsOneWidget);
  });

  testWidgets('görsel yüklenemezse baş harfe düşer', (t) async {
    await pumpApp(
      t,
      DefaultAssetBundle(
        bundle: _EmptyBundle(),
        child: const AgentAvatar(agent: 'gelistirici', size: 40),
      ),
    );
    await t.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await t.pump();
    expect(find.text('G'), findsOneWidget);
    expect(_bg(t), c.statusHoldBg);
  });

  testWidgets('boyut ve soluk', (t) async {
    await pumpApp(t, const AgentAvatar(agent: 'sef', size: 44, dimmed: true));
    expect(t.getSize(find.byType(AgentAvatar)), const Size(44, 44));
    final opacity = t.widget<Opacity>(
      find.descendant(
        of: find.byType(AgentAvatar),
        matching: find.byType(Opacity),
      ),
    );
    expect(opacity.opacity, 0.5);
  });

  testWidgets('ekran okuyucuda rolün adı', (t) async {
    await pumpApp(t, const AgentAvatar(agent: 'gelistirici', size: 24));
    expect(find.bySemanticsLabel('Geliştirici'), findsOneWidget);
    await pumpApp(t, const AgentAvatar(agent: 'kopru', size: 24));
    expect(find.bySemanticsLabel('Köprü'), findsOneWidget);
    await pumpApp(t, const AgentAvatar(agent: 'tasarimci', size: 24));
    expect(find.bySemanticsLabel('tasarimci'), findsOneWidget);
  });
}
