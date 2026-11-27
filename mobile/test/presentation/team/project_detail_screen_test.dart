import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:founder_os/domain/team/team_board.dart';
import 'package:founder_os/domain/team/team_errors.dart';
import 'package:founder_os/domain/team/team_event.dart';
import 'package:founder_os/domain/team/team_job.dart';
import 'package:founder_os/domain/team/team_project.dart';
import 'package:founder_os/domain/team/usage.dart';
import 'package:founder_os/l10n/app_localizations.dart';
import 'package:founder_os/presentation/common/format.dart';
import 'package:founder_os/presentation/team/document_screen.dart';
import 'package:founder_os/presentation/team/widgets/highlight_feed.dart';
import 'package:founder_os/presentation/team/widgets/team_strip.dart';
import 'package:founder_os/presentation/theme/app_metrics.dart';
import 'package:go_router/go_router.dart';

import '../../support/app_harness.dart';
import '../../support/pump_app.dart';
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

  ProjectDocument? openedDocument(WidgetTester t) =>
      t.widget<DocumentScreen>(find.byType(DocumentScreen)).document;

  TeamEvent developTool(int id, String text) => event(
    id,
    jobId: 'j-develop',
    agent: 'gelistirici',
    stage: TeamStage.develop,
    text: text,
  );

  group('D3 çalışıyor', () {
    testWidgets('başlık "Proje", etiket, ad, fikir ve aşama çubuğu', (t) async {
      final h = await open(t, workingProject());
      expect(routerLocation(t), '/proje/not-defteri');
      expect(find.text(l.projectDetailTitle), findsOneWidget);
      expect(find.text('Geliştirme sürüyor'), findsOneWidget);
      expect(find.text('Not Defteri'), findsOneWidget);
      expect(
        find.text('Tek ekranlı basit bir not defteri: not ekle, listele, sil.'),
        findsOneWidget,
      );
      expect(find.text('3/6 · Geliştirme'), findsOneWidget);
      await h.dispose(t);
    });

    testWidgets('"Şu an" kartı rol, şimdiki etkinlik ve süre', (t) async {
      final h = await open(
        t,
        workingProject(),
        history: [developTool(3, 'Write: test/note_list_test.dart')],
      );
      expect(find.text('Geliştirici çalışıyor'), findsOneWidget);
      // İş 14:58'de başladı, saat 15:06.
      expect(
        find.text('note_list_test.dart dosyasını yazıyor · 8 dk'),
        findsOneWidget,
      );
      await h.dispose(t);
    });

    testWidgets('köprü koşarken "Köprü çalışıyor"', (t) async {
      final h = await open(
        t,
        project(
          stage: TeamStage.verify,
          jobs: [
            job('j-develop', TeamStage.develop, TeamJobStatus.done),
            job('j-verify', TeamStage.verify, TeamJobStatus.running),
          ],
        ),
      );
      expect(find.text('Köprü çalışıyor'), findsOneWidget);
      await h.dispose(t);
    });

    testWidgets('takım şeridi beş rolü sabit sırayla, durum metniyle', (
      t,
    ) async {
      final h = await open(t, workingProject());
      double x(String s) => t.getTopLeft(find.text(s).first).dx;
      double y(String s) => t.getTopLeft(find.text(s).first).dy;
      expect(y(l.teamAgentResearcher), y(l.teamAgentReviewer));
      expect(y(l.teamAgentArchitect), y(l.teamAgentReviewer));
      expect(x(l.teamAgentResearcher), lessThan(x(l.teamAgentChief)));
      expect(x(l.teamAgentChief), lessThan(x(l.teamAgentArchitect)));
      expect(x(l.teamAgentArchitect), lessThan(x(l.teamAgentDeveloper)));
      expect(x(l.teamAgentDeveloper), lessThan(x(l.teamAgentReviewer)));
      expect(find.text(l.teamMemberDone), findsNWidgets(2));
      expect(find.text(l.teamMemberWorking), findsOneWidget);
      // K4 projesinde mimarın işi yok: mimar ve inceleyici sırada.
      expect(find.text(l.teamMemberQueued), findsNWidgets(2));
      await h.dispose(t);
    });

    testWidgets('akış en çok 6 satır; "Tüm adımlar (N)" adımları açar', (
      t,
    ) async {
      final history = [
        for (var i = 1; i <= 8; i++)
          event(
            i,
            type: TeamEventType.result,
            text: 'Sonuç $i',
            stage: TeamStage.research,
          ),
        for (var i = 9; i <= 12; i++) event(i, text: 'Olay $i'),
      ];
      final h = await open(t, workingProject(), history: history);
      expect(find.byType(HighlightRow, skipOffstage: false), findsNWidgets(6));
      await tapText(t, l.feedAllSteps(12));
      expect(routerLocation(t), '/proje/not-defteri/adimlar');
      await h.dispose(t);
    });

    testWidgets('belgeli satır (result) D7\'yi işin belgesiyle açar', (
      t,
    ) async {
      final p = project(
        jobs: [
          job(
            'j-research',
            TeamStage.research,
            TeamJobStatus.done,
            result: '# Araştırma\n\nGövde',
          ),
          job('j-develop', TeamStage.develop, TeamJobStatus.running),
        ],
      );
      final h = await open(
        t,
        p,
        history: [
          event(1, type: TeamEventType.result, text: 'Araştırma bitti'),
        ],
      );
      await tapText(t, l.activityResearchFinished);
      expect(routerLocation(t), '/proje/not-defteri/belge');
      expect(openedDocument(t)?.title, l.teamStageResearch);
      expect(openedDocument(t)?.body, '# Araştırma\n\nGövde');
      expect(openedDocument(t)?.agent, 'arastirmaci');
      await h.dispose(t);
    });

    testWidgets('eylem çubuğu yok', (t) async {
      final h = await open(t, workingProject());
      expect(find.text(l.gateApprove), findsNothing);
      expect(find.text(l.projectStop), findsNothing);
      await h.dispose(t);
    });
  });

  testWidgets('takım şeridi beş durumun metnini ve rengini taşır', (t) async {
    Future<void> pumpStrip(List<TeamMember> members) =>
        pumpApp(t, TeamStrip(members: members));
    await pumpStrip(const [
      TeamMember(agent: 'arastirmaci', state: MemberState.done),
      TeamMember(agent: 'sef', state: MemberState.awaitingYou),
      TeamMember(agent: 'gelistirici', state: MemberState.stuck),
      TeamMember(agent: 'inceleyici', state: MemberState.queued),
    ]);
    expect(find.text(l.teamMemberDone), findsOneWidget);
    expect(find.text(l.teamMemberAwaiting), findsOneWidget);
    expect(find.text(l.teamMemberFailed), findsOneWidget);
    expect(find.text(l.teamMemberQueued), findsOneWidget);
    expect(
      find.bySemanticsLabel(
        l.teamDotPair(l.teamAgentReviewer, l.teamMemberQueued),
      ),
      findsOneWidget,
    );
    await pumpStrip(const [
      TeamMember(agent: 'arastirmaci', state: MemberState.working),
    ]);
    expect(find.text(l.teamMemberWorking), findsOneWidget);
  });

  group('D4 kapsam kararı', () {
    testWidgets('başlık, şefin önerisi Go, özet kutusu, tamamını oku', (
      t,
    ) async {
      final h = await open(t, scopeGateProject());
      expect(find.text(l.teamPhaseAwaitingDecision), findsOneWidget);
      expect(find.text(l.scopeQuestion), findsOneWidget);
      expect(find.text(l.scopeChiefRecommendation), findsOneWidget);
      expect(find.text(l.recommendationGo), findsOneWidget);
      expect(find.text(l.scopeBoxTitle), findsOneWidget);
      expect(
        find.text('Fatura ekle, listele, ödendi işaretle'),
        findsOneWidget,
      );
      expect(find.text('Aylık tahsilat özeti'), findsOneWidget);
      expect(
        find.text(l.scopeFirstFeature('Fatura ekleme ve listeleme')),
        findsOneWidget,
      );
      await tapText(t, l.scopeReadAll);
      expect(routerLocation(t), '/proje/not-defteri/belge');
      expect(openedDocument(t)?.title, 'Kapsam');
      expect(openedDocument(t)?.body, scopeDoc);
      expect(openedDocument(t)?.stage, TeamStage.scope);
      await h.dispose(t);
    });

    testWidgets('öneri etiketi üç değer', (t) async {
      for (final (value, label) in [
        ('go', l.recommendationGo),
        ('no-go', l.recommendationNoGo),
        ('belirsiz', l.recommendationUnclear),
      ]) {
        final h = await open(
          t,
          scopeGateProject(doc: '## Öneri\n\nÖneri: $value\n'),
        );
        expect(find.text(label), findsOneWidget, reason: value);
        await h.dispose(t);
      }
    });

    testWidgets('belgeler kartı: sonucu olan her aşama, dokununca D7', (
      t,
    ) async {
      final h = await open(t, scopeGateProject());
      expect(find.text(l.documentResearch), findsOneWidget);
      expect(find.text(l.documentScope), findsOneWidget);
      expect(find.text(l.documentDevelop), findsNothing);
      await tapText(t, l.documentResearch);
      expect(openedDocument(t)?.title, l.teamStageResearch);
      expect(openedDocument(t)?.body, '# A');
      await h.dispose(t);
    });

    testWidgets('eylem çubuğu "Reddet" / "Onayla"; fikir görünür', (t) async {
      final h = await open(t, scopeGateProject());
      expect(find.widgetWithText(FilledButton, l.gateReject), findsOneWidget);
      expect(find.widgetWithText(FilledButton, l.gateApprove), findsOneWidget);
      expect(
        find.text('Tek ekranlı basit bir not defteri: not ekle, listele, sil.'),
        findsOneWidget,
      );
      await h.dispose(t);
    });

    testWidgets('başlıksız belge: özet kutusu ve etiket yok, Onayla çalışır', (
      t,
    ) async {
      final h = await open(
        t,
        scopeGateProject(doc: 'Serbest metin, başlık yok.\n\n```\n# kod\n```'),
      );
      expect(t.takeException(), isNull);
      expect(find.text(l.scopeQuestion), findsOneWidget);
      expect(find.text(l.scopeBoxTitle), findsNothing);
      expect(find.text(l.recommendationGo), findsNothing);
      expect(find.text(l.scopeReadAll), findsOneWidget);
      await tapText(t, l.gateApprove);
      expect(h.team.decideCalls, [('j-scope', true, null)]);
      await h.dispose(t);
    });

    testWidgets('boş belge: "tamamını oku" yok, Reddet çalışır', (t) async {
      final h = await open(t, scopeGateProject(doc: null));
      expect(t.takeException(), isNull);
      expect(find.text(l.scopeReadAll), findsNothing);
      expect(find.text(l.documentScope), findsNothing);
      await tapText(t, l.gateReject);
      expect(find.text(l.gateRejectTitle), findsOneWidget);
      await h.dispose(t);
    });

    testWidgets('Onayla tek istek; çift dokunmada da tek, sonra "Onaylandı"', (
      t,
    ) async {
      final h = await open(t, scopeGateProject());
      final gate = h.team.actionGate = Completer<void>();
      final approve = find.byKey(const ValueKey('gate-approve'));
      await t.tap(approve);
      await t.tap(approve, warnIfMissed: false);
      await t.pump();
      gate.complete();
      await t.pumpAndSettle();
      expect(h.team.decideCalls, [('j-scope', true, null)]);
      expect(find.text(l.gateApproved), findsOneWidget);
      await h.dispose(t);
    });

    testWidgets('Onayla 409: hata gösterilmez, proje yeniden okunur', (
      t,
    ) async {
      final h = await open(t, scopeGateProject());
      h.team.actionFailures.add(const Rejected('İş kapıda değil.'));
      final before = h.team.getCalls.length;
      await tapText(t, l.gateApprove);
      expect(h.team.getCalls.length, greaterThan(before));
      expect(find.text('İş kapıda değil.'), findsNothing);
      expect(find.byType(SnackBar), findsNothing);
      await h.dispose(t);
    });

    testWidgets('Reddet: gerekçe sayfası, boşken pasif, note gerekçe', (
      t,
    ) async {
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

    testWidgets('Reddet çift dokunuş: tek gerekçe sayfası', (t) async {
      final h = await open(t, scopeGateProject());
      final reject = find.widgetWithText(FilledButton, l.gateReject);
      await t.tap(reject);
      await t.tap(reject, warnIfMissed: false);
      await t.pumpAndSettle();
      expect(find.text(l.gateRejectTitle), findsOneWidget);
      await h.dispose(t);
    });
  });

  group('D5 birleştirme kararı', () {
    testWidgets('hüküm, doğrulama Geçti, Yazılan, bulgu; Birleştir onaylar', (
      t,
    ) async {
      final h = await open(t, mergeGateProject());
      expect(find.text(l.mergeQuestion), findsOneWidget);
      expect(find.text(l.mergeReviewerVerdict), findsOneWidget);
      expect(find.text(l.verdictMergeable), findsOneWidget);
      expect(find.text(l.teamStageVerify), findsWidgets);
      expect(find.text(l.verifyPassedTag), findsOneWidget);
      expect(find.text(l.mergeBuilt), findsOneWidget);
      expect(find.text('Not ekleme ve listeleme ekranı'), findsOneWidget);
      expect(
        find.text(l.mergeFinding('1 küçük (boş not kaydedilebiliyor)')),
        findsOneWidget,
      );
      // Fikir metni D5'te gösterilmez.
      expect(
        find.text('Tek ekranlı basit bir not defteri: not ekle, listele, sil.'),
        findsNothing,
      );
      expect(find.text(l.documentReview), findsOneWidget);
      expect(find.text(l.documentVerify), findsOneWidget);
      expect(find.text(l.documentDevelop), findsOneWidget);
      await tapText(t, l.mergeApprove);
      expect(h.team.decideCalls, [('j-review', true, null)]);
      await h.dispose(t);
    });

    testWidgets('doğrulama yoksa "Koşulmadı"', (t) async {
      final h = await open(t, mergeGateProject(verify: null));
      expect(find.text(l.verifyNotRunTag), findsOneWidget);
      expect(find.text(l.verifyPassedTag), findsNothing);
      await h.dispose(t);
    });

    testWidgets('başlıksız inceleme: hüküm ve bulgu yok, Reddet çalışır', (
      t,
    ) async {
      final h = await open(t, mergeGateProject(review: 'Kısa not.'));
      expect(t.takeException(), isNull);
      expect(find.text(l.verdictMergeable), findsNothing);
      expect(find.textContaining('Bulgu:'), findsNothing);
      await tapText(t, l.gateReject);
      await t.enterText(find.byType(TextField), 'Eksik');
      await t.pumpAndSettle();
      await t.tap(find.widgetWithText(FilledButton, l.gateReject).last);
      await t.pumpAndSettle();
      expect(h.team.decideCalls, [('j-review', false, 'Eksik')]);
      await h.dispose(t);
    });
  });

  group('D6 takıldı', () {
    testWidgets('başlık ilk satır, gövde, ayrıntı D7, Yeniden dene', (t) async {
      final h = await open(t, failedProject());
      expect(find.text(l.teamPhaseFailed), findsOneWidget);
      expect(find.text('Doğrulama başarısız'), findsOneWidget);
      expect(
        find.textContaining('flutter test 2 testte kaldı.'),
        findsOneWidget,
      );
      // Fikir metni D6'da gösterilmez.
      expect(
        find.text('Tek ekranlı basit bir not defteri: not ekle, listele, sil.'),
        findsNothing,
      );
      await tapText(t, l.retry);
      expect(h.team.retryCalls, ['j-verify']);
      await tapText(t, l.failureSeeDetails);
      expect(openedDocument(t)?.title, l.documentError);
      expect(openedDocument(t)?.body, startsWith('Doğrulama başarısız\n'));
      await h.dispose(t);
    });

    testWidgets('akış altta görünür', (t) async {
      final h = await open(
        t,
        failedProject(),
        history: [
          event(
            1,
            jobId: 'j-verify',
            agent: 'kopru',
            stage: TeamStage.verify,
            text: 'flutter analyze: geçti',
          ),
        ],
      );
      expect(find.text(l.feedTitle), findsOneWidget);
      expect(find.text(l.activityAnalyzePassed), findsOneWidget);
      await h.dispose(t);
    });

    testWidgets('"Projeyi durdur" onay ister ve archiveProject çağırır', (
      t,
    ) async {
      final h = await open(t, failedProject());
      await tapText(t, l.projectStop);
      expect(find.text(l.projectArchiveBody), findsOneWidget);
      await t.tap(find.text(l.cancel).last);
      await t.pumpAndSettle();
      expect(h.team.archiveCalls, isEmpty);
      await tapText(t, l.projectStop);
      await t.tap(find.byKey(const ValueKey('confirm-sheet-ok')));
      await t.pumpAndSettle();
      expect(h.team.archiveCalls, ['not-defteri']);
      expect(routerLocation(t), '/projeler');
      await h.dispose(t);
    });
  });

  group('durduruldu ve birleştirildi', () {
    TeamProject merged() => project(
      phase: TeamPhase.merged,
      stage: TeamStage.merge,
      jobs: [
        job('j-research', TeamStage.research, TeamJobStatus.done, result: '#'),
        job('j-scope', TeamStage.scope, TeamJobStatus.approved, result: '#'),
        job('j-merge', TeamStage.merge, TeamJobStatus.done),
      ],
    );

    testWidgets('birleştirildi: etiket, belgeler, akış; eylem çubuğu yok', (
      t,
    ) async {
      final h = await open(t, merged());
      expect(find.text(l.teamPhaseMerged), findsOneWidget);
      expect(find.text('6/6 · Birleştirme'), findsOneWidget);
      expect(find.text(l.documentScope), findsOneWidget);
      expect(find.text(l.feedTitle), findsOneWidget);
      expect(find.text(l.gateApprove), findsNothing);
      expect(find.text(l.retry), findsNothing);
      expect(find.text(l.projectStop), findsNothing);
      await h.dispose(t);
    });

    testWidgets('reddedilen kapı: durduruldu, karar kartı yok', (t) async {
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
      expect(find.text(l.teamPhaseStopped), findsOneWidget);
      expect(find.text(l.gateApprove), findsNothing);
      expect(find.text(l.scopeQuestion), findsNothing);
      await h.dispose(t);
    });
  });

  group('D12 yapım', () {
    Finder row(int seq) => find.byKey(ValueKey('roadmap-card-row-$seq'));
    List<int> visibleRows() => [
      for (var seq = 1; seq <= 5; seq++)
        if (row(seq).evaluate().isNotEmpty) seq,
    ];
    double rowY(WidgetTester t, int seq) => t.getTopLeft(row(seq)).dy;

    testWidgets('5 maddede kartta 3 satır, süren iş ortada', (t) async {
      final h = await open(t, buildingProject());
      expect(find.text(l.roadmapTitle), findsOneWidget);
      expect(find.text(l.roadmapAll(5)), findsOneWidget);
      expect(visibleRows(), [1, 2, 3]);
      expect(rowY(t, 1), lessThan(rowY(t, 2)));
      expect(rowY(t, 2), lessThan(rowY(t, 3)));
      expect(find.text(buildingTitles[1]), findsWidgets);
      expect(find.text(buildingTitles[3]), findsNothing);
      await h.dispose(t);
    });

    testWidgets('kart "Şu an" kartının altında, takımın üstünde', (t) async {
      final h = await open(t, buildingProject());
      double y(String s) => t.getTopLeft(find.text(s).first).dy;
      expect(
        y(l.nowWorking(l.teamAgentDeveloper)),
        lessThan(y(l.roadmapTitle)),
      );
      expect(rowY(t, 3), lessThan(y(l.teamAgentArchitect)));
      await h.dispose(t);
    });

    testWidgets(
      'pencere kayar: ilk iş sürerken ilk üç, son iş sürerken son üç',
      (t) async {
        var h = await open(t, buildingProject(active: 1));
        expect(visibleRows(), [1, 2, 3]);
        await h.dispose(t);
        h = await open(t, buildingProject(active: 5));
        expect(visibleRows(), [3, 4, 5]);
        await h.dispose(t);
        h = await open(t, buildingProject(active: 3));
        expect(visibleRows(), [2, 3, 4]);
        await h.dispose(t);
      },
    );

    testWidgets('durum satırları: birleşti saatiyle, sürüyor, sırada', (
      t,
    ) async {
      final at = DateTime.utc(2026, 11, 25, 14, 42);
      final h = await open(t, buildingProject(at: at));
      expect(
        find.text(l.teamDotPair(l.roadmapStatusMerged, clockTime(at))),
        findsOneWidget,
      );
      expect(find.text(l.teamPhaseWorking(l.teamStageDevelop)), findsWidgets);
      expect(
        find.descendant(
          of: row(3),
          matching: find.text(l.roadmapStatusPending),
        ),
        findsOneWidget,
      );
      await h.dispose(t);
    });

    testWidgets('"Tümü (5)" yol haritasını açar', (t) async {
      final h = await open(t, buildingProject());
      await tapText(t, l.roadmapAll(5));
      expect(routerLocation(t), '/proje/not-defteri/yol-haritasi');
      await h.dispose(t);
    });

    testWidgets('satıra dokunmak da yol haritasını açar', (t) async {
      final h = await open(t, buildingProject());
      await t.ensureVisible(row(3));
      await t.pumpAndSettle();
      await t.tap(row(3));
      await t.pumpAndSettle();
      expect(routerLocation(t), '/proje/not-defteri/yol-haritasi');
      await h.dispose(t);
    });

    testWidgets('takımda beş üye; mimar görev tanımını bitirdi', (t) async {
      final h = await open(t, buildingProject());
      for (final name in [
        l.teamAgentResearcher,
        l.teamAgentChief,
        l.teamAgentArchitect,
        l.teamAgentDeveloper,
        l.teamAgentReviewer,
      ]) {
        expect(
          find.descendant(
            of: find.byType(TeamStrip),
            matching: find.text(name),
          ),
          findsOneWidget,
          reason: name,
        );
      }
      final members = t.widget<TeamStrip>(find.byType(TeamStrip)).members;
      expect(members.map((m) => m.agent).toList(), [
        'arastirmaci',
        'sef',
        'mimar',
        'gelistirici',
        'inceleyici',
      ]);
      expect(members[2].state, MemberState.done);
      expect(members[3].state, MemberState.working);
      // 1. maddenin incelemesi bitti; şerit süren 2. maddeye bakar.
      expect(members[4].state, MemberState.queued);
      await h.dispose(t);
    });

    testWidgets(
      'akış: görev tanımı maddenin adıyla, kendiliğinden birleştirme',
      (t) async {
        final h = await open(
          t,
          buildingProject(),
          history: [
            event(
              1,
              jobId: 'j-merge-1',
              agent: 'kopru',
              type: TeamEventType.status,
              stage: TeamStage.merge,
              text: 'Fatura ekleme ve listeleme ana dala birleştirildi.',
              featureSeq: 1,
            ),
            event(
              2,
              jobId: 'j-spec-2',
              agent: 'mimar',
              type: TeamEventType.result,
              stage: TeamStage.spec,
              text: '# Görev tanımı',
              featureSeq: 2,
            ),
          ],
        );
        expect(
          find.text(l.activitySpecWritten('Ödendi işaretleme')),
          findsOneWidget,
        );
        expect(
          find.text(l.activityFeatureMerged('Fatura ekleme ve listeleme')),
          findsOneWidget,
        );
        await h.dispose(t);
      },
    );

    testWidgets('K4 projesi: yol haritası kartı yok, eski çubuk', (t) async {
      final h = await open(t, workingProject());
      expect(t.takeException(), isNull);
      expect(find.text(l.roadmapTitle), findsNothing);
      expect(find.byKey(const ValueKey('roadmap-all')), findsNothing);
      expect(find.text('3/6 · Geliştirme'), findsOneWidget);
      // D3: fikir metni görünür.
      expect(find.text(workingProject().idea), findsOneWidget);
      await h.dispose(t);
    });

    testWidgets('yol haritası kartı varken fikir metni gizli', (t) async {
      final h = await open(t, buildingProject());
      expect(find.text(l.roadmapTitle), findsOneWidget);
      expect(find.text(buildingProject().idea), findsNothing);
      await h.dispose(t);
    });

    testWidgets('plan aşamasında kart çizilmez, fikir görünür', (t) async {
      final p = buildingProject(stage: TeamStage.plan);
      final h = await open(t, p);
      expect(find.text(l.roadmapTitle), findsNothing);
      expect(find.text(p.idea), findsOneWidget);
      await h.dispose(t);
    });

    testWidgets('320 dp: beş üyeli şerit ve kart taşmaz, adlar sütuna sığar', (
      t,
    ) async {
      final h = await open(t, buildingProject());
      t.view.physicalSize = const Size(640, 1688);
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
      final strip = t.getSize(find.byType(TeamStrip)).width;
      // 320 dp ekran, iki yanda ekran boşluğu.
      expect(strip, 320 - 2 * AppSpacing.screen);
      final column = (strip - 2 * AppSpacing.s) / 5;
      for (final name in [
        l.teamAgentResearcher,
        l.teamAgentChief,
        l.teamAgentArchitect,
        l.teamAgentDeveloper,
        l.teamAgentReviewer,
      ]) {
        final text = find.descendant(
          of: find.byType(TeamStrip),
          matching: find.text(name),
        );
        expect(t.widget<Text>(text).maxLines, 1, reason: name);
        expect(t.getSize(text).width, lessThanOrEqualTo(column), reason: name);
      }
      await h.dispose(t);
    });
  });

  group('plan kapısı (ara çözüm)', () {
    testWidgets('başlık, mimarın planı, belge bağlantısı D7 "Mimari"', (
      t,
    ) async {
      final h = await open(t, planGateProject());
      expect(find.text(l.planQuestion), findsOneWidget);
      expect(find.text(l.planArchitectLabel), findsOneWidget);
      expect(find.text(l.scopeQuestion), findsNothing);
      expect(find.text(l.roadmapTitle), findsNothing);
      await tapText(t, l.planReadAll);
      expect(routerLocation(t), '/proje/not-defteri/belge');
      expect(openedDocument(t)?.title, l.documentTitlePlan);
      expect(openedDocument(t)?.body, planDoc);
      expect(openedDocument(t)?.stage, TeamStage.plan);
      expect(openedDocument(t)?.agent, 'mimar');
      await h.dispose(t);
    });

    testWidgets('Onayla plan işine onay gönderir', (t) async {
      final h = await open(t, planGateProject());
      expect(find.widgetWithText(FilledButton, l.gateReject), findsOneWidget);
      await tapText(t, l.gateApprove);
      expect(h.team.decideCalls, [('j-plan', true, null)]);
      await h.dispose(t);
    });

    testWidgets('Reddet gerekçe sayfasıyla plan işini reddeder', (t) async {
      final h = await open(t, planGateProject());
      await tapText(t, l.gateReject);
      expect(find.text(l.gateRejectTitle), findsOneWidget);
      await t.enterText(find.byType(TextField), 'Çok fazla iş');
      await t.pumpAndSettle();
      await t.tap(find.widgetWithText(FilledButton, l.gateReject).last);
      await t.pumpAndSettle();
      expect(h.team.decideCalls, [('j-plan', false, 'Çok fazla iş')]);
      await h.dispose(t);
    });

    testWidgets('belgeler kartında mimari belgesi, kapsamın üstünde', (
      t,
    ) async {
      final h = await open(t, planGateProject());
      double y(String s) => t.getTopLeft(find.text(s).first).dy;
      expect(find.text(l.documentPlan), findsOneWidget);
      expect(y(l.documentPlan), lessThan(y(l.documentScope)));
      expect(y(l.documentScope), lessThan(y(l.documentResearch)));
      await h.dispose(t);
    });

    testWidgets('belgesiz plan: bağlantı yok, Onayla çalışır', (t) async {
      final h = await open(t, planGateProject(doc: null));
      expect(t.takeException(), isNull);
      expect(find.text(l.planReadAll), findsNothing);
      await tapText(t, l.gateApprove);
      expect(h.team.decideCalls, [('j-plan', true, null)]);
      await h.dispose(t);
    });
  });

  group('birleştirme kapısı: kalite eşiği', () {
    TeamProject withIssues(List<String> issues) {
      final base = mergeGateProject();
      return project(
        phase: base.phase,
        stage: base.stage,
        gate: base.gate,
        jobs: [
          ...base.jobs.take(base.jobs.length - 1),
          job(
            'j-review',
            TeamStage.review,
            TeamJobStatus.waitingGate,
            result: reviewDoc,
            quality: TeamQuality(passed: false, issues: issues),
          ),
        ],
      );
    }

    testWidgets('eşiği geçemeyen maddeler köprünün metniyle', (t) async {
      final long = List.filled(12, 'Uzun bulgu').join(' ');
      final h = await open(
        t,
        withIssues(['Birim testi eksik.', 'Lint uyarısı: unused_import', long]),
      );
      expect(find.text(l.mergeQuestion), findsOneWidget);
      expect(find.text(l.mergeQualityIssues), findsOneWidget);
      expect(find.text('Birim testi eksik.'), findsOneWidget);
      expect(find.text('Lint uyarısı: unused_import'), findsOneWidget);
      expect(find.text(long), findsOneWidget);
      expect(t.widget<Text>(find.text(long)).maxLines, 2);
      await tapText(t, l.mergeApprove);
      expect(h.team.decideCalls, [('j-review', true, null)]);
      await h.dispose(t);
    });

    testWidgets('madde yoksa kutu yok (D5 aynen)', (t) async {
      final h = await open(t, withIssues(const []));
      expect(find.text(l.mergeQualityIssues), findsNothing);
      expect(find.text(l.mergeBuilt), findsOneWidget);
      await h.dispose(t);
    });
  });

  testWidgets('bağlantı koparsa şerit; olay gelince kalkar', (t) async {
    final h = await open(t, workingProject());
    h.team.emitError(const Unreachable());
    await t.pumpAndSettle();
    expect(find.text(l.feedReconnecting), findsOneWidget);
    h.team.emit(developTool(3, 'Edit: lib/main.dart'));
    await t.pumpAndSettle();
    expect(find.text(l.feedReconnecting), findsNothing);
    expect(find.text(l.activityFileEditNow('main.dart')), findsOneWidget);
    await h.dispose(t);
  });

  testWidgets('yeniden bağlanınca olay gelmese de şerit kalkar', (t) async {
    final h = await open(t, scopeGateProject());
    h.team.emitError(const Unreachable());
    await t.pumpAndSettle();
    expect(find.text(l.feedReconnecting), findsOneWidget);
    h.team.connect();
    await t.pumpAndSettle();
    expect(find.text(l.feedReconnecting), findsNothing);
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

  testWidgets('akıştan 401: kart çıkar, eylem çubuğu kalkar', (t) async {
    final h = await open(t, scopeGateProject());
    h.team.emitError(const Unauthorized());
    await t.pumpAndSettle();
    expect(find.text(l.bridgeUnauthorized), findsOneWidget);
    expect(find.text(l.scopeQuestion), findsNothing);
    expect(find.text(l.gateApprove), findsNothing);
    await h.dispose(t);
  });

  testWidgets('8000 karakterlik fikir ve uzun hata ekranı taşırmaz', (t) async {
    final long = List.filled(400, 'çok uzun satır').join(' ');
    final h = await open(
      t,
      project(
        name: 'Ç' * 80,
        idea: long * 3,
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
      history: [
        event(1, agent: 'x' * 60, type: TeamEventType.error, text: long),
      ],
    );
    expect(t.takeException(), isNull);
    await h.dispose(t);
  });

  testWidgets('metin ölçeği 2.0: D3, D4, D5, D6, D12 ve plan kapısı taşmaz', (
    t,
  ) async {
    t.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    for (final p in [
      workingProject(),
      scopeGateProject(),
      mergeGateProject(),
      failedProject(),
      buildingProject(),
      planGateProject(),
    ]) {
      final h = await open(
        t,
        p,
        history: [developTool(3, 'Write: test/note_list_test.dart')],
      );
      expect(t.takeException(), isNull, reason: p.phase.name);
      await h.dispose(t);
    }
  });
}
