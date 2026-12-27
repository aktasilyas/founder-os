import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:founder_os/domain/team/roadmap.dart';
import 'package:founder_os/domain/team/team_board.dart';
import 'package:founder_os/domain/team/team_errors.dart';
import 'package:founder_os/domain/team/team_event.dart';
import 'package:founder_os/domain/team/team_job.dart';
import 'package:founder_os/domain/team/team_project.dart';
import 'package:founder_os/domain/team/usage.dart';
import 'package:founder_os/l10n/app_localizations.dart';
import 'package:founder_os/presentation/common/format.dart';
import 'package:founder_os/presentation/team/document_screen.dart';
import 'package:founder_os/presentation/team/widgets/documents_card.dart';
import 'package:founder_os/presentation/team/widgets/highlight_feed.dart';
import 'package:founder_os/presentation/team/widgets/now_card.dart';
import 'package:founder_os/presentation/team/widgets/team_strip.dart';
import 'package:founder_os/presentation/theme/app_metrics.dart';
import 'package:go_router/go_router.dart';

import '../../support/app_harness.dart';
import '../../support/pump_app.dart';
import '../../support/router_location.dart';
import '../../support/team_details.dart';
import '../../support/team_projects.dart';
import '../../support/team_usage.dart';

final _now = DateTime.utc(2026, 11, 25, 15, 6);

/// F1-UU2: geliştirmesi düşen proje; varsayılan hâliyle not alır.
TeamProject _developFailed({
  TeamJobStatus status = TeamJobStatus.failed,
  int? featureSeq = 2,
}) => project(
  phase: TeamPhase.failed,
  jobs: [
    _developJob(
      'j-develop',
      status: status,
      featureSeq: featureSeq,
      error: 'Geliştirici değişiklik yapmadı.',
    ),
  ],
);

TeamJob _developJob(
  String id, {
  TeamJobStatus status = TeamJobStatus.queued,
  int? featureSeq = 2,
  String? error,
}) => TeamJob(
  id: id,
  projectId: 'not-defteri',
  stage: TeamStage.develop,
  status: status,
  createdAt: detailBase,
  updatedAt: detailBase,
  error: error,
  featureSeq: featureSeq,
  branch: 'ozellik/02-aaaaaaaa',
);

