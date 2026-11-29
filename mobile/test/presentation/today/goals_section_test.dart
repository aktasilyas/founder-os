import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:founder_os/domain/team/goal.dart';
import 'package:founder_os/domain/team/team_errors.dart';
import 'package:founder_os/l10n/app_localizations.dart';
import 'package:founder_os/presentation/today/goal_add_sheet.dart';
import 'package:founder_os/presentation/today/today_screen.dart';

import '../../support/app_harness.dart';
import '../../support/team_details.dart';
import '../../support/team_projects.dart';

final _now = DateTime.utc(2026, 11, 30, 9);

void main() {
  final l = lookupAppLocalizations(const Locale('tr'));

  Goal goal(String id, GoalHorizon h, int minute, {String? title}) => Goal(
    id: id,
    title: title ?? 'Hedef $id',
    horizon: h,
    createdAt: DateTime.utc(2026, 11, 30, 8, minute),
  );

  Future<AppHarness> open(
    WidgetTester t, {
    List<Goal>? goals,
    TeamFailure? goalFailure,
  }) async {
    t.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(t.platformDispatcher.clearAccessibilityFeaturesTestValue);
    final h = AppHarness(_now);
    h.team
      ..projects = [summary('not-defteri', name: 'Not Defteri')]
      ..goals = goals
      ..goalListFailure = goalFailure;
    h.team.details['not-defteri'] = project();
    await h.pump(t);
    await t.tap(find.text(l.navToday).last);
    await t.pumpAndSettle();
    return h;
  }

  Finder card() => find.byKey(const ValueKey('goals-card'));

  Future<void> reveal(WidgetTester t, Finder f) async {
    await t.dragUntilVisible(
      f,
      find.byType(TodayScreen),
      const Offset(0, -200),
    );
    await t.pumpAndSettle();
  }

  testWidgets('ufka göre gruplu, ufuk sırasıyla; grup içinde eskisi önce', (
    t,
  ) async {
    final h = await open(
      t,
      goals: [
        goal('q1', GoalHorizon.quarter, 1),
        goal('w2', GoalHorizon.week, 5),
        goal('d1', GoalHorizon.day, 9),
        goal('w1', GoalHorizon.week, 2),
      ],
    );
    await reveal(t, find.byKey(const ValueKey('goals-add')));
    expect(find.text(l.goalsTitle), findsOneWidget);
    expect(find.text('4'), findsOneWidget);
    final order = [
      'goals-horizon-day',
      'goal-d1',
      'goals-horizon-week',
      'goal-w1',
      'goal-w2',
      'goals-horizon-quarter',
      'goal-q1',
    ].map((k) => t.getTopLeft(find.byKey(ValueKey(k))).dy).toList();
    for (var i = 1; i < order.length; i++) {
      expect(order[i], greaterThan(order[i - 1]));
    }
    expect(find.byKey(const ValueKey('goals-horizon-month')), findsNothing);
    expect(
      find.descendant(of: card(), matching: find.text(l.goalHorizonDay)),
      findsOneWidget,
    );
    expect(find.text(l.goalHorizonQuarter), findsOneWidget);
    await h.dispose(t);
  });

  testWidgets('boş durum: Henüz hedef yok ve Hedef ekle', (t) async {
    final h = await open(t, goals: []);
    await reveal(t, find.byKey(const ValueKey('goals-add')));
    expect(find.text(l.goalsEmpty), findsOneWidget);
    expect(find.text(l.goalsAdd), findsOneWidget);
    await h.dispose(t);
  });

  testWidgets('köprü desteklemiyor (404): bölüm yok, ekran çalışır', (t) async {
    final h = await open(t);
    await t.drag(find.byType(TodayScreen), const Offset(0, -2000));
    await t.pumpAndSettle();
    expect(card(), findsNothing);
    expect(find.text(l.goalsTitle), findsNothing);
    expect(find.byKey(const ValueKey('office-card')), findsOneWidget);
    expect(t.takeException(), isNull);
    await h.dispose(t);
  });

  testWidgets('hedef okuması düşerse ileti görünür, ekranın geri kalanı da', (
    t,
  ) async {
    final h = await open(t, goalFailure: const Unreachable());
    await reveal(t, find.byKey(const ValueKey('goals-error')));
    expect(find.text(l.bridgeUnreachableHint), findsOneWidget);
    expect(find.byKey(const ValueKey('office-card')), findsOneWidget);
    await h.dispose(t);
  });

  testWidgets('ekleme: başlık ve ufuk gider, sayfa kapanır, liste yenilenir', (
    t,
  ) async {
    final h = await open(t, goals: []);
    await reveal(t, find.byKey(const ValueKey('goals-add')));
    await t.tap(find.byKey(const ValueKey('goals-add')));
    await t.pumpAndSettle();
    expect(find.byType(GoalAddSheet), findsOneWidget);
    final submit = find.byKey(const ValueKey('goal-add-submit'));
    expect(
      t
          .widget<FilledButton>(
            find.descendant(of: submit, matching: find.byType(FilledButton)),
          )
          .onPressed,
      isNull,
    );
    await t.enterText(
      find.byKey(const ValueKey('goal-add-title')),
      '  İlk müşteriyle konuş  ',
    );
    await t.tap(find.byKey(const ValueKey('goal-horizon-month')));
    await t.pump();
    await t.tap(submit);
    await t.pumpAndSettle();
    expect(h.team.addGoalCalls, [('İlk müşteriyle konuş', GoalHorizon.month)]);
    expect(find.byType(GoalAddSheet), findsNothing);
    await reveal(t, find.text('İlk müşteriyle konuş'));
    expect(find.text('İlk müşteriyle konuş'), findsOneWidget);
    expect(find.text(l.goalsEmpty), findsNothing);
    await h.dispose(t);
  });

  testWidgets('gönderilirken düğme pasif; ikinci dokunuş istek atmaz', (
    t,
  ) async {
    final h = await open(t, goals: []);
    final gate = h.team.goalGate = Completer<void>();
    await reveal(t, find.byKey(const ValueKey('goals-add')));
    await t.tap(find.byKey(const ValueKey('goals-add')));
    await t.pumpAndSettle();
    await t.enterText(find.byKey(const ValueKey('goal-add-title')), 'Hedef');
    await t.pump();
    final submit = find.byKey(const ValueKey('goal-add-submit'));
    await t.tap(submit);
    await t.pump();
    expect(
      t
          .widget<FilledButton>(
            find.descendant(of: submit, matching: find.byType(FilledButton)),
          )
          .onPressed,
      isNull,
    );
    await t.tap(submit, warnIfMissed: false);
    await t.pump();
    expect(h.team.addGoalCalls, hasLength(1));
    gate.complete();
    await t.pumpAndSettle();
    expect(find.byType(GoalAddSheet), findsNothing);
    await h.dispose(t);
  });

  testWidgets('409: köprünün iletisi alanın altında, sayfa açık kalır', (
    t,
  ) async {
    final h = await open(t, goals: []);
    h.team.goalFailures.add(
      const Rejected('Bu ufukta en çok 3 etkin hedef olabilir.'),
    );
    await reveal(t, find.byKey(const ValueKey('goals-add')));
    await t.tap(find.byKey(const ValueKey('goals-add')));
    await t.pumpAndSettle();
    await t.enterText(find.byKey(const ValueKey('goal-add-title')), 'Dördüncü');
    await t.pump();
    await t.tap(find.byKey(const ValueKey('goal-add-submit')));
    await t.pumpAndSettle();
    expect(find.byType(GoalAddSheet), findsOneWidget);
    expect(
      find.text('Bu ufukta en çok 3 etkin hedef olabilir.'),
      findsOneWidget,
    );
    expect(h.team.addGoalCalls, hasLength(1));
    await h.dispose(t);
  });

  testWidgets('başlık en çok 120 karakter', (t) async {
    final h = await open(t, goals: []);
    await reveal(t, find.byKey(const ValueKey('goals-add')));
    await t.tap(find.byKey(const ValueKey('goals-add')));
    await t.pumpAndSettle();
    await t.enterText(find.byKey(const ValueKey('goal-add-title')), 'a' * 130);
    await t.pump();
    final field = t.widget<TextField>(
      find.byKey(const ValueKey('goal-add-title')),
    );
    expect(field.controller!.text.length, goalTitleMax);
    await h.dispose(t);
  });

  testWidgets('Tamamlandı: onay sorusu yok, hedef arşivlenir ve düşer', (
    t,
  ) async {
    final h = await open(
      t,
      goals: [goal('d1', GoalHorizon.day, 1), goal('d2', GoalHorizon.day, 2)],
    );
    final done = find.byKey(const ValueKey('goal-done-d1'));
    await reveal(t, done);
    expect(t.getSize(done).height, greaterThanOrEqualTo(48));
    expect(t.getSize(done).width, greaterThanOrEqualTo(48));
    expect(
      find.bySemanticsLabel(l.goalDoneSemantics('Hedef d1')),
      findsOneWidget,
    );
    await t.tap(done);
    await t.pumpAndSettle();
    expect(h.team.archiveGoalCalls, ['d1']);
    expect(find.byType(BottomSheet), findsNothing);
    expect(find.byKey(const ValueKey('goal-d1')), findsNothing);
    expect(find.byKey(const ValueKey('goal-d2')), findsOneWidget);
    await h.dispose(t);
  });

  testWidgets('arşiv hatası kartta görünür, hedef kalır', (t) async {
    final h = await open(t, goals: [goal('d1', GoalHorizon.day, 1)]);
    h.team.goalFailures.add(const Rejected('Hedef bulunamadı.'));
    final done = find.byKey(const ValueKey('goal-done-d1'));
    await reveal(t, done);
    await t.tap(done);
    await t.pumpAndSettle();
    expect(find.text('Hedef bulunamadı.'), findsOneWidget);
    expect(find.byKey(const ValueKey('goal-d1')), findsOneWidget);
    await h.dispose(t);
  });

  testWidgets('390 dp ve metin ölçeği 2.0: taşma yok', (t) async {
    t.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    final h = await open(
      t,
      goals: [
        goal(
          'd1',
          GoalHorizon.day,
          1,
          title: 'Çok uzun bir hedef başlığı ' * 4,
        ),
        goal('q1', GoalHorizon.quarter, 2),
      ],
    );
    await reveal(t, find.byKey(const ValueKey('goals-add')));
    expect(t.takeException(), isNull);
    await t.tap(find.byKey(const ValueKey('goals-add')));
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
    expect(find.text(l.goalHorizonQuarter), findsWidgets);
    await h.dispose(t);
  });
}
