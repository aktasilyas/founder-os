import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:founder_os/domain/brief/research_brief.dart';
import 'package:founder_os/domain/evidence/evidence.dart';
import 'package:founder_os/presentation/common/app_buttons.dart';
import 'package:founder_os/presentation/common/format.dart';
import 'package:founder_os/presentation/evidence/evidence_section.dart';
import 'package:founder_os/presentation/experiments/go_evidence_picker.dart';
import 'package:founder_os/presentation/theme/app_colors.dart';
import 'package:founder_os/presentation/theme/app_metrics.dart';

import '../../support/pump_app.dart';

const _title = 'Dayandığın kanıt';
const _needed =
    'Devam için elle girilmiş, destekleyen, en az orta güçte bir kanıt '
    'gerekir. Dosyadan aktarılan kanıt sayılmaz.';
const _add = 'Kanıt ekle';

final _pendingAt = DateTime.utc(2026, 12, 4);
final _pending =
    "Bugün tarihli kanıt saat ${clockTime(_pendingAt)}'ten sonra seçilebilir.";

Evidence _evidence(
  String id, {
  Strength strength = Strength.medium,
  String? claim,
  String sourceRef = 'görüşme notu',
}) => Evidence(
  id: id,
  ideaId: 'i1',
  kind: EvidenceKind.manual,
  polarity: Polarity.supports,
  strength: strength,
  claim: claim ?? 'İddia $id',
  sourceRef: sourceRef,
  observedAt: DateTime.utc(2026, 12, 2),
  briefSuggestionId: null,
  createdAt: DateTime.utc(2026, 12, 2, 12),
);

// Bilerek kural sırasının tersi (orta önce): parça yeniden sıralamaz.
final _two = [_evidence('e1'), _evidence('e2', strength: Strength.strong)];

Future<void> _pump(
  WidgetTester t, {
  List<Evidence> evidence = const [],
  String? selectedId,
  ValueChanged<String>? onChanged,
  DateTime? pendingAt,
  VoidCallback? onAdd,
  double textScale = 1,
}) => pumpApp(
  t,
  Builder(
    builder: (context) => MediaQuery(
      data: MediaQuery.of(context)
          .copyWith(textScaler: TextScaler.linear(textScale)),
      child: SingleChildScrollView(
        child: GoEvidencePicker(
          evidence: evidence,
          selectedId: selectedId,
          onChanged: onChanged ?? (_) {},
          pendingAt: pendingAt,
          onAdd: onAdd,
        ),
      ),
    ),
  ),
);

Finder _box(Evidence e) =>
    find.ancestor(of: find.text(e.claim), matching: find.byType(InkWell));

/// Kutunun zemini ve kenarı.
(Color?, Color) _look(WidgetTester t, Evidence e) {
  final m = t.widget<Material>(
    find.ancestor(of: _box(e), matching: find.byType(Material)).first,
  );
  return (m.color, (m.shape! as RoundedRectangleBorder).side.color);
}

/// Yalnız [selected] kutusu seçili çizilir ve öyle okunur.
void _expectSelected(WidgetTester t, List<Evidence> list, String? selected) {
  final c = AppColors.of(t.element(find.byType(GoEvidencePicker)));
  for (final e in list) {
    final isSelected = e.id == selected;
    expect(
      _look(t, e),
      isSelected ? (c.statusResearchBg, c.accent) : (c.bgCard, c.line),
      reason: e.id,
    );
    expect(
      t.getSemantics(find.text(e.claim)),
      isSemantics(
        label: [
          'Destekler',
          if (e.strength == Strength.strong)
            'Güçlü · 2 Aralık 2026'
          else
            'Orta · 2 Aralık 2026',
          e.claim,
          e.sourceRef,
        ].join('\n'),
        isButton: true,
        hasEnabledState: true,
        isEnabled: true,
        isSelected: isSelected,
        hasTapAction: true,
      ),
      reason: e.id,
    );
  }
}

