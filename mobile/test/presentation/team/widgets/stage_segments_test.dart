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

  group('K5 çubuğu', () {
    StageProgress road({
      required int total,
      required int done,
      int? current,
      TeamPhase phase = TeamPhase.working,
      String key = 'develop',
      int item = 2,
      String? title = 'Ödendi işaretleme',
      int? step = 1,
      bool allMerged = false,
    }) => StageProgress(
      done: done,
      current: current ?? done,
      phase: phase,
      captionKey: key,
      total: total,
      kind: StageProgressKind.roadmap,
      item: item,
      itemTitle: title,
      step: step,
      allMerged: allMerged,
    );

    List<Color> dots(WidgetTester t) => find
        .byKey(const ValueKey('step-dot'))
        .evaluate()
        .map(
          (e) =>
              ((e.widget as DecoratedBox).decoration as BoxDecoration).color!,
        )
        .toList();

    testWidgets('plan öncesi: üç parça, "2/3 · Kapsam"', (t) async {
      await pumpApp(
        t,
        StageSegments(
          progress: const StageProgress(
            done: 1,
            current: 1,
            phase: TeamPhase.awaitingDecision,
            captionKey: 'scope',
            total: 3,
            kind: StageProgressKind.prePlan,
          ),
        ),
      );
      expect(_colors(t), [c.accent, seg(c.statusHoldFg), c.bgField]);
      expect(find.text('2/3 · Kapsam'), findsOneWidget);
      expect(find.bySemanticsLabel('Aşama 2/3: Kapsam'), findsOneWidget);
    });

    testWidgets('plan onaylı: renkler, alt yazı, adım noktaları', (t) async {
      await pumpApp(
        t,
        StageSegments(progress: road(total: 5, done: 1), showSteps: true),
      );
      expect(_colors(t), [
        c.accent,
        seg(c.statusResearchFg),
        c.bgField,
        c.bgField,
        c.bgField,
      ]);
      expect(find.text('İş 2/5 · Ödendi işaretleme'), findsOneWidget);
      expect(find.text('Geliştirme'), findsOneWidget);
      expect(dots(t), [
        c.accent,
        seg(c.statusResearchFg),
        c.bgField,
        c.bgField,
        c.bgField,
      ]);
      expect(
        find.bySemanticsLabel('İş 2/5: Ödendi işaretleme, adım Geliştirme'),
        findsOneWidget,
      );
    });

    testWidgets('adım noktaları yalnız showSteps ile', (t) async {
      await pumpApp(t, StageSegments(progress: road(total: 5, done: 1)));
      expect(find.byKey(const ValueKey('step-dot')), findsNothing);
      expect(find.text('İş 2/5 · Ödendi işaretleme'), findsOneWidget);
    });

    testWidgets('iş arası: geçerli parça yok, başlık son birleşen', (t) async {
      await pumpApp(
        t,
        StageSegments(
          progress: road(
            total: 3,
            done: 2,
            current: -1,
            key: 'merge',
            title: 'B',
            step: 4,
          ),
        ),
      );
      expect(_colors(t), [c.accent, c.accent, c.bgField]);
      expect(find.text('İş 2/3 · B'), findsOneWidget);
    });

    testWidgets('başlık bilinmiyorsa yalnız "İş 2/3"', (t) async {
      await pumpApp(
        t,
        StageSegments(
          progress: road(total: 3, done: 2, current: -1, title: null),
        ),
      );
      expect(find.text('İş 2/3'), findsOneWidget);
    });

    testWidgets('birleşti: hepsi dolu, adım yok', (t) async {
      await pumpApp(
        t,
        StageSegments(
          progress: road(
            total: 4,
            done: 4,
            current: -1,
            phase: TeamPhase.merged,
            key: 'merge',
            item: 4,
            title: null,
            step: null,
            allMerged: true,
          ),
          showSteps: true,
        ),
      );
      expect(_colors(t), List.filled(4, c.accent));
      expect(find.text('İş 4/4 · Birleşti'), findsOneWidget);
      expect(find.byKey(const ValueKey('step-dot')), findsNothing);
    });

    testWidgets('320 dp genişlikte 12 parça taşmaz', (t) async {
      t.view.physicalSize = const Size(320, 640);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await pumpApp(
        t,
        StageSegments(
          progress: road(
            total: 12,
            done: 5,
            title: 'Çok uzun bir işin adı burada yazılıyor',
          ),
          showSteps: true,
        ),
      );
      expect(find.byKey(const ValueKey('stage-segment')), findsNWidgets(12));
      expect(t.takeException(), isNull);
    });
  });
}
