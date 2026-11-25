import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:founder_os/domain/team/activity_text.dart';
import 'package:founder_os/domain/team/office_state.dart';
import 'package:founder_os/l10n/app_localizations.dart';
import 'package:founder_os/presentation/theme/app_theme.dart';
import 'package:founder_os/presentation/today/widgets/office_layout.dart';
import 'package:founder_os/presentation/today/widgets/office_scene.dart';

const _w = 350.0;

OfficeState _state({
  Pose researcher = Pose.done,
  Pose chief = Pose.done,
  Pose developer = Pose.done,
  Pose reviewer = Pose.done,
  List<DeskState> extra = const [],
}) => OfficeState(
  focusProjectId: 'p',
  mood: OfficeMood.agentWorking,
  activeRole: 'gelistirici',
  desks: [
    DeskState(role: 'arastirmaci', pose: researcher),
    DeskState(role: 'sef', pose: chief, waitingBubble: chief == Pose.waiting),
    DeskState(
      role: 'gelistirici',
      pose: developer,
      bubble: developer == Pose.working
          ? const ActivityText(
              ActivityKind.testsRun,
              tense: ActivityTense.present,
            )
          : null,
    ),
    DeskState(role: 'inceleyici', pose: reviewer),
    ...extra,
  ],
);

Future<void> _pump(
  WidgetTester t,
  OfficeState state, {
  String? bubble,
  double width = _w,
  bool disableAnimations = true,
  double textScale = 1,
}) async {
  await t.pumpWidget(
    MaterialApp(
      locale: const Locale('tr'),
      supportedLocales: const [Locale('tr')],
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      theme: buildAppTheme(),
      home: Builder(
        builder: (context) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            disableAnimations: disableAnimations,
            textScaler: TextScaler.linear(textScale),
          ),
          child: Align(
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: width,
              child: OfficeScene(state: state, bubbleText: bubble),
            ),
          ),
        ),
      ),
    ),
  );
  await t.pump();
}

Rect _rel(WidgetTester t, Finder f) {
  final origin = t.getTopLeft(find.byType(OfficeScene));
  return t.getRect(f).shift(-origin);
}

String _asset(WidgetTester t, String role) {
  final image = t.widget<Image>(
    find.descendant(
      of: find.byKey(ValueKey('office-slot-$role')),
      matching: find.byType(Image),
    ),
  );
  var provider = image.image;
  if (provider is ResizeImage) provider = provider.imageProvider;
  return (provider as AssetImage).assetName;
}

