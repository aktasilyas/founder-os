import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:founder_os/presentation/common/choice_boxes.dart';
import 'package:founder_os/presentation/theme/app_metrics.dart';

import '../../support/pump_app.dart';

const _labels = ['Hedef müşteri', 'Sorun', 'Kanal', 'Fiyat', 'Ödeme isteği'];

Future<void> _pump(
  WidgetTester t, {
  required Axis axis,
  required ValueChanged<int> onChanged,
  int? selected,
  double textScale = 1,
}) => pumpApp(
  t,
  Builder(
    builder: (context) => MediaQuery(
      data: MediaQuery.of(context)
          .copyWith(textScaler: TextScaler.linear(textScale)),
      child: SingleChildScrollView(
        child: ChoiceBoxes<int>(
          values: const [0, 1, 2, 3, 4],
          selected: selected,
          label: (i) => _labels[i],
          onChanged: onChanged,
          axis: axis,
        ),
      ),
    ),
  ),
);

Finder _box(String label) =>
    find.ancestor(of: find.text(label), matching: find.byType(InkWell));

void main() {
  for (final axis in Axis.values) {
    testWidgets('${axis.name}: dokunuş doğru değeri bildirir', (t) async {
      final taps = <int>[];
      await _pump(t, axis: axis, onChanged: taps.add);
      for (final label in _labels) {
        await t.tap(_box(label));
      }
      expect(taps, [0, 1, 2, 3, 4]);
    });

    testWidgets('${axis.name}: yalnız seçili kutu seçili okunur', (t) async {
      final handle = t.ensureSemantics();
      await _pump(t, axis: axis, onChanged: (_) {}, selected: 1);
      for (final (i, label) in _labels.indexed) {
        expect(
          t.getSemantics(find.text(label)),
          isSemantics(
            label: label,
            isButton: true,
            isSelected: i == 1,
            hasTapAction: true,
          ),
          reason: label,
        );
      }
      handle.dispose();
    });

    testWidgets('${axis.name}: seçili değer boşken hiçbir kutu seçili değil', (
      t,
    ) async {
      final handle = t.ensureSemantics();
      await _pump(t, axis: axis, onChanged: (_) {});
      final colors = <Color?>{};
      for (final label in _labels) {
        expect(
          t.getSemantics(find.text(label)),
          isSemantics(label: label, isButton: true, isSelected: false),
          reason: label,
        );
        final material = t.widget<Material>(
          find.ancestor(of: _box(label), matching: find.byType(Material)).first,
        );
        colors.add(material.color);
      }
      // Kutuların hepsi aynı (seçilmemiş) görünür.
      expect(colors, hasLength(1));
      handle.dispose();
    });
  }

  testWidgets('dizilişin varsayılanı yan yanadır', (t) async {
    await pumpApp(
      t,
      ChoiceBoxes<int>(
        values: const [0, 1],
        selected: 0,
        label: (i) => _labels[i],
        onChanged: (_) {},
      ),
    );
    final first = t.getRect(_box(_labels[0]));
    final second = t.getRect(_box(_labels[1]));
    expect(second.top, first.top);
    expect(second.left - first.right, AppSpacing.s);
  });

  testWidgets(
    'alt alta: beş seçenek 320 genişlikte ve metin 2.0 ölçekte taşmaz',
    (t) async {
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = const Size(320, 640);
      addTearDown(t.view.reset);
      await _pump(t, axis: Axis.vertical, onChanged: (_) {}, textScale: 2);
      expect(t.takeException(), isNull);
      Rect? previous;
      for (final label in _labels) {
        final box = t.getRect(_box(label));
        final text = t.getRect(find.text(label));
        expect(box.width, 320, reason: label);
        expect(box.height, greaterThanOrEqualTo(AppSpacing.minTouch));
        expect(box.expandToInclude(text), box, reason: label);
        if (previous != null) expect(box.top - previous.bottom, AppSpacing.s);
        previous = box;
      }
    },
  );
}
