import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:founder_os/domain/team/stage_progress.dart';
import 'package:founder_os/domain/team/team_project.dart';
import 'package:founder_os/presentation/team/widgets/stage_segments.dart';
import 'package:founder_os/presentation/theme/app_colors.dart';

import '../../../support/pump_app.dart';

StageProgress _p(int done, int current, TeamPhase phase, String key) =>
    StageProgress(done: done, current: current, phase: phase, captionKey: key);

List<Color> _colors(WidgetTester t) => find
    .byKey(const ValueKey('stage-segment'))
    .evaluate()
    .map((e) => ((e.widget as DecoratedBox).decoration as BoxDecoration).color!)
    .toList();

void main() {
  const c = AppColors.light;
  Color seg(Color fg) => fg.withValues(alpha: 0.55);

  Future<void> check(
    WidgetTester t,
    StageProgress p,
    List<Color> expected,
    String caption,
    String semantics,
  ) async {
    await pumpApp(t, StageSegments(progress: p));
    expect(_colors(t), expected);
    expect(find.text(caption), findsOneWidget);
    expect(find.bySemanticsLabel(semantics), findsOneWidget);
  }

  testWidgets('çalışıyor: geliştirme', (t) async {
    await check(
      t,
      _p(2, 2, TeamPhase.working, 'develop'),
      [
        c.accent,
        c.accent,
        seg(c.statusResearchFg),
        c.bgField,
        c.bgField,
        c.bgField,
      ],
      '3/6 · Geliştirme',
      'Aşama 3/6: Geliştirme',
    );
  });

  testWidgets('karar bekliyor: kapsam', (t) async {
    await check(
      t,
      _p(1, 1, TeamPhase.awaitingDecision, 'scope'),
      [
        c.accent,
        seg(c.statusHoldFg),
        c.bgField,
        c.bgField,
        c.bgField,
        c.bgField,
      ],
      '2/6 · Kapsam',
      'Aşama 2/6: Kapsam',
    );
  });

  testWidgets('takıldı: doğrulama', (t) async {
    await check(
      t,
      _p(3, 3, TeamPhase.failed, 'verify'),
      [c.accent, c.accent, c.accent, seg(c.statusNoGoFg), c.bgField, c.bgField],
      '4/6 · Doğrulama',
      'Aşama 4/6: Doğrulama',
    );
  });

  testWidgets('durduruldu: araştırma', (t) async {
    await check(
      t,
      _p(0, 0, TeamPhase.stopped, 'research'),
      [
        seg(c.statusNoGoFg),
        c.bgField,
        c.bgField,
        c.bgField,
        c.bgField,
        c.bgField,
      ],
      '1/6 · Araştırma',
      'Aşama 1/6: Araştırma',
    );
  });

  testWidgets('birleştirildi: altısı da accent', (t) async {
    await check(
      t,
      _p(6, 5, TeamPhase.merged, 'merge'),
      List.filled(6, c.accent),
      '6/6 · Birleştirme',
      'Aşama 6/6: Birleştirme',
    );
  });

  testWidgets('bilinmeyen aşama adı "Bilinmiyor"', (t) async {
    await pumpApp(
      t,
      StageSegments(progress: _p(0, 0, TeamPhase.working, 'unknown')),
    );
    expect(find.text('1/6 · Bilinmiyor'), findsOneWidget);
  });

  testWidgets('parça yüksekliği 6, aralık 4', (t) async {
    await pumpApp(
      t,
      StageSegments(progress: _p(0, 0, TeamPhase.working, 'research')),
    );
    final items = find.byKey(const ValueKey('stage-segment'));
    expect(t.getSize(items.first).height, 6);
    final gap = t.getTopLeft(items.at(1)).dx - t.getTopRight(items.first).dx;
    expect(gap, 4);
  });
}