void main() {
  testWidgets('kanıtlar verilen sırayla, tam genişlikte kutularda', (t) async {
    await _pump(t, evidence: _two);
    expect(find.text(_title), findsOneWidget);
    expect(find.byType(InkWell), findsNWidgets(2));
    var bottom = t.getRect(find.text(_title)).bottom;
    for (final e in _two) {
      final box = t.getRect(_box(e));
      expect(box.top, greaterThan(bottom));
      expect(box.width, t.getSize(find.byType(GoEvidencePicker)).width);
      expect(box.height, greaterThanOrEqualTo(AppSpacing.minTouch));
      expect(
        find.descendant(of: _box(e), matching: find.byType(EvidenceRow)),
        findsOneWidget,
      );
      bottom = box.bottom;
    }
  });

  testWidgets('dokunuş kanıtın kimliğini bir kez bildirir', (t) async {
    final taps = <String>[];
    await _pump(t, evidence: _two, onChanged: taps.add);
    await t.tap(_box(_two[1]));
    expect(taps, ['e2']);
    await t.tap(_box(_two[0]));
    expect(taps, ['e2', 'e1']);
  });

  testWidgets('yalnız seçili kutu seçili görünür ve okunur', (t) async {
    final handle = t.ensureSemantics();
    for (final e in _two) {
      await _pump(t, evidence: _two, selectedId: e.id);
      _expectSelected(t, _two, e.id);
    }
    handle.dispose();
  });

  testWidgets('seçim boşken tek kanıt da seçili değildir', (t) async {
    final handle = t.ensureSemantics();
    for (final list in [_two, _two.sublist(0, 1)]) {
      await _pump(t, evidence: list);
      _expectSelected(t, list, null);
    }
    handle.dispose();
  });

  testWidgets('listede olmayan kimlik hiçbir kutuyu seçmez', (t) async {
    final handle = t.ensureSemantics();
    await _pump(t, evidence: _two, selectedId: 'e9');
    _expectSelected(t, _two, null);
    handle.dispose();
  });

  testWidgets('liste doluyken gereken kanıt metni ve düğme yok', (t) async {
    await _pump(t, evidence: _two, onAdd: () {});
    expect(find.text(_needed), findsNothing);
    expect(find.text(_add), findsNothing);
    expect(find.byType(SecondaryButton), findsNothing);
  });

  testWidgets('boş liste ne gerektiğini yazar; düğme bir kez çalışır', (
    t,
  ) async {
    var adds = 0;
    await _pump(t, onAdd: () => adds++);
    final needed = t.getRect(find.text(_needed));
    expect(needed.top, greaterThan(t.getRect(find.text(_title)).bottom));
    expect(t.getRect(find.text(_add)).top, greaterThan(needed.bottom));
    await t.tap(find.text(_add));
    expect(adds, 1);
  });

  testWidgets('onAdd boşken düğme pasiftir', (t) async {
    final taps = <String>[];
    await _pump(t, onChanged: taps.add);
    expect(
      t.widget<SecondaryButton>(find.byType(SecondaryButton)).onPressed,
      isNull,
    );
    await t.tap(find.text(_add));
    await t.pump();
    expect(t.takeException(), isNull);
    expect(taps, isEmpty);
  });

  group('bekleyen kanıt', () {
    testWidgets('yoksa metni de yok', (t) async {
      for (final list in [_two, <Evidence>[]]) {
        await _pump(t, evidence: list);
        expect(find.textContaining('Bugün tarihli'), findsNothing);
      }
    });

    testWidgets('liste boşken düğmenin altında yazar', (t) async {
      await _pump(t, pendingAt: _pendingAt);
      expect(find.text(_needed), findsOneWidget);
      expect(
        t.getRect(find.text(_pending)).top,
        greaterThan(t.getRect(find.byType(SecondaryButton)).bottom),
      );
    });

    testWidgets('liste doluyken son kutunun altında yazar', (t) async {
      await _pump(t, evidence: _two, pendingAt: _pendingAt);
      expect(
        t.getRect(find.text(_pending)).top,
        greaterThan(t.getRect(_box(_two.last)).bottom),
      );
    });
  });

  testWidgets('320 genişlikte, metin 2.0 ölçekte en uzun kanıt taşmaz', (
    t,
  ) async {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(320, 640);
    addTearDown(t.view.reset);
    String fill(String word, int length) =>
        (word * length).substring(0, length - 1).padRight(length, 'x');
    final claim = fill('uzun iddia ', evidenceClaimMaxLength);
    final source = fill('uzun kaynak ', evidenceSourceRefMaxLength);
    final long = _evidence('e1', claim: claim, sourceRef: source);
    RenderParagraph paragraph(String text) =>
        t.renderObject<RenderParagraph>(find.text(text));

    await _pump(
      t,
      evidence: [long],
      selectedId: 'e1',
      pendingAt: _pendingAt,
      textScale: 2,
    );
    expect(t.takeException(), isNull);
    final box = t.getRect(_box(long));
    expect(box.width, 320);
    for (final text in [claim, source]) {
      final p = paragraph(text);
      final rect = p.localToGlobal(Offset.zero) & p.size;
      expect(box.expandToInclude(rect), box);
    }
    expect(paragraph(claim).maxLines, isNull);
    expect(paragraph(claim).didExceedMaxLines, isFalse);
    expect(paragraph(source).maxLines, 2);
    expect(paragraph(source).didExceedMaxLines, isTrue);
    expect(paragraph(_pending).didExceedMaxLines, isFalse);

    await _pump(t, pendingAt: _pendingAt, onAdd: () {}, textScale: 2);
    expect(t.takeException(), isNull);
    expect(paragraph(_needed).didExceedMaxLines, isFalse);
    expect(paragraph(_add).didExceedMaxLines, isFalse);
  });
}