void main() {
  test('yerler D-EKRANLAR tablosundaki sırayla ve kesirlerle', () {
    expect(
      [for (final s in OfficeLayout.slots) (s.role, s.x, s.y)],
      [
        ('arastirmaci', 0.394, 0.480),
        ('sef', 0.663, 0.571),
        ('gelistirici', 0.337, 0.663),
        ('inceleyici', 0.611, 0.760),
      ],
    );
    expect(OfficeLayout.sceneAspect, 286 / 350);
  });

  testWidgets('sahne W × 0,817 W; oda ve karakterler kesirlerle konumlanır', (
    t,
  ) async {
    await _pump(t, _state());
    expect(t.getSize(find.byType(OfficeScene)).width, _w);
    expect(t.getSize(find.byType(OfficeScene)).height, closeTo(286, 0.01));

    final room = _rel(t, find.byKey(const ValueKey('office-room')));
    expect(room.left, closeTo(0.0486 * _w, 0.01));
    expect(room.top, closeTo(-0.12 * _w, 0.01));
    expect(room.width, closeTo(0.9026 * _w, 0.01));

    const charW = 0.288 * _w;
    const charH = charW * 640 / 512;
    final expected = {
      'arastirmaci': (0.394, 0.480),
      'sef': (0.663, 0.571),
      'gelistirici': (0.337, 0.663),
      'inceleyici': (0.611, 0.760),
    };
    for (final MapEntry(key: role, value: (x, y)) in expected.entries) {
      final r = _rel(t, find.byKey(ValueKey('office-slot-$role')));
      expect(r.width, closeTo(charW, 0.01), reason: role);
      expect(r.height, closeTo(charH, 0.01), reason: role);
      expect(r.center.dx, closeTo(x * _w, 0.01), reason: role);
      expect(r.top + 0.86 * charH, closeTo(y * _w, 0.01), reason: role);
    }
    // 390 dp ekranda (W = 350) geliştiricinin piksel konumu.
    final dev = _rel(t, find.byKey(const ValueKey('office-slot-gelistirici')));
    expect(dev.left, closeTo(67.55, 0.01));
    expect(dev.top, closeTo(123.69, 0.01));
  });

  testWidgets('çizim sırası y’ye göre: arkadaki önce', (t) async {
    await _pump(t, _state());
    final stack = t.widget<Stack>(
      find
          .descendant(
            of: find.byType(OfficeScene),
            matching: find.byType(Stack),
          )
          .first,
    );
    final order = [
      for (final c in stack.children)
        if (c.key case ValueKey<String>(:final value)) value,
    ];
    expect(order, [
      'office-room',
      'office-slot-arastirmaci',
      'office-slot-sef',
      'office-slot-gelistirici',
      'office-slot-inceleyici',
    ]);
  });

  testWidgets('her poz kendi görselini seçer', (t) async {
    await _pump(
      t,
      _state(
        researcher: Pose.done,
        chief: Pose.waiting,
        developer: Pose.working,
        reviewer: Pose.stuck,
      ),
    );
    expect(_asset(t, 'arastirmaci'), 'assets/office/arastirmaci_bitti.png');
    expect(_asset(t, 'sef'), 'assets/office/sef_bekliyor.png');
    expect(_asset(t, 'gelistirici'), 'assets/office/gelistirici_calisiyor.png');
    expect(_asset(t, 'inceleyici'), 'assets/office/inceleyici_takildi.png');
  });

  testWidgets('balon çalışan karakterin başının üstünde, sahnenin içinde', (
    t,
  ) async {
    await _pump(
      t,
      _state(developer: Pose.working),
      bubble: 'Testleri çalıştırıyor',
    );
    final scene = Offset.zero & t.getSize(find.byType(OfficeScene));
    final bubble = _rel(t, find.byKey(const ValueKey('office-bubble')));
    final dev = _rel(t, find.byKey(const ValueKey('office-slot-gelistirici')));
    expect(find.text('Testleri çalıştırıyor'), findsOneWidget);
    expect(scene.contains(bubble.topLeft), isTrue);
    expect(
      scene.contains(bubble.bottomRight - const Offset(0.01, 0.01)),
      isTrue,
    );
    expect(bubble.bottom, lessThanOrEqualTo(dev.top + dev.height * 0.3));
    expect(bubble.width, lessThanOrEqualTo(0.45 * _w + 0.01));
    expect(
      (bubble.center.dx - (dev.left + dev.width * OfficeLayout.headX)).abs(),
      lessThan(1),
    );
  });

  testWidgets('balon bekleyen karakterin üstünde', (t) async {
    await _pump(t, _state(chief: Pose.waiting), bubble: 'Kararını bekliyorum');
    final bubble = _rel(t, find.byKey(const ValueKey('office-bubble')));
    final chief = _rel(t, find.byKey(const ValueKey('office-slot-sef')));
    expect(bubble.bottom, lessThanOrEqualTo(chief.top + chief.height * 0.3));
    expect(bubble.right, greaterThan(chief.left));
    expect(bubble.left, lessThan(chief.right));
  });

  testWidgets('balon metni yoksa ya da masa yoksa balon çizilmez', (t) async {
    await _pump(t, _state(developer: Pose.working));
    expect(find.byKey(const ValueKey('office-bubble')), findsNothing);
    await _pump(t, _state(), bubble: 'Testleri çalıştırıyor');
    expect(find.byKey(const ValueKey('office-bubble')), findsNothing);
  });

  testWidgets('320 dp ve metin ölçeği 2.0: balon sahnenin içinde, taşma yok', (
    t,
  ) async {
    for (final (state, text) in [
      (_state(researcher: Pose.working), 'Çok uzun bir etkinlik metni ' * 4),
      (_state(chief: Pose.waiting), 'Kararını bekliyorum'),
      (_state(reviewer: Pose.working), 'Testleri çalıştırıyor'),
    ]) {
      await _pump(t, state, bubble: text, width: 280, textScale: 2);
      expect(t.takeException(), isNull);
      final scene = Offset.zero & t.getSize(find.byType(OfficeScene));
      final bubble = _rel(t, find.byKey(const ValueKey('office-bubble')));
      expect(bubble.left, greaterThanOrEqualTo(0));
      expect(bubble.top, greaterThanOrEqualTo(0));
      expect(bubble.right, lessThanOrEqualTo(scene.right + 0.01));
      expect(bubble.bottom, lessThanOrEqualTo(scene.bottom + 0.01));
    }
  });

  testWidgets('bilinmeyen rol ve eksik masa çökmez', (t) async {
    await _pump(
      t,
      const OfficeState(
        focusProjectId: null,
        mood: OfficeMood.idle,
        activeRole: null,
        desks: [
          DeskState(role: 'sef', pose: Pose.done),
          DeskState(role: 'tasarimci', pose: Pose.working),
        ],
      ),
      bubble: 'x',
    );
    expect(t.takeException(), isNull);
    expect(find.byKey(const ValueKey('office-slot-sef')), findsOneWidget);
    expect(find.byKey(const ValueKey('office-slot-tasarimci')), findsNothing);
    expect(find.byKey(const ValueKey('office-slot-gelistirici')), findsNothing);
  });

  testWidgets('çalışan karakter döngüde; hareketi azalt açıkken durur', (
    t,
  ) async {
    await _pump(t, _state(developer: Pose.working), disableAnimations: false);
    await t.pump(const Duration(milliseconds: 300));
    expect(t.hasRunningAnimations, isTrue);
    final moving = t.getTopLeft(
      find.byKey(const ValueKey('office-bob-gelistirici')),
    );
    await t.pump(const Duration(milliseconds: 600));
    final later = t.getTopLeft(
      find.byKey(const ValueKey('office-bob-gelistirici')),
    );
    expect((moving.dy - later.dy).abs(), lessThanOrEqualTo(2));
    expect(moving.dx, later.dx);

    await _pump(t, _state(developer: Pose.working));
    await t.pump(const Duration(milliseconds: 300));
    expect(t.hasRunningAnimations, isFalse);
  });

  testWidgets('kimse çalışmıyorsa döngü yok', (t) async {
    await _pump(t, _state(chief: Pose.waiting), disableAnimations: false);
    await t.pumpAndSettle();
    expect(t.hasRunningAnimations, isFalse);
  });
}
