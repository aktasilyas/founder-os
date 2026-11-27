import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:founder_os/domain/team/team_event.dart';
import 'package:founder_os/domain/team/team_job.dart';
import 'package:founder_os/domain/team/team_project.dart';
import 'package:founder_os/l10n/app_localizations.dart';
import 'package:founder_os/presentation/common/status_tag.dart';
import 'package:founder_os/presentation/team/all_steps_screen.dart';
import 'package:founder_os/presentation/team/document_screen.dart';
import 'package:founder_os/presentation/team/widgets/agent_avatar.dart';
import 'package:founder_os/presentation/theme/app_colors.dart';

import '../../support/app_harness.dart';
import '../../support/router_location.dart';
import '../../support/team_details.dart';
import '../../support/team_projects.dart';

final _now = DateTime.utc(2026, 11, 25, 15, 30);

void main() {
  final l = lookupAppLocalizations(const Locale('tr'));

  /// Proje detayını açıp "Tüm adımlar"a geçer.
  Future<AppHarness> open(
    WidgetTester t,
    TeamProject p,
    List<TeamEvent> history,
  ) async {
    final h = AppHarness(_now);
    h.team
      ..projects = [summary(p.id, name: p.name)]
      ..details[p.id] = p
      ..history.addAll(history);
    await h.pump(t);
    await t.tap(find.text(l.navProjects));
    await t.pumpAndSettle();
    await t.tap(find.text(p.name));
    await t.pumpAndSettle();
    final all = find.text(l.feedAllSteps(history.length));
    await t.ensureVisible(all);
    await t.pumpAndSettle();
    await t.tap(all);
    await t.pumpAndSettle();
    expect(routerLocation(t), '/proje/${p.id}/adimlar');
    return h;
  }

  TeamEvent research(int id, String text, {TeamEventType? type}) =>
      event(id, text: text, type: type ?? TeamEventType.tool);
  TeamEvent scope(int id, String text, {TeamEventType? type, String? agent}) =>
      event(
        id,
        jobId: 'j-scope',
        agent: agent ?? 'sef',
        stage: TeamStage.scope,
        text: text,
        type: type ?? TeamEventType.tool,
      );
  TeamEvent develop(int id, String text, {TeamEventType? type}) => event(
    id,
    jobId: 'j-develop',
    agent: 'gelistirici',
    stage: TeamStage.develop,
    text: text,
    type: type ?? TeamEventType.tool,
  );

  final sample = [
    research(1, 'WebSearch: not defteri uygulamaları'),
    research(2, 'WebFetch: https://play.google.com/store'),
    research(3, 'Araştırma bitti', type: TeamEventType.result),
    scope(4, 'Read: cikti/arastirma.md'),
    scope(5, 'Kapsam yazıldı', type: TeamEventType.result),
    scope(6, 'Onaylandı', type: TeamEventType.status, agent: 'kullanici'),
    develop(7, 'Bash: flutter create .'),
    develop(8, 'Reddedildi: git status'),
    develop(9, 'Bash: flutter test'),
  ];

  double y(WidgetTester t, String s) => t.getTopLeft(find.text(s).first).dy;

  testWidgets('başlık; aşamalar yeni → eski, adım sayısı etiketleri', (
    t,
  ) async {
    final h = await open(t, workingProject(), sample);
    expect(find.byType(AllStepsScreen), findsOneWidget);
    expect(find.text(l.allStepsTitle), findsOneWidget);
    final develop = y(t, l.teamStageDevelop);
    final scope = y(t, l.teamStageScope);
    final research = y(t, l.teamStageResearch);
    expect(develop, lessThan(scope));
    expect(scope, lessThan(research));
    // Süren aşama research, biten go tonunda; her aşamada 3 adım.
    expect(find.widgetWithText(StatusTag, '3'), findsNWidgets(3));
    final tones = [
      for (final e in find.byType(StatusTag).evaluate())
        (e.widget as StatusTag).tone,
    ];
    expect(tones, [StatusTone.research, StatusTone.go, StatusTone.go]);
    await h.dispose(t);
  });

  testWidgets('takılan aşamanın etiketi noGo tonunda', (t) async {
    final h = await open(t, failedProject(), [
      develop(1, 'Edit: lib/main.dart'),
      event(
        2,
        jobId: 'j-verify',
        agent: 'kopru',
        stage: TeamStage.verify,
        text: 'flutter test: başarısız',
      ),
    ]);
    final tags = find.byType(StatusTag);
    final tones = [
      for (final e in tags.evaluate()) (e.widget as StatusTag).tone,
    ];
    expect(tones, [StatusTone.noGo, StatusTone.go]);
    await h.dispose(t);
  });

  testWidgets('aşamada adımlar yeni → eski; koşan işin sonu "şimdi"', (
    t,
  ) async {
    final h = await open(t, workingProject(), sample);
    expect(
      y(t, l.activityTestsRunNow),
      lessThan(y(t, 'Bir komut reddedildi: git status')),
    );
    expect(
      y(t, 'Bir komut reddedildi: git status'),
      lessThan(y(t, l.activityProjectCreated)),
    );
    expect(find.text(l.teamNow), findsOneWidget);
    expect(
      y(t, l.activityApprovedScope),
      lessThan(y(t, l.activityScopeFinished)),
    );
    expect(find.text(l.activityWebFetch('play.google.com')), findsOneWidget);
    await h.dispose(t);
  });

  testWidgets('reddedilen komut soluk', (t) async {
    final h = await open(t, workingProject(), sample);
    final text = t.widget<Text>(find.text('Bir komut reddedildi: git status'));
    final context = t.element(find.text('Bir komut reddedildi: git status'));
    expect(text.style?.color, AppColors.of(context).textMuted);
    final normal = t.widget<Text>(find.text(l.activityProjectCreated));
    expect(normal.style?.color, AppColors.of(context).textPrimary);
    await h.dispose(t);
  });

  testWidgets('result satırı D7\'yi işin belgesiyle açar', (t) async {
    final p = project(
      jobs: [
        job('j-research', TeamStage.research, TeamJobStatus.done),
        job(
          'j-scope',
          TeamStage.scope,
          TeamJobStatus.approved,
          result: '# Kapsam belgesi',
        ),
        job('j-develop', TeamStage.develop, TeamJobStatus.running),
      ],
    );
    final h = await open(t, p, sample);
    await t.tap(find.text(l.activityScopeFinished));
    await t.pumpAndSettle();
    final doc = t.widget<DocumentScreen>(find.byType(DocumentScreen)).document;
    expect(doc?.title, l.teamStageScope);
    expect(doc?.body, '# Kapsam belgesi');
    expect(doc?.stage, TeamStage.scope);
    await h.dispose(t);
  });

  testWidgets('message ve error satırı D7 açar; tool satırı açmaz', (t) async {
    final h = await open(t, workingProject(), [
      develop(1, 'Edit: lib/main.dart'),
      develop(2, 'Uzun ileti\nikinci satır', type: TeamEventType.message),
      develop(3, 'Komut düştü\nayrıntı', type: TeamEventType.error),
    ]);
    await t.tap(find.text(l.activityFileEditNow('main.dart')));
    await t.pumpAndSettle();
    expect(find.byType(DocumentScreen), findsNothing);
    await t.tap(find.text('Uzun ileti'));
    await t.pumpAndSettle();
    var doc = t.widget<DocumentScreen>(find.byType(DocumentScreen)).document;
    expect(doc?.title, l.documentMessage);
    expect(doc?.body, 'Uzun ileti\nikinci satır');
    await t.tap(find.byTooltip(l.back));
    await t.pumpAndSettle();
    await t.tap(find.text('Komut düştü'));
    await t.pumpAndSettle();
    doc = t.widget<DocumentScreen>(find.byType(DocumentScreen)).document;
    expect(doc?.title, l.documentError);
    expect(doc?.body, 'Komut düştü\nayrıntı');
    await h.dispose(t);
  });

  testWidgets('bilinmeyen ajan ve olay türü satır olarak görünür', (t) async {
    final h = await open(t, workingProject(), [
      event(1, agent: 'gizemli-alt-ajan', text: 'Bir şey yaptı'),
      event(2, type: TeamEventType.unknown, text: 'Tuhaf olay'),
      event(3, stage: TeamStage.unknown, text: 'Aşamasız'),
    ]);
    expect(find.text('Bir şey yaptı'), findsOneWidget);
    expect(find.text('Tuhaf olay'), findsOneWidget);
    expect(find.text('Aşamasız'), findsOneWidget);
    expect(
      find.byWidgetPredicate(
        (w) => w is AgentAvatar && w.agent == 'gizemli-alt-ajan',
      ),
      findsOneWidget,
    );
    expect(find.text(l.teamUnknown), findsOneWidget);
    await h.dispose(t);
  });

  List<TeamEvent> many(int n) => [
    for (var i = 1; i <= n; i++) develop(i, 'Bash: komut-$i'),
  ];

  String row(int i) => l.activityCommandRun('komut-$i');

  testWidgets('200 olay tembel çizilir ve kaydırılır', (t) async {
    final h = await open(t, workingProject(), many(200));
    // En yeni üstte; en eski henüz çizilmedi.
    expect(find.text(l.activityCommandRunNow('komut-200')), findsOneWidget);
    expect(find.text(row(1)), findsNothing);
    await t.scrollUntilVisible(
      find.text(row(1)),
      600,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text(row(1)), findsOneWidget);
    expect(t.takeException(), isNull);
    await h.dispose(t);
  });

  testWidgets('en üstteyken yeni olay görünür, çip çıkmaz', (t) async {
    final h = await open(t, workingProject(), many(40));
    final scrollable = find.byType(Scrollable).first;
    await t.drag(scrollable, const Offset(0, -300));
    await t.pumpAndSettle();
    await t.drag(scrollable, const Offset(0, 2000));
    await t.pumpAndSettle();
    h.team.emit(develop(41, 'Bash: komut-41'));
    await t.pumpAndSettle();
    expect(
      find.text(l.activityCommandRunNow('komut-41')).hitTestable(),
      findsOneWidget,
    );
    expect(find.text(l.feedNewEvents), findsNothing);
    await h.dispose(t);
  });

  testWidgets('aşağıdayken yeni olay: "Yeni olaylar ↑" çipi üste götürür', (
    t,
  ) async {
    final h = await open(t, workingProject(), many(40));
    final scrollable = find.byType(Scrollable).first;
    await t.drag(scrollable, const Offset(0, -1200));
    await t.pumpAndSettle();
    h.team.emit(develop(41, 'Bash: komut-41'));
    await t.pumpAndSettle();
    final newest = find.text(l.activityCommandRunNow('komut-41'));
    expect(newest.hitTestable(), findsNothing);
    expect(find.text(l.feedNewEvents), findsOneWidget);
    await t.tap(find.text(l.feedNewEvents));
    await t.pumpAndSettle();
    expect(newest.hitTestable(), findsOneWidget);
    expect(find.text(l.feedNewEvents), findsNothing);
    await h.dispose(t);
  });

  testWidgets('aşağıdayken yeni olay okunan satırı yerinden oynatmaz', (
    t,
  ) async {
    final h = await open(t, workingProject(), many(40));
    final scrollable = find.byType(Scrollable).first;
    await t.drag(scrollable, const Offset(0, -1200));
    await t.pumpAndSettle();
    // Ekranda görünen ilk satır.
    final visible = [
      for (var i = 40; i >= 1; i--)
        if (find.byKey(ValueKey('step-$i')).hitTestable().evaluate().isNotEmpty)
          i,
    ];
    expect(visible, isNotEmpty);
    final row = find.byKey(ValueKey('step-${visible.first}'));
    final before = t.getTopLeft(row).dy;
    h.team.emit(develop(41, 'Bash: komut-41'));
    await t.pumpAndSettle();
    expect(t.getTopLeft(row).dy, moreOrLessEquals(before, epsilon: 1));
    expect(find.text(l.feedNewEvents), findsOneWidget);
    await h.dispose(t);
  });

  testWidgets('bir karttaki adım satırları eşit yükseklikte', (t) async {
    final h = await open(t, workingProject(), sample);
    double height(int id) => t.getSize(find.byKey(ValueKey('step-$id'))).height;
    // 5 result (belgeli), 4 tool, 6 kullanıcı kararı: aynı kart.
    expect(height(5), height(4));
    expect(height(6), height(4));
    expect(height(4), greaterThanOrEqualTo(48));
    await h.dispose(t);
  });

  testWidgets('açılışta gelen geçmiş olaylar çip çıkarmaz', (t) async {
    final h = await open(t, workingProject(), many(3));
    expect(find.text(l.feedNewEvents), findsNothing);
    await h.dispose(t);
  });

  testWidgets('metin ölçeği 2.0 taşmaz', (t) async {
    t.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    final h = await open(t, workingProject(), sample);
    expect(t.takeException(), isNull);
    await h.dispose(t);
  });

  testWidgets(
    'görev tanımı satırı maddenin adıyla; D7 başlığı "Görev tanımı"',
    (t) async {
      final spec = event(
        1,
        jobId: 'j-spec-2',
        agent: 'mimar',
        stage: TeamStage.spec,
        type: TeamEventType.result,
        text: '# Görev tanımı\n\nÖdendi düğmesi.',
        featureSeq: 2,
      );
      final h = await open(t, buildingProject(), [spec]);
      final text = l.activitySpecWritten('Ödendi işaretleme');
      expect(find.text(text), findsOneWidget);
      await t.tap(find.text(text));
      await t.pumpAndSettle();
      final doc = t
          .widget<DocumentScreen>(find.byType(DocumentScreen))
          .document;
      expect(doc?.title, l.teamStageSpec);
      expect(doc?.agent, 'mimar');
      await h.dispose(t);
    },
  );
}