/// [p]'nin arşivlenmiş hâli.
TeamProject _archived(TeamProject p) => TeamProject(
  id: p.id,
  name: p.name,
  idea: p.idea,
  createdAt: p.createdAt,
  phase: p.phase,
  stage: p.stage,
  gate: p.gate,
  archivedAt: _now,
  roadmap: p.roadmap,
  jobs: p.jobs,
  features: p.features,
  usage: p.usage,
);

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
      // İş 14:58'de başladı, saat 15:06. Süre ayrı metindir (A38).
      final card = find.byType(NowCard);
      expect(
        find.descendant(
          of: card,
          matching: find.text('note_list_test.dart dosyasını yazıyor'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(of: card, matching: find.text('8 dk')),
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

    testWidgets('eylem çubuğu "Düzelt" / "Onayla", altında "Reddet ve durdur"; '
        'fikir görünür', (t) async {
      final h = await open(t, scopeGateProject());
      expect(find.widgetWithText(FilledButton, l.gateRevise), findsOneWidget);
      expect(find.widgetWithText(FilledButton, l.gateApprove), findsOneWidget);
      expect(find.widgetWithText(TextButton, l.gateRejectStop), findsOneWidget);
      expect(find.widgetWithText(FilledButton, l.gateReject), findsNothing);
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

    testWidgets('boş belge: "tamamını oku" yok, ret çalışır', (t) async {
      final h = await open(t, scopeGateProject(doc: null));
      expect(t.takeException(), isNull);
      expect(find.text(l.scopeReadAll), findsNothing);
      expect(find.text(l.documentScope), findsNothing);
      await tapText(t, l.gateRejectStop);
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

    testWidgets('Reddet ve durdur: gerekçe sayfası, boşken pasif, note '
        'gerekçe', (t) async {
      final h = await open(t, scopeGateProject());
      await tapText(t, l.gateRejectStop);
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

    testWidgets('Reddet ve durdur çift dokunuş: tek gerekçe sayfası', (
      t,
    ) async {
      final h = await open(t, scopeGateProject());
      final reject = find.widgetWithText(TextButton, l.gateRejectStop);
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

    testWidgets('komut koşmadan biten doğrulama: "Koşulmadı" ve bulgu, '
        '"Geçti" yok', (t) async {
      const finding = 'Doğrulama koşulmadı.';
      final h = await open(
        t,
        project(
          phase: TeamPhase.awaitingDecision,
          stage: TeamStage.review,
          gate: 'birlestirme',
          jobs: [
            job(
              'j-develop',
              TeamStage.develop,
              TeamJobStatus.done,
              result: developDoc,
            ),
            job(
              'j-verify',
              TeamStage.verify,
              TeamJobStatus.done,
              result:
                  '# Doğrulama\n\n'
                  'Doğrulama komutu tanımlı değil; testler koşulmadı.\n',
            ),
            job(
              'j-review',
              TeamStage.review,
              TeamJobStatus.waitingGate,
              result: reviewDoc,
              quality: const TeamQuality(passed: false, issues: [finding]),
            ),
          ],
        ),
      );
      expect(find.text(l.verifyNotRunTag), findsOneWidget);
      expect(find.textContaining(finding), findsOneWidget);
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

    testWidgets('"Projeyi kaldır" onay ister ve archiveProject çağırır', (
      t,
    ) async {
      final h = await open(t, failedProject());
      final archive = find.byKey(const ValueKey('failed-archive'));
      expect(
        find.descendant(of: archive, matching: find.text(l.projectArchive)),
        findsOneWidget,
      );
      expect(find.text(l.projectStop), findsNothing);
      await t.tap(archive);
      await t.pumpAndSettle();
      expect(find.text(l.projectArchiveBody), findsOneWidget);
      await t.tap(find.text(l.cancel).last);
      await t.pumpAndSettle();
      expect(h.team.archiveCalls, isEmpty);
      await t.tap(archive);
      await t.pumpAndSettle();
      await t.tap(find.byKey(const ValueKey('confirm-sheet-ok')));
      await t.pumpAndSettle();
      expect(h.team.archiveCalls, ['not-defteri']);
      expect(routerLocation(t), '/projeler');
      await h.dispose(t);
    });
  });

  group('MA-2 geliştiriciye geri gönder', () {
    final fix = find.byKey(const ValueKey('retry-fix'));
    final field = find.byKey(const ValueKey('note-sheet-field'));
    final submit = find.byKey(const ValueKey('note-sheet-submit'));
    final rejection = find.byKey(const ValueKey('failure-retry-rejection'));

    Future<void> openSheet(WidgetTester t) async {
      await t.ensureVisible(fix);
      await t.pumpAndSettle();
      await t.tap(fix);
      await t.pumpAndSettle();
      expect(find.text(l.retryFixBody), findsOneWidget);
    }

    Future<void> send(WidgetTester t) async {
      await t.tap(submit);
      await t.pumpAndSettle();
    }

    testWidgets('uygun işte ana düğme "Geliştiriciye geri gönder"', (t) async {
      final h = await open(t, fixableProject());
      expect(fix, findsOneWidget);
      expect(find.text(l.retryFix), findsOneWidget);
      expect(find.text(l.retry), findsNothing);
      expect(find.text(l.projectArchive), findsOneWidget);
      expect(find.text(l.projectStop), findsNothing);
      await h.dispose(t);
    });

    testWidgets('uygun olmayan işlerde "Yeniden dene" kalır', (t) async {
      for (final p in [
        failedProject(),
        fixableProject(fixable: false),
        fixableProject(featureSeq: null),
        fixableProject(status: TeamJobStatus.cancelled),
      ]) {
        final h = await open(t, p);
        expect(fix, findsNothing);
        expect(find.text(l.retry), findsOneWidget);
        await h.dispose(t);
      }
    });

    testWidgets('notsuz gönderim; dönen iş geliştirmede: ileti', (t) async {
      final h = await open(t, fixableProject());
      h.team.retryResult = userFixJob();
      await openSheet(t);
      await send(t);
      expect(h.team.retryCalls, ['j-verify']);
      expect(h.team.retryNotes, [null]);
      expect(find.text(l.retryFixBody), findsNothing);
      expect(find.text(l.retryFixSent), findsOneWidget);
      await h.dispose(t);
    });

    testWidgets('notlu gönderim; eski köprü (doğrulama döner): ileti', (
      t,
    ) async {
      final h = await open(t, fixableProject());
      await openSheet(t);
      await t.enterText(field, '  silme testini düzelt  ');
      await t.pump();
      await send(t);
      expect(h.team.retryNotes, ['silme testini düzelt']);
      expect(find.text(l.retryFixSent), findsNothing);
      expect(find.text(l.retryQueued), findsOneWidget);
      await h.dispose(t);
    });

    Future<void> openDevelopSheet(WidgetTester t) async {
      await t.ensureVisible(fix);
      await t.pumpAndSettle();
      await t.tap(fix);
      await t.pumpAndSettle();
      expect(find.text(l.retryDevelopBody), findsOneWidget);
      expect(find.text(l.retryDevelopHint), findsOneWidget);
      expect(find.text(l.retryFixBody), findsNothing);
      expect(find.textContaining('Doğrulama iki kez düştü'), findsNothing);
    }

    testWidgets('düşen geliştirme: notlu gönderim, "gönderildi"', (t) async {
      final h = await open(t, _developFailed());
      expect(find.text(l.retry), findsNothing);
      h.team.retryResult = userFixJob();
      await openDevelopSheet(t);
      await t.enterText(field, '  düğmeyi ekle  ');
      await t.pump();
      await send(t);
      expect(h.team.retryCalls, ['j-develop']);
      expect(h.team.retryNotes, ['düğmeyi ekle']);
      expect(find.text(l.retryFixSent), findsOneWidget);
      expect(find.text(l.retryQueued), findsNothing);
      await h.dispose(t);
    });

    testWidgets('düşen geliştirme: notsuz ve eski köprüde (neden userFix '
        'değil) "Yeniden sıraya kondu"', (t) async {
      for (final note in ['', 'düğmeyi ekle']) {
        final h = await open(t, _developFailed());
        h.team.retryResult = _developJob('j-again');
        await openDevelopSheet(t);
        await t.enterText(field, note);
        await t.pump();
        await send(t);
        expect(h.team.retryNotes, [note.isEmpty ? null : note]);
        expect(find.text(l.retryFixSent), findsNothing);
        expect(find.text(l.retryQueued), findsOneWidget);
        await h.dispose(t);
      }
    });

    testWidgets('düşen geliştirme: çift dokunuşta tek istek', (t) async {
      final h = await open(t, _developFailed());
      final gate = h.team.actionGate = Completer<void>();
      await openDevelopSheet(t);
      await t.tap(submit);
      await t.tap(submit, warnIfMissed: false);
      await t.pump();
      gate.complete();
      await t.pumpAndSettle();
      expect(h.team.retryCalls, ['j-develop']);
      await h.dispose(t);
    });

    testWidgets('durdurulan ve maddesiz geliştirmede "Yeniden dene"', (
      t,
    ) async {
      for (final p in [
        _developFailed(status: TeamJobStatus.cancelled),
        _developFailed(featureSeq: null),
      ]) {
        final h = await open(t, p);
        expect(fix, findsNothing);
        expect(find.text(l.retry), findsOneWidget);
        await h.dispose(t);
      }
    });

    testWidgets('409: metin sayfada, kapanınca kartta kalır', (t) async {
      const text = 'Proje klasörü bulunamadı ya da git deposu değil.';
      final h = await open(t, fixableProject());
      h.team.actionFailures.add(const Rejected(text));
      await openSheet(t);
      await t.enterText(field, 'not');
      await t.pump();
      await send(t);
      expect(find.byKey(const ValueKey('note-sheet-error')), findsOneWidget);
      await t.tapAt(const Offset(10, 10));
      await t.pumpAndSettle();
      expect(find.text(l.retryFixBody), findsNothing);
      expect(rejection, findsOneWidget);
      expect(find.text(l.retryRejected(text)), findsOneWidget);
      await h.dispose(t);
    });

    testWidgets('"Yeniden dene" 409: kartta metin', (t) async {
      final h = await open(t, failedProject());
      h.team.actionFailures.add(const Rejected('Ret metni.'));
      await tapText(t, l.retry);
      expect(rejection, findsOneWidget);
      expect(find.text(l.retryRejected('Ret metni.')), findsOneWidget);
      await h.dispose(t);
    });

    testWidgets('390 dp: düğme ve ret satırı taşmaz', (t) async {
      final h = await open(t, fixableProject());
      t.view.physicalSize = const Size(780, 1688);
      h.team.actionFailures.add(
        const Rejected(
          'Proje klasörü bulunamadı ya da git deposu değil; '
          'bilgisayardan bakılmalı.',
        ),
      );
      await openSheet(t);
      await send(t);
      await t.tapAt(const Offset(10, 10));
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
      expect(rejection, findsOneWidget);
      expect(fix, findsOneWidget);
      await h.dispose(t);
    });

    // Köprünün yeniden başlarken koşan işe yazdığı hata (JobWorker).
    const restarted = 'Köprü yeniden başladı, koşu yarıda kaldı.';

    testWidgets('yarıda kalan araştırma: ileti ve "Yeniden dene"', (t) async {
      final h = await open(
        t,
        project(
          phase: TeamPhase.failed,
          stage: TeamStage.research,
          jobs: [
            job(
              'j-research',
              TeamStage.research,
              TeamJobStatus.failed,
              error: restarted,
            ),
          ],
        ),
      );
      expect(find.text(restarted), findsOneWidget);
      expect(find.text(l.failureUnknown), findsNothing);
      expect(find.text(l.retry), findsOneWidget);
      expect(fix, findsNothing);
      // Ekran işi kendiliğinden yinelemez.
      expect(h.team.retryCalls, isEmpty);
      await tapText(t, l.retry);
      expect(h.team.retryCalls, ['j-research']);
      await h.dispose(t);
    });

    testWidgets('yarıda kalan maddeli geliştirme: ileti ve notsuz gönderim', (
      t,
    ) async {
      final h = await open(
        t,
        project(
          phase: TeamPhase.failed,
          jobs: [
            _developJob(
              'j-develop',
              status: TeamJobStatus.failed,
              error: restarted,
            ),
          ],
        ),
      );
      expect(find.text(restarted), findsOneWidget);
      expect(find.text(l.failureUnknown), findsNothing);
      expect(fix, findsOneWidget);
      expect(find.text(l.retry), findsNothing);
      expect(h.team.retryCalls, isEmpty);
      await openDevelopSheet(t);
      await send(t);
      expect(h.team.retryCalls, ['j-develop']);
      expect(h.team.retryNotes, [null]);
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
      expect(
        find.text(l.teamPhaseStopped),
        findsNWidgets(2),
      ); // etiket ve sonuç kartı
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

  group('S6 takılı projede yol haritası', () {
    TeamProject stuck() => buildingProject(phase: TeamPhase.failed);

    Future<void> openRoadmap(WidgetTester t) async {
      await tapText(t, l.roadmapAll(5));
      expect(routerLocation(t), '/proje/not-defteri/yol-haritasi');
    }

    testWidgets('hata kartının altında yol haritası; "Tümü (5)" D13\'ü açar', (
      t,
    ) async {
      final h = await open(t, stuck());
      double y(String s) => t.getTopLeft(find.text(s).first).dy;
      // Başlıktaki etiket ve kartta takılan maddenin satırı.
      expect(find.text(l.teamPhaseFailed), findsNWidgets(2));
      expect(find.text(l.retry), findsOneWidget);
      expect(find.text(l.roadmapTitle), findsOneWidget);
      expect(find.text(l.roadmapAll(5)), findsOneWidget);
      expect(
        y('Geliştirici hiçbir değişiklik yapmadı.'),
        lessThan(y(l.roadmapTitle)),
      );
      // R12: kart çizilirken fikir metni gizli.
      expect(find.text(stuck().idea), findsNothing);
      await openRoadmap(t);
      await h.dispose(t);
    });

    testWidgets('D13: "İstek ekle" ve bekleyen işte "Çıkar" istek gönderir', (
      t,
    ) async {
      final h = await open(t, stuck());
      await openRoadmap(t);
      await t.tap(find.byKey(const ValueKey('roadmap-drop-3')));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const ValueKey('confirm-sheet-ok')));
      await t.pumpAndSettle();
      expect(h.team.dropCalls, [('not-defteri', 3)]);
      await t.tap(find.byKey(const ValueKey('roadmap-add-request')));
      await t.pumpAndSettle();
      await t.enterText(
        find.byKey(const ValueKey('note-sheet-field')),
        'Arama ekle',
      );
      await t.pumpAndSettle();
      await t.tap(find.byKey(const ValueKey('note-sheet-submit')));
      await t.pumpAndSettle();
      expect(h.team.addRequestCalls, [
        ('not-defteri', 'Arama ekle', null, null),
      ]);
      await h.dispose(t);
    });

    testWidgets('yol haritasız (K4) takılı projede kart yok', (t) async {
      final h = await open(t, failedProject());
      expect(find.text(l.roadmapTitle), findsNothing);
      expect(find.byKey(const ValueKey('roadmap-all')), findsNothing);
      await h.dispose(t);
    });

    testWidgets('durdurulmuş projede kart yok', (t) async {
      final h = await open(t, buildingProject(phase: TeamPhase.stopped));
      expect(
        find.text(l.teamPhaseStopped),
        findsNWidgets(2),
      ); // etiket ve sonuç kartı
      expect(find.text(l.roadmapTitle), findsNothing);
      await h.dispose(t);
    });

    testWidgets('birleşmiş projede kart var, D13 açılır', (t) async {
      final h = await open(
        t,
        buildingProject(
          active: 0,
          phase: TeamPhase.merged,
          stage: TeamStage.merge,
        ),
      );
      expect(find.text(l.teamPhaseMerged), findsOneWidget);
      expect(find.text(l.roadmapTitle), findsOneWidget);
      await openRoadmap(t);
      await h.dispose(t);
    });

    testWidgets('kapıda eskisi gibi: karar kartı var, yol haritası kartı yok', (
      t,
    ) async {
      final b = buildingProject();
      final g = mergeGateProject();
      final h = await open(
        t,
        project(
          phase: g.phase,
          stage: g.stage,
          gate: g.gate,
          jobs: g.jobs,
          features: b.features,
          roadmap: b.roadmap,
        ),
      );
      expect(find.text(l.mergeQuestion), findsOneWidget);
      expect(find.text(l.roadmapTitle), findsNothing);
      await h.dispose(t);
    });

    testWidgets(
      "\"Şu an\": 59 saniyede \"1 dk'dan az\", 60 saniyede \"1 dk\"",
      (t) async {
        for (final (seconds, text) in [(59, "1 dk'dan az"), (60, '1 dk')]) {
          final p = workingProject();
          final h = AppHarness(detailBase.add(Duration(seconds: seconds)));
          h.team
            ..projects = [summary(p.id, name: p.name)]
            ..details[p.id] = p;
          await h.pump(t);
          await t.tap(find.text(l.navProjects));
          await t.pumpAndSettle();
          await t.tap(find.text(p.name));
          await t.pumpAndSettle();
          expect(
            t
                .widget<Text>(find.byKey(const ValueKey('now-card-duration')))
                .data,
            text,
          );
          await h.dispose(t);
        }
      },
    );

    testWidgets('metin ölçeği 2.0 ve 320 dp: takılı proje taşmaz', (t) async {
      t.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
      final h = await open(t, stuck());
      expect(t.takeException(), isNull);
      t.view.physicalSize = const Size(640, 1688);
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
      await t.scrollUntilVisible(find.text(l.roadmapTitle), 100);
      expect(t.takeException(), isNull);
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
      expect(find.widgetWithText(FilledButton, l.gateRevise), findsOneWidget);
      expect(find.widgetWithText(TextButton, l.projectStop), findsOneWidget);
      await tapText(t, l.gateApprove);
      expect(h.team.decideCalls, [('j-plan', true, null)]);
      await h.dispose(t);
    });

    testWidgets('Projeyi durdur gerekçe sayfasıyla plan işini reddeder', (
      t,
    ) async {
      final h = await open(t, planGateProject());
      await tapText(t, l.projectStop);
      // Sayfanın başlığı da "Projeyi durdur"; gövde sayfanın açıldığını söyler.
      expect(find.text(l.gateRejectBody), findsOneWidget);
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
    // "Şu an" kartında ve akışta (şimdiki zamanla) görünür.
    expect(find.text(l.activityFileEditNow('main.dart')), findsNWidgets(2));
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

  group('S2 kapılarda Düzelt', () {
    /// Maddeli birleştirme kapısı (K5): inceleme işi 2. maddeye bağlı.
    TeamProject featureMergeGate() => project(
      phase: TeamPhase.awaitingDecision,
      stage: TeamStage.review,
      gate: 'birlestirme',
      jobs: [
        job('j-plan', TeamStage.plan, TeamJobStatus.approved),
        job('j-develop', TeamStage.develop, TeamJobStatus.done, featureSeq: 2),
        job(
          'j-review',
          TeamStage.review,
          TeamJobStatus.waitingGate,
          result: reviewDoc,
          featureSeq: 2,
        ),
      ],
    );

    Finder filled(String text) => find.widgetWithText(FilledButton, text);
    Finder textButton(String text) => find.widgetWithText(TextButton, text);
    final field = find.byKey(const ValueKey('note-sheet-field'));
    final submit = find.byKey(const ValueKey('note-sheet-submit'));

    testWidgets('dört kapı satırı tabloya uyar', (t) async {
      for (final (p, secondary, primary, link) in [
        (scopeGateProject(), l.gateRevise, l.gateApprove, l.gateRejectStop),
        (planGateProject(), l.gateRevise, l.gateApprove, l.projectStop),
        (featureMergeGate(), l.gateRevise, l.mergeApprove, l.projectStop),
        (mergeGateProject(), l.gateReject, l.mergeApprove, null),
      ]) {
        final h = await open(t, p);
        expect(filled(secondary), findsOneWidget, reason: p.gate);
        expect(filled(primary), findsOneWidget, reason: p.gate);
        if (link == null) {
          expect(textButton(l.projectStop), findsNothing);
          expect(textButton(l.gateRejectStop), findsNothing);
          expect(filled(l.gateRevise), findsNothing);
        } else {
          expect(textButton(link), findsOneWidget, reason: p.gate);
        }
        await h.dispose(t);
      }
    });

    testWidgets('Düzelt: plan sayfası, revise plan işine notla gider; '
        'başarıda kapı kartı ve çubuk kalkar', (t) async {
      final h = await open(t, planGateProject());
      await tapText(t, l.gateRevise);
      expect(find.text(l.reviseTitlePlan), findsOneWidget);
      expect(find.text(l.reviseBodyPlan), findsOneWidget);
      expect(find.text(l.reviseHintPlan), findsOneWidget);
      await t.enterText(field, 'CSV dışa aktarmayı çıkar.');
      await t.pumpAndSettle();
      h.team.details['not-defteri'] = project(
        stage: TeamStage.plan,
        jobs: [
          ...planGateProject().jobs.take(2),
          job('j-plan', TeamStage.plan, TeamJobStatus.revised),
          job('j-plan-2', TeamStage.plan, TeamJobStatus.running),
        ],
      );
      await t.tap(submit);
      await t.pumpAndSettle();
      expect(h.team.reviseCalls, [('j-plan', 'CSV dışa aktarmayı çıkar.')]);
      expect(field, findsNothing);
      expect(find.text(l.planQuestion), findsNothing);
      expect(filled(l.gateRevise), findsNothing);
      expect(filled(l.gateApprove), findsNothing);
      await h.dispose(t);
    });

    testWidgets('Düzelt başlık ve ipucu kapıya göre', (t) async {
      for (final (p, title, hint) in [
        (scopeGateProject(), l.reviseTitleScope, l.reviseHintScope),
        (featureMergeGate(), l.reviseTitleMerge, l.reviseHintMerge),
      ]) {
        final h = await open(t, p);
        await tapText(t, l.gateRevise);
        expect(find.text(title), findsOneWidget);
        expect(find.text(hint), findsOneWidget);
        expect(filled(l.reviseSubmit), findsOneWidget);
        await t.enterText(field, 'x');
        await t.pumpAndSettle();
        await t.tap(submit);
        await t.pumpAndSettle();
        expect(h.team.reviseCalls.single.$1, p.jobs.last.id);
        await h.dispose(t);
      }
    });

    testWidgets('Düzelt 409: köprünün metni sayfada, not korunur', (t) async {
      final h = await open(t, featureMergeGate());
      h.team.actionFailures.add(
        const Rejected('Bu kapıda düzeltme istenemez.'),
      );
      await tapText(t, l.gateRevise);
      await t.enterText(field, 'Başlığı düzelt');
      await t.pumpAndSettle();
      await t.tap(submit);
      await t.pumpAndSettle();
      expect(find.text('Bu kapıda düzeltme istenemez.'), findsOneWidget);
      expect(find.text('Başlığı düzelt'), findsOneWidget);
      expect(h.team.reviseCalls, hasLength(1));
      await h.dispose(t);
    });

    testWidgets('akışta "Düzeltme istedin · <not>"', (t) async {
      final h = await open(
        t,
        project(
          stage: TeamStage.plan,
          jobs: [
            ...planGateProject().jobs.take(2),
            job('j-plan', TeamStage.plan, TeamJobStatus.revised),
            job('j-plan-2', TeamStage.plan, TeamJobStatus.running),
          ],
        ),
        history: [
          event(
            7,
            jobId: 'j-plan',
            agent: 'kullanici',
            type: TeamEventType.status,
            stage: TeamStage.plan,
            text: 'Düzeltme istendi: CSV çıkar\nayrıntı',
          ),
        ],
      );
      expect(find.text('Düzeltme istedin · CSV çıkar'), findsOneWidget);
      expect(find.textContaining('Düzeltme istendi'), findsNothing);
      await h.dispose(t);
    });

    testWidgets('çubuk 320 dp ve metin ölçeği 2.0 iken taşmaz', (t) async {
      final h = AppHarness(_now);
      final p = planGateProject();
      h.team
        ..projects = [summary(p.id, name: p.name)]
        ..details[p.id] = p;
      await h.pump(t);
      t.view.physicalSize = const Size(640, 1688);
      t.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
      await t.pumpAndSettle();
      await t.tap(find.text(l.navProjects));
      await t.pumpAndSettle();
      await t.tap(find.text(p.name));
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
      expect(filled(l.gateRevise), findsOneWidget);
      expect(
        t.getSize(textButton(l.projectStop)).height,
        greaterThanOrEqualTo(AppSpacing.minTouch),
      );
      await h.dispose(t);
    });
  });

  group('S2 A38', () {
    final duration = find.byKey(const ValueKey('now-card-duration'));

    testWidgets('uzun etkinlikte süre metni görünür', (t) async {
      final long = 'Bash: ${List.filled(30, 'uzun komut').join(' ')}';
      final h = await open(
        t,
        workingProject(),
        history: [developTool(3, long)],
      );
      expect(t.widget<Text>(duration).data, '8 dk');
      final rect = t.getRect(duration);
      expect(rect.width, greaterThan(0));
      expect(t.takeException(), isNull);
      await h.dispose(t);
    });

    testWidgets('saat ilerleyince olay gelmeden süre değişir', (t) async {
      final h = await open(
        t,
        workingProject(),
        history: [developTool(3, 'Write: test/note_list_test.dart')],
      );
      expect(t.widget<Text>(duration).data, '8 dk');
      h.clock.advance(const Duration(minutes: 3));
      await t.pump(const Duration(minutes: 1));
      expect(t.widget<Text>(duration).data, '11 dk');
      await h.dispose(t);
    });

    testWidgets('ekran kapanınca zamanlayıcı kalmaz', (t) async {
      final h = await open(t, workingProject());
      expect(duration, findsOneWidget);
      await t.tap(find.byTooltip(l.back));
      await t.pumpAndSettle();
      expect(duration, findsNothing);
      // Bekleyen zamanlayıcı kalsaydı test çerçevesi burada düşerdi.
      await t.pump(const Duration(minutes: 2));
      await h.dispose(t);
    });

    testWidgets('akış bağlanmadan "Henüz olay yok" yerine bağlanma metni', (
      t,
    ) async {
      final h = await open(t, workingProject());
      expect(find.text(l.feedConnecting), findsOneWidget);
      expect(find.text(l.feedEmpty), findsNothing);
      h.team.connect();
      await t.pumpAndSettle();
      expect(find.text(l.feedConnecting), findsNothing);
      expect(find.text(l.feedEmpty), findsOneWidget);
      await h.dispose(t);
    });

    testWidgets('koşan iş yokken bağlanma metni çıkmaz', (t) async {
      final h = await open(t, project(phase: TeamPhase.stopped));
      expect(find.text(l.feedConnecting), findsNothing);
      await h.dispose(t);
    });
  });

  group('R1', () {
    final field = find.byKey(const ValueKey('note-sheet-field'));
    final submit = find.byKey(const ValueKey('note-sheet-submit'));

    testWidgets('kapı kalktıysa Düzelt gönderilmez; sayfa açık, ileti var', (
      t,
    ) async {
      final h = await open(t, planGateProject());
      await tapText(t, l.gateRevise);
      await t.enterText(field, 'CSV çıkar');
      await t.pumpAndSettle();
      // Sayfa açıkken kapı başka yerde kapandı: proje yeniden okunur.
      h.team.details['not-defteri'] = workingProject();
      h.team.emit(event(40, type: TeamEventType.gate));
      await t.pumpAndSettle();
      await t.tap(submit);
      await t.pumpAndSettle();
      expect(h.team.reviseCalls, isEmpty);
      expect(field, findsOneWidget);
      expect(find.text('CSV çıkar'), findsOneWidget);
      expect(find.text(l.actionNotSent), findsOneWidget);
      await h.dispose(t);
    });
  });

  group('BİTİŞ-1 sonuç kartı', () {
    final card = find.byKey(const ValueKey('result-card'));
    final addRequest = find.byKey(const ValueKey('result-add-request'));
    Finder inCard(String text) =>
        find.descendant(of: card, matching: find.text(text));

    TeamProject mergedWithRoadmap() => buildingProject(
      active: 0,
      phase: TeamPhase.merged,
      stage: TeamStage.merge,
    );

    TeamProject stoppedAt(
      TeamStage stage, {
      String? note,
      TeamJobStatus status = TeamJobStatus.rejected,
    }) => project(
      phase: TeamPhase.stopped,
      stage: stage,
      jobs: [
        job('j-research', TeamStage.research, TeamJobStatus.done),
        job('j-last', stage, status, decisionNote: note),
      ],
    );

    testWidgets('birleşmiş: "Geliştirme tamamlandı", proje kimliği; ürün '
        'hazır iddiası yok', (t) async {
      final h = await open(t, mergedWithRoadmap());
      expect(card, findsOneWidget);
      expect(inCard(l.resultMergedTitle), findsOneWidget);
      expect(inCard(l.resultMergedBody('not-defteri')), findsOneWidget);
      expect(find.textContaining('Ürün hazır'), findsNothing);
      expect(find.textContaining('bütün işler'), findsNothing);
      // Kart yol haritası kartının üstünde.
      expect(
        t.getTopLeft(card).dy,
        lessThan(t.getTopLeft(find.text(l.roadmapTitle)).dy),
      );
      await h.dispose(t);
    });

    testWidgets(
      'birleşmiş ve istek eklenebilir: "İstek ekle" yol haritasını açar',
      (t) async {
        final h = await open(t, mergedWithRoadmap());
        expect(
          find.descendant(
            of: addRequest,
            matching: find.text(l.resultAddRequest),
          ),
          findsOneWidget,
        );
        await t.ensureVisible(addRequest);
        await t.pumpAndSettle();
        await t.tap(addRequest);
        await t.pumpAndSettle();
        expect(routerLocation(t), '/proje/not-defteri/yol-haritasi');
        await h.dispose(t);
      },
    );

    testWidgets('birleşmiş, yol haritasız (K4): kart var, düğme yok', (
      t,
    ) async {
      final h = await open(
        t,
        project(
          phase: TeamPhase.merged,
          stage: TeamStage.merge,
          jobs: [job('j-merge', TeamStage.merge, TeamJobStatus.done)],
        ),
      );
      expect(inCard(l.resultMergedTitle), findsOneWidget);
      expect(addRequest, findsNothing);
      await h.dispose(t);
    });

    /// İki maddeli proje; maddelerin doğrulama sonuçları [results].
    TeamProject verified(TeamPhase phase, List<String> results) => project(
      phase: phase,
      stage: TeamStage.merge,
      features: [
        for (var seq = 1; seq <= results.length; seq++)
          TeamFeature(
            seq: seq,
            kind: TeamFeatureKind.feature,
            title: 'Madde $seq',
            state: TeamFeatureState.merged,
          ),
      ],
      jobs: [
        for (final (i, result) in results.indexed)
          job(
            'j-verify-${i + 1}',
            TeamStage.verify,
            TeamJobStatus.done,
            featureSeq: i + 1,
            result: result,
          ),
      ],
    );
    const notRun =
        '# Doğrulama\n\n'
        'Doğrulama komutu tanımlı değil; testler koşulmadı.\n';
    const passed = '# Doğrulama\n\nSonuç: geçti.\n';
    final untested = find.textContaining('Testleri koşulmadan');

    testWidgets('birleşmiş: testleri koşulmadan birleşen iş sayısı proje '
        'klasörünün altında', (t) async {
      for (final (results, count) in [
        ([notRun, passed], 1),
        ([notRun, notRun], 2),
      ]) {
        final h = await open(t, verified(TeamPhase.merged, results));
        final body = inCard(l.resultMergedBody('not-defteri'));
        final line = inCard('Testleri koşulmadan birleşen iş: $count.');
        expect(inCard(l.resultMergedTitle), findsOneWidget);
        expect(body, findsOneWidget);
        expect(line, findsOneWidget);
        expect(t.getTopLeft(line).dy, greaterThan(t.getTopLeft(body).dy));
        await h.dispose(t);
      }
    });

    testWidgets('bütün doğrulamalar geçmiş ya da proje durdurulmuşsa sayı '
        'satırı yok', (t) async {
      for (final p in [
        verified(TeamPhase.merged, [passed, passed]),
        verified(TeamPhase.stopped, [notRun, notRun]),
      ]) {
        final h = await open(t, p);
        expect(card, findsOneWidget, reason: p.phase.name);
        expect(untested, findsNothing, reason: p.phase.name);
        await h.dispose(t);
      }
    });

    testWidgets('durdurulmuş: kapıya göre metin, not ve yönlendirme', (
      t,
    ) async {
      for (final (stage, text) in [
        (TeamStage.scope, l.resultStoppedAtScope),
        (TeamStage.plan, l.resultStoppedAtPlan),
        (TeamStage.review, l.resultStoppedAtMerge),
      ]) {
        final h = await open(t, stoppedAt(stage, note: 'Pazar çok küçük.'));
        expect(inCard(l.teamPhaseStopped), findsOneWidget, reason: '$stage');
        expect(inCard(text), findsOneWidget, reason: '$stage');
        expect(
          inCard(l.resultStoppedNote('Pazar çok küçük.')),
          findsOneWidget,
          reason: '$stage',
        );
        expect(inCard(l.resultStoppedNext), findsOneWidget);
        expect(addRequest, findsNothing);
        expect(find.text(l.retry), findsNothing);
        await h.dispose(t);
      }
    });

    testWidgets('durdurulmuş: not boş ya da yalnız boşluksa satır yok; ret '
        'yoksa genel metin', (t) async {
      var h = await open(t, stoppedAt(TeamStage.scope, note: '   '));
      expect(inCard(l.resultStoppedAtScope), findsOneWidget);
      expect(find.textContaining('Notun:'), findsNothing);
      await h.dispose(t);
      h = await open(
        t,
        stoppedAt(TeamStage.develop, status: TeamJobStatus.cancelled),
      );
      expect(inCard(l.resultStoppedGeneric), findsOneWidget);
      expect(find.textContaining('Notun:'), findsNothing);
      await h.dispose(t);
    });

    testWidgets('not markdown olarak işlenmez, düz metin kalır', (t) async {
      const note = '**Kalın** _değil_ [bağ](x)';
      final h = await open(t, stoppedAt(TeamStage.plan, note: note));
      expect(inCard(l.resultStoppedNote(note)), findsOneWidget);
      await h.dispose(t);
    });

    testWidgets('çalışan, kapıda ve başarısız projede kart yok', (t) async {
      for (final p in [
        workingProject(),
        scopeGateProject(),
        planGateProject(),
        mergeGateProject(),
        failedProject(),
      ]) {
        final h = await open(t, p);
        expect(card, findsNothing, reason: p.phase.name);
        await h.dispose(t);
      }
    });

    testWidgets('390 dp ve metin ölçeği 2.0: kart taşmaz', (t) async {
      for (final p in [
        mergedWithRoadmap(),
        stoppedAt(TeamStage.review, note: 'Uzun bir ret notu: ' * 20),
      ]) {
        final h = await open(t, p);
        t.view.physicalSize = const Size(780, 1688);
        t.platformDispatcher.textScaleFactorTestValue = 2;
        await t.pumpAndSettle();
        expect(t.takeException(), isNull, reason: p.phase.name);
        expect(card, findsOneWidget);
        t.platformDispatcher.clearTextScaleFactorTestValue();
        await h.dispose(t);
      }
    });
  });

  group('arşivli proje salt okunur', () {
    final menu = find.byTooltip(l.projectMenu);

    void expectNoWrites(AppHarness h) {
      expect(h.team.decideCalls, isEmpty);
      expect(h.team.reviseCalls, isEmpty);
      expect(h.team.retryCalls, isEmpty);
      expect(h.team.cancelCalls, isEmpty);
      expect(h.team.archiveCalls, isEmpty);
      expect(h.team.dropCalls, isEmpty);
      expect(h.team.addRequestCalls, isEmpty);
    }

    void expectNoActions(String reason) {
      for (final text in [
        l.gateApprove,
        l.mergeApprove,
        l.gateRevise,
        l.gateReject,
        l.gateRejectStop,
        l.projectStop,
        l.retry,
        l.retryFix,
        l.projectArchive,
        l.projectCancelJob,
        l.resultAddRequest,
      ]) {
        expect(find.text(text), findsNothing, reason: '$reason: $text');
      }
    }

    testWidgets('biten: sonuç kartı, yol haritası, belge ve akış; '
        '"İstek ekle" yok', (t) async {
      final h = await open(
        t,
        _archived(
          buildingProject(
            active: 0,
            phase: TeamPhase.merged,
            stage: TeamStage.merge,
          ),
        ),
      );
      expect(find.text(l.resultMergedTitle), findsOneWidget);
      expect(find.text(l.roadmapTitle), findsOneWidget);
      expect(find.text(l.feedTitle, skipOffstage: false), findsOneWidget);
      expectNoActions('merged');
      await tapText(t, l.documentScope);
      expect(openedDocument(t)?.body, scopeDoc);
      expectNoWrites(h);
      await h.dispose(t);
    });

    testWidgets('durdurulan: ret nedeni, belge ve akış', (t) async {
      final h = await open(
        t,
        _archived(
          project(
            phase: TeamPhase.stopped,
            stage: TeamStage.scope,
            jobs: [
              job(
                'j-research',
                TeamStage.research,
                TeamJobStatus.done,
                result: '# A',
              ),
              job(
                'j-scope',
                TeamStage.scope,
                TeamJobStatus.rejected,
                decisionNote: 'Pazar çok küçük.',
              ),
            ],
          ),
        ),
      );
      expect(find.text(l.resultStoppedAtScope), findsOneWidget);
      expect(
        find.text(l.resultStoppedNote('Pazar çok küçük.')),
        findsOneWidget,
      );
      expect(find.text(l.feedTitle, skipOffstage: false), findsOneWidget);
      expectNoActions('stopped');
      await tapText(t, l.documentResearch);
      expect(openedDocument(t)?.body, '# A');
      expectNoWrites(h);
      await h.dispose(t);
    });

    testWidgets('kapıda: karar özeti ve belgeler kalır, karar düğmesi yok', (
      t,
    ) async {
      for (final (p, question) in [
        (scopeGateProject(), l.scopeQuestion),
        (planGateProject(), l.planQuestion),
        (mergeGateProject(), l.mergeQuestion),
      ]) {
        final h = await open(t, _archived(p));
        expect(find.text(question), findsOneWidget);
        expect(find.byType(DocumentsCard, skipOffstage: false), findsOneWidget);
        expectNoActions(question);
        expect(menu, findsNothing);
        expectNoWrites(h);
        await h.dispose(t);
      }
    });

    testWidgets('takılmış: hata kartı ve akış kalır, yeniden deneme yok', (
      t,
    ) async {
      for (final p in [failedProject(), fixableProject(), _developFailed()]) {
        final h = await open(t, _archived(p));
        expect(find.text(l.failureSeeDetails), findsOneWidget);
        expect(find.text(l.feedTitle, skipOffstage: false), findsOneWidget);
        expectNoActions(p.stage.name);
        expectNoWrites(h);
        await h.dispose(t);
      }
    });

    testWidgets('menüde yalnız harcama; süren işte de iptal yok', (t) async {
      for (final phase in [TeamPhase.failed, TeamPhase.working]) {
        final h = await open(t, _archived(faturaUsageProject(phase: phase)));
        await t.tap(menu);
        await t.pumpAndSettle();
        expect(
          find.byWidgetPredicate((w) => w is PopupMenuItem),
          findsOneWidget,
        );
        expectNoActions(phase.name);
        await t.tap(find.text(l.projectUsage));
        await t.pumpAndSettle();
        expect(routerLocation(t), '/proje/fatura-takibi/harcama');
        expectNoWrites(h);
        await h.dispose(t);
      }
    });

    testWidgets('harcama bilgisi yoksa menü düğmesi yok; arşivli olmayanda '
        'bugünkü gibi', (t) async {
      var h = await open(t, _archived(failedProject()));
      expect(menu, findsNothing);
      await h.dispose(t);
      h = await open(t, failedProject());
      expect(menu, findsOneWidget);
      await t.tap(menu);
      await t.pumpAndSettle();
      expect(find.byWidgetPredicate((w) => w is PopupMenuItem), findsOneWidget);
      expect(find.text(l.projectArchive), findsNWidgets(2));
      await h.dispose(t);
    });
  });
}
