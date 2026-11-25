import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:founder_os/domain/team/team_errors.dart';
import 'package:founder_os/domain/team/team_event.dart';
import 'package:founder_os/domain/team/team_job.dart';
import 'package:founder_os/domain/team/team_project.dart';
import 'package:founder_os/l10n/app_localizations.dart';
import 'package:founder_os/presentation/team/document_screen.dart';
import 'package:go_router/go_router.dart';

import '../../support/app_harness.dart';
import '../../support/router_location.dart';
import '../../support/team_details.dart';
import '../../support/team_projects.dart';

final _now = DateTime.utc(2026, 11, 25, 15, 6);

void main() {
  final l = lookupAppLocalizations(const Locale('tr'));

  Future<AppHarness> open(
    WidgetTester t,
    TeamProject p, {
    List<TeamEvent> history = const [],
  }) async {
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
    return h;
  }

  Future<void> tapText(WidgetTester t, String text) async {
    final f = find.text(text).last;
    await t.ensureVisible(f);
    await t.pumpAndSettle();
    await t.tap(f);
    await t.pumpAndSettle();
  }

  testWidgets('takım kartı dört rolü sabit sırayla gösterir', (t) async {
    final h = await open(
      t,
      workingProject(),
      history: [
        event(
          3,
          jobId: 'j-develop',
          agent: 'gelistirici',
          stage: TeamStage.develop,
          text: 'Edit: lib/main.dart',
        ),
      ],
    );
    expect(routerLocation(t), '/proje/not-defteri');
    double x(String s) => t.getTopLeft(find.text(s).first).dx;
    double y(String s) => t.getTopLeft(find.text(s).first).dy;
    expect(y(l.teamAgentResearcher), y(l.teamAgentChief));
    expect(x(l.teamAgentResearcher), lessThan(x(l.teamAgentChief)));
    expect(y(l.teamAgentChief), lessThan(y(l.teamAgentDeveloper)));
    expect(x(l.teamAgentDeveloper), lessThan(x(l.teamAgentReviewer)));
    expect(find.text(l.teamMemberWorking), findsOneWidget);
    expect(find.text('Edit: lib/main.dart'), findsNWidgets(2));
    expect(find.text('Geliştirme sürüyor'), findsOneWidget);
    await h.dispose(t);
  });

  testWidgets('kapsam kapısı: başlık, öneri, Belgeyi oku belgeyi açar', (
    t,
  ) async {
    final h = await open(t, scopeGateProject());
    expect(find.text('Karar: Kapsam'), findsOneWidget);
    expect(find.text('Şefin önerisi: go'), findsOneWidget);
    expect(find.text(l.gateViewChange), findsNothing);
    await tapText(t, l.gateReadDocument);
    expect(routerLocation(t), '/proje/not-defteri/belge');
    final doc = t.widget<DocumentScreen>(find.byType(DocumentScreen)).document;
    expect(doc?.title, 'Kapsam');
    expect(doc?.body, scopeDoc);
    await h.dispose(t);
  });

  testWidgets('Onayla tek istek; çift dokunmada da tek, sonra "Onaylandı"', (
    t,
  ) async {
    final h = await open(t, scopeGateProject());
    final gate = h.team.actionGate = Completer<void>();
    final approve = find.byKey(const ValueKey('gate-approve'));
    await t.ensureVisible(approve);
    await t.tap(approve);
    await t.tap(approve, warnIfMissed: false);
    await t.pump();
    gate.complete();
    await t.pumpAndSettle();
    expect(h.team.decideCalls, [('j-scope', true, null)]);
    expect(find.text(l.gateApproved), findsOneWidget);
    await h.dispose(t);
  });

  testWidgets('Onayla 409: hata gösterilmez, proje yeniden okunur', (t) async {
    final h = await open(t, scopeGateProject());
    h.team.actionFailures.add(const Rejected('İş kapıda değil.'));
    final before = h.team.getCalls.length;
    await tapText(t, l.gateApprove);
    expect(h.team.getCalls.length, greaterThan(before));
    expect(find.text('İş kapıda değil.'), findsNothing);
    expect(find.byType(SnackBar), findsNothing);
    await h.dispose(t);
  });

  testWidgets('Reddet: gerekçe sayfası, boşken pasif, note gerekçe', (t) async {
    final h = await open(t, scopeGateProject());
    await tapText(t, l.gateReject);
    expect(find.text(l.gateRejectTitle), findsOneWidget);
    expect(find.text(l.gateRejectBody), findsOneWidget);
    expect(find.text(l.gateRejectReason), findsOneWidget);
    final confirm = find.widgetWithText(FilledButton, l.gateReject).last;
    expect(t.widget<FilledButton>(confirm).onPressed, isNull);
    await t.enterText(find.byType(TextField), '  Kapsam çok geniş ');
    await t.pumpAndSettle();
    expect(t.widget<FilledButton>(confirm).onPressed, isNotNull);
    await t.tap(confirm);
    await t.pumpAndSettle();
    expect(h.team.decideCalls, [('j-scope', false, 'Kapsam çok geniş')]);
    await h.dispose(t);
  });

  testWidgets('birleştirme kapısı: Doğrulama geçti, Değişikliği gör', (
    t,
  ) async {
    final h = await open(t, mergeGateProject());
    expect(find.text('Karar: Birleştirme'), findsOneWidget);
    expect(find.text(l.verifyPassed), findsOneWidget);
    expect(find.text('İnceleyicinin hükmü: birleştir'), findsOneWidget);
    expect(find.text(l.gateReadDocument), findsNothing);
    await tapText(t, l.gateViewChange);
    final doc = t.widget<DocumentScreen>(find.byType(DocumentScreen)).document;
    expect(doc?.title, 'İnceleme');
    expect(doc?.body, reviewDoc);
    await h.dispose(t);
  });

  testWidgets('birleştirme kapısı: doğrulama yoksa "koşulmadı"', (t) async {
    final h = await open(t, mergeGateProject(verify: null));
    expect(find.text(l.verifyNotRun), findsOneWidget);
    await h.dispose(t);
  });

  testWidgets('takıldı kartı: hata metni, Tümünü gör, Yeniden dene', (t) async {
    final h = await open(t, failedProject());
    expect(find.text('Doğrulama başarısız: flutter test'), findsOneWidget);
    expect(find.text(l.teamPhaseFailed), findsOneWidget);
    await tapText(t, l.retry);
    expect(h.team.retryCalls, ['j-verify']);
    await tapText(t, l.failureSeeAll);
    final doc = t.widget<DocumentScreen>(find.byType(DocumentScreen)).document;
    expect(doc?.title, l.documentError);
    expect(doc?.body, startsWith('Doğrulama başarısız: flutter test\n'));
    await h.dispose(t);
  });

  testWidgets('akış aşama başlıklarıyla; 200 olay kaydırılabilir', (t) async {
    final events = [
      for (var i = 1; i <= 200; i++)
        event(
          i,
          stage: i <= 100 ? TeamStage.research : TeamStage.scope,
          agent: i <= 100 ? 'arastirmaci' : 'sef',
          jobId: i <= 100 ? 'j-research' : 'j-scope',
          text: 'Olay $i',
        ),
    ];
    final h = await open(t, scopeGateProject(), history: events);
    expect(find.text(l.feedTitle), findsOneWidget);
    // Tembel liste: sondaki olay henüz çizilmedi.
    expect(find.text(l.teamStageResearch), findsOneWidget);
    expect(find.text('Olay 200'), findsNothing);
    final scrollable = find.byType(Scrollable).first;
    await t.scrollUntilVisible(
      find.text(l.teamStageScope),
      600,
      scrollable: scrollable,
    );
    await t.scrollUntilVisible(
      find.text('Olay 200'),
      600,
      scrollable: scrollable,
    );
    expect(find.text('Olay 200'), findsOneWidget);
    expect(t.takeException(), isNull);
    await h.dispose(t);
  });

  testWidgets('bilinmeyen ajan ve olay türü satır olarak görünür', (t) async {
    final h = await open(
      t,
      workingProject(),
      history: [
        event(1, agent: 'gizemli-alt-ajan', text: 'Bir şey yaptı'),
        event(2, type: TeamEventType.unknown, text: 'Tuhaf olay'),
        event(3, stage: TeamStage.unknown, text: 'Aşamasız'),
      ],
    );
    expect(find.text('gizemli-alt-ajan'), findsOneWidget);
    expect(find.text('Tuhaf olay'), findsOneWidget);
    expect(find.text(l.teamUnknown), findsOneWidget);
    await h.dispose(t);
  });

  testWidgets('message olayına dokununca P4 "İleti" açılır', (t) async {
    final h = await open(
      t,
      workingProject(),
      history: [
        event(1, type: TeamEventType.message, text: 'Uzun ileti metni'),
      ],
    );
    await tapText(t, 'Uzun ileti metni');
    final doc = t.widget<DocumentScreen>(find.byType(DocumentScreen)).document;
    expect(doc?.title, l.documentMessage);
    expect(doc?.body, 'Uzun ileti metni');
    await h.dispose(t);
  });

  List<TeamEvent> many(int n) => [
    for (var i = 1; i <= n; i++) event(i, text: 'Olay $i'),
  ];

  testWidgets('en alttayken yeni olay gelince alta kayar', (t) async {
    final h = await open(t, workingProject(), history: many(40));
    final scrollable = find.byType(Scrollable).first;
    await t.scrollUntilVisible(
      find.text('Olay 40'),
      600,
      scrollable: scrollable,
    );
    await t.drag(scrollable, const Offset(0, -2000));
    await t.pumpAndSettle();
    h.team.emit(event(41, text: 'Olay 41'));
    await t.pumpAndSettle();
    expect(find.text('Olay 41').hitTestable(), findsOneWidget);
    expect(find.text(l.feedNewEvents), findsNothing);
    await h.dispose(t);
  });

  testWidgets('yukarıdayken yeni olay: "Yeni olaylar ↓" çipi', (t) async {
    final h = await open(t, workingProject(), history: many(40));
    final scrollable = find.byType(Scrollable).first;
    await t.drag(scrollable, const Offset(0, -2000));
    await t.pumpAndSettle();
    await t.drag(scrollable, const Offset(0, 600));
    await t.pumpAndSettle();
    h.team.emit(event(41, text: 'Olay 41'));
    await t.pumpAndSettle();
    expect(find.text('Olay 41').hitTestable(), findsNothing);
    expect(find.text(l.feedNewEvents), findsOneWidget);
    await t.tap(find.text(l.feedNewEvents));
    await t.pumpAndSettle();
    expect(find.text('Olay 41').hitTestable(), findsOneWidget);
    expect(find.text(l.feedNewEvents), findsNothing);
    await h.dispose(t);
  });

  testWidgets('bağlantı koparsa şerit; olay gelince kalkar', (t) async {
    final h = await open(t, workingProject(), history: many(2));
    h.team.emitError(const Unreachable());
    await t.pumpAndSettle();
    expect(find.text(l.feedReconnecting), findsOneWidget);
    h.team.emit(event(3, text: 'Olay 3'));
    await t.pumpAndSettle();
    expect(find.text(l.feedReconnecting), findsNothing);
    expect(find.text('Olay 3'), findsOneWidget);
    expect(find.text('Olay 2'), findsOneWidget);
    await h.dispose(t);
  });

  testWidgets('yeniden bağlanınca olay gelmese de şerit kalkar', (t) async {
    final h = await open(t, scopeGateProject(), history: many(2));
    h.team.emitError(const Unreachable());
    await t.pumpAndSettle();
    expect(find.text(l.feedReconnecting), findsOneWidget);
    h.team.connect();
    await t.pumpAndSettle();
    expect(find.text(l.feedReconnecting), findsNothing);
    await h.dispose(t);
  });

  testWidgets('Reddet çift dokunuş: tek gerekçe sayfası', (t) async {
    final h = await open(t, scopeGateProject());
    final reject = find.widgetWithText(FilledButton, l.gateReject);
    await t.ensureVisible(reject);
    await t.pumpAndSettle();
    await t.tap(reject);
    await t.tap(reject, warnIfMissed: false);
    await t.pumpAndSettle();
    expect(find.text(l.gateRejectTitle), findsOneWidget);
    await h.dispose(t);
  });

  testWidgets('kaldırma onayı açıkken iş başladıysa istek gitmez', (t) async {
    final h = await open(
      t,
      project(
        phase: TeamPhase.stopped,
        stage: TeamStage.scope,
        jobs: [job('j-scope', TeamStage.scope, TeamJobStatus.rejected)],
      ),
      history: [event(1, stage: TeamStage.scope, agent: 'sef')],
    );
    await t.tap(find.byTooltip(l.projectMenu));
    await t.pumpAndSettle();
    await t.tap(find.text(l.projectArchive));
    await t.pumpAndSettle();
    // Sayfa açıkken köprüde yeni iş başladı.
    h.team.details['not-defteri'] = workingProject();
    h.team.emit(event(9, type: TeamEventType.status, stage: TeamStage.develop));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('confirm-sheet-ok')));
    await t.pumpAndSettle();
    expect(h.team.archiveCalls, isEmpty);
    expect(routerLocation(t), '/proje/not-defteri');
    await h.dispose(t);
  });

  testWidgets('menü: "İşi iptal et" yalnız süren iş varken, onaydan sonra', (
    t,
  ) async {
    final h = await open(t, workingProject());
    await t.tap(find.byTooltip(l.projectMenu));
    await t.pumpAndSettle();
    expect(find.text(l.projectArchive), findsNothing);
    await t.tap(find.text(l.projectCancelJob));
    await t.pumpAndSettle();
    expect(find.text(l.projectCancelJobBody), findsOneWidget);
    expect(h.team.cancelCalls, isEmpty);
    await t.tap(find.byKey(const ValueKey('confirm-sheet-ok')));
    await t.pumpAndSettle();
    expect(h.team.cancelCalls, ['j-develop']);
    await h.dispose(t);
  });

  testWidgets('menü: "Projeyi kaldır" onaydan sonra arşivler, listeye döner', (
    t,
  ) async {
    final h = await open(
      t,
      project(
        phase: TeamPhase.stopped,
        stage: TeamStage.scope,
        jobs: [job('j-scope', TeamStage.scope, TeamJobStatus.rejected)],
      ),
    );
    await t.tap(find.byTooltip(l.projectMenu));
    await t.pumpAndSettle();
    expect(find.text(l.projectCancelJob), findsNothing);
    await t.tap(find.text(l.projectArchive));
    await t.pumpAndSettle();
    expect(find.text(l.projectArchiveBody), findsOneWidget);
    // Vazgeç: istek yok.
    await t.tap(find.text(l.cancel).last);
    await t.pumpAndSettle();
    expect(h.team.archiveCalls, isEmpty);
    await t.tap(find.byTooltip(l.projectMenu));
    await t.pumpAndSettle();
    await t.tap(find.text(l.projectArchive));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('confirm-sheet-ok')));
    await t.pumpAndSettle();
    expect(h.team.archiveCalls, ['not-defteri']);
    expect(routerLocation(t), '/projeler');
    await h.dispose(t);
  });

  testWidgets('reddedilen kapı: rol "bitti" sayılır, karar kartı yok', (
    t,
  ) async {
    final h = await open(
      t,
      project(
        phase: TeamPhase.stopped,
        stage: TeamStage.scope,
        jobs: [
          job('j-research', TeamStage.research, TeamJobStatus.done),
          job('j-scope', TeamStage.scope, TeamJobStatus.rejected),
        ],
      ),
    );
    expect(find.text(l.teamMemberRejected), findsNothing);
    expect(find.text(l.teamPhaseStopped), findsOneWidget);
    expect(find.text(l.gateApprove), findsNothing);
    await h.dispose(t);
  });

  testWidgets('401: yeniden eşleştir kartı, Ayarlar\'a gider, döngü yok', (
    t,
  ) async {
    final h = AppHarness(_now);
    h.team
      ..details['not-defteri'] = scopeGateProject()
      ..getFailure = const Unauthorized();
    await h.pump(t);
    unawaited(
      GoRouter.of(t.element(find.byType(Scaffold).first))
          .push('/proje/not-defteri'),
    );
    await t.pumpAndSettle();
    expect(find.text(l.bridgeUnauthorized), findsOneWidget);
    final calls = h.team.getCalls.length;
    await t.pump(const Duration(seconds: 5));
    expect(h.team.getCalls.length, calls);
    await tapText(t, l.goToSettings);
    expect(routerLocation(t), '/ayarlar');
    await h.dispose(t);
  });

  testWidgets('akıştan 401: kart çıkar', (t) async {
    final h = await open(t, scopeGateProject());
    h.team.emitError(const Unauthorized());
    await t.pumpAndSettle();
    expect(find.text(l.bridgeUnauthorized), findsOneWidget);
    expect(find.text('Karar: Kapsam'), findsNothing);
    await h.dispose(t);
  });

  testWidgets('8000 karakterlik fikir ve uzun hata ekranı taşırmaz', (t) async {
    final long = List.filled(400, 'çok uzun satır').join(' ');
    final h = await open(
      t,
      project(
        name: 'Ç' * 80,
        phase: TeamPhase.failed,
        stage: TeamStage.develop,
        jobs: [
          job(
            'j-develop',
            TeamStage.develop,
            TeamJobStatus.failed,
            error: '$long\n$long\n$long',
          ),
        ],
      ),
      history: [event(1, agent: 'x' * 60, text: long)],
    );
    expect(t.takeException(), isNull);
    await h.dispose(t);
  });
}
