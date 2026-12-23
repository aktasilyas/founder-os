import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:founder_os/domain/team/team_errors.dart';
import 'package:founder_os/domain/team/team_event.dart';
import 'package:founder_os/domain/team/team_job.dart';
import 'package:founder_os/domain/team/team_project.dart';
import 'package:founder_os/domain/team/usage.dart';
import 'package:founder_os/l10n/app_localizations.dart';
import 'package:founder_os/presentation/team/widgets/stage_segments.dart';
import 'package:founder_os/presentation/today/today_screen.dart';
import 'package:founder_os/presentation/today/widgets/office_layout.dart';
import 'package:founder_os/presentation/today/widgets/office_scene.dart';
import 'package:founder_os/presentation/today/widgets/pending_decision_card.dart';

import '../../support/app_harness.dart';
import '../../support/router_location.dart';
import '../../support/team_details.dart';
import '../../support/team_projects.dart';

final _now = DateTime.utc(2026, 11, 25, 15, 10);

void main() {
  final l = lookupAppLocalizations(const Locale('tr'));

  TeamProject notDefteri({TeamJobStatus develop = TeamJobStatus.running}) =>
      project(
        jobs: [
          job('j-research', TeamStage.research, TeamJobStatus.done),
          job('j-scope', TeamStage.scope, TeamJobStatus.approved),
          job('j-develop', TeamStage.develop, develop),
        ],
      );

  TeamProject fatura({String doc = scopeDoc}) => project(
    id: 'fatura-takibi',
    name: 'Fatura Takibi',
    phase: TeamPhase.awaitingDecision,
    stage: TeamStage.scope,
    gate: 'kapsam',
    jobs: [
      job('f-research', TeamStage.research, TeamJobStatus.done),
      job(
        'f-scope',
        TeamStage.scope,
        TeamJobStatus.waitingGate,
        result: doc,
        at: _now.subtract(const Duration(minutes: 3)),
      ),
    ],
  );

  TeamProjectSummary notSummary() =>
      summary('not-defteri', name: 'Not Defteri');
  TeamProjectSummary faturaSummary() => summary(
    'fatura-takibi',
    name: 'Fatura Takibi',
    phase: TeamPhase.awaitingDecision,
    stage: TeamStage.scope,
    gate: 'kapsam',
    lastEventAt: _now.subtract(const Duration(minutes: 3)),
  );

  final developing = event(
    11,
    jobId: 'j-develop',
    agent: 'gelistirici',
    stage: TeamStage.develop,
    text: 'Bash: flutter test',
  );

  Future<AppHarness> open(
    WidgetTester t, {
    List<TeamProjectSummary> projects = const [],
    List<TeamProject> details = const [],
    List<TeamEvent> history = const [],
    TeamFailure? failure,
    int? limit = 2,
    bool disableAnimations = true,
  }) async {
    if (disableAnimations) {
      t.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(t.platformDispatcher.clearAccessibilityFeaturesTestValue);
    }
    final h = AppHarness(_now);
    h.team
      ..projects = projects
      ..listFailure = failure
      ..activeLimit = limit
      ..history.addAll(history);
    for (final p in details) {
      h.team.details[p.id] = p;
    }
    await h.pump(t);
    await t.tap(find.text(l.navToday).last);
    await t.pumpAndSettle();
    return h;
  }

  final location = routerLocation;

  Finder officeCard() => find.byKey(const ValueKey('office-card'));

  testWidgets('başlık: tarih, Bugün ve Aktif n/2', (t) async {
    final h = await open(
      t,
      projects: [faturaSummary(), notSummary()],
      details: [fatura(), notDefteri()],
    );
    expect(find.byType(TodayScreen), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(TodayScreen),
        matching: find.text(l.todayTitle),
      ),
      findsOneWidget,
    );
    expect(find.text(l.projectsActive(2, 2)), findsOneWidget);
    await h.dispose(t);
  });

  testWidgets('ajan çalışıyor: durum satırı, alt yazı ve balon', (t) async {
    final h = await open(
      t,
      projects: [notSummary()],
      details: [notDefteri()],
      history: [developing],
    );
    expect(find.byType(OfficeScene), findsOneWidget);
    expect(find.text(l.nowWorking(l.teamAgentDeveloper)), findsOneWidget);
    expect(
      find.text(l.teamDotPair('Not Defteri', 'testleri çalıştırıyor')),
      findsOneWidget,
    );
    expect(find.text(l.activityTestsRunNow), findsOneWidget);
    await h.dispose(t);
  });

  testWidgets('köprü çalışıyor (doğrulama)', (t) async {
    final verifying = project(
      stage: TeamStage.verify,
      jobs: [
        job('j-develop', TeamStage.develop, TeamJobStatus.done),
        job('j-verify', TeamStage.verify, TeamJobStatus.running),
      ],
    );
    final h = await open(
      t,
      projects: [notSummary()],
      details: [verifying],
      history: [
        event(
          20,
          jobId: 'j-verify',
          agent: 'kopru',
          stage: TeamStage.verify,
          text: 'Bash: flutter test',
        ),
      ],
    );
    expect(find.text(l.nowWorking(l.teamAgentBridge)), findsOneWidget);
    expect(
      find.text(l.teamDotPair('Not Defteri', 'testleri çalıştırıyor')),
      findsOneWidget,
    );
    await h.dispose(t);
  });

  testWidgets('doğrulama olaysız koşarken alt yazıda aşamanın adı', (t) async {
    final verifying = project(
      stage: TeamStage.verify,
      jobs: [
        job('j-develop', TeamStage.develop, TeamJobStatus.done),
        job('j-verify', TeamStage.verify, TeamJobStatus.running),
      ],
    );
    final h = await open(t, projects: [notSummary()], details: [verifying]);
    expect(find.text(l.nowWorking(l.teamAgentBridge)), findsOneWidget);
    expect(
      find.text(l.teamDotPair('Not Defteri', l.teamStageVerify)),
      findsOneWidget,
    );
    await h.dispose(t);
  });

  testWidgets('ajanın henüz olayı yokken alt yazıda aşamanın adı', (t) async {
    final h = await open(t, projects: [notSummary()], details: [notDefteri()]);
    expect(find.text(l.nowWorking(l.teamAgentDeveloper)), findsOneWidget);
    expect(
      find.text(l.teamDotPair('Not Defteri', l.teamStageDevelop)),
      findsOneWidget,
    );
    await h.dispose(t);
  });

  testWidgets('karar bekleniyor: durum satırı, balon ve Senden beklenen', (
    t,
  ) async {
    final h = await open(t, projects: [faturaSummary()], details: [fatura()]);
    expect(find.text(l.officeAwaiting(l.teamAgentChief)), findsOneWidget);
    expect(
      find.text(l.teamDotPair('Fatura Takibi', l.teamPhaseGateScope)),
      findsOneWidget,
    );
    expect(find.text(l.officeWaitingBubble), findsOneWidget);
    expect(find.text(l.todayPendingTitle), findsOneWidget);
    // Cümle ve göreli zaman ayrı satırlardır (A38 madde 4).
    expect(
      find.text(l.pendingScopeRecommends(l.recommendationWordGo)),
      findsOneWidget,
    );
    expect(find.text(l.teamAgoMinutes(3)), findsOneWidget);
    expect(
      find.textContaining('${l.recommendationWordGo}” öneriyor. '),
      findsNothing,
    );
    expect(find.text(l.todayDecide), findsOneWidget);
    // Karar bekleyen proje aktif proje kartlarında yok.
    expect(find.byType(StageSegments), findsNothing);

    await t.tap(find.text(l.todayDecide));
    await t.pumpAndSettle();
    expect(location(t), '/proje/fatura-takibi');
    await h.dispose(t);
  });

  testWidgets('öneri okunamazsa cümlenin ikinci yarısı düşer', (t) async {
    final h = await open(
      t,
      projects: [faturaSummary()],
      details: [fatura(doc: 'Kapsam taslağı.')],
    );
    expect(find.text(l.pendingScopeWritten), findsOneWidget);
    expect(find.text(l.teamAgoMinutes(3)), findsOneWidget);
    await h.dispose(t);
  });

  testWidgets('birleştirme kapısı: inceleyici cümlesi ve hüküm', (t) async {
    final merge = mergeGateProject();
    final h = await open(
      t,
      projects: [
        summary(
          merge.id,
          name: merge.name,
          phase: TeamPhase.awaitingDecision,
          stage: TeamStage.review,
          gate: 'birlestirme',
        ),
      ],
      details: [merge],
    );
    expect(find.text(l.officeAwaiting(l.teamAgentReviewer)), findsOneWidget);
    expect(
      find.textContaining(l.pendingReviewRecommends(l.verdictWordMergeable)),
      findsOneWidget,
    );
    await h.dispose(t);
  });

  TeamProjectSummary planSummary({String? gate = 'plan'}) => summary(
    'not-defteri',
    name: 'Not Defteri',
    phase: TeamPhase.awaitingDecision,
    stage: TeamStage.plan,
    gate: gate,
    lastEventAt: _now.subtract(const Duration(minutes: 3)),
  );

  testWidgets('plan kapısı: mimar başlığı, Plan kararı ve plan cümlesi', (
    t,
  ) async {
    final h = await open(
      t,
      projects: [planSummary()],
      details: [planGateProject()],
    );
    expect(find.text(l.officeAwaiting(l.teamAgentArchitect)), findsOneWidget);
    expect(
      find.text(l.teamDotPair('Not Defteri', l.teamPhaseGatePlan)),
      findsOneWidget,
    );
    expect(
      find.text(l.teamDotPair(l.teamAgentArchitect, l.activityPlanFinished)),
      findsOneWidget,
    );
    // Kapsam metinleri plan kapısında görünmez.
    expect(find.textContaining(l.pendingScopeWritten), findsNothing);
    expect(find.textContaining(l.teamPhaseGateScope), findsNothing);
    expect(
      find.textContaining(l.pendingScopeRecommends(l.recommendationWordGo)),
      findsNothing,
    );
    // Ofis dört masalı kalır; mimarın masası yok, bekleyen balonu da yok.
    expect(OfficeLayout.slots, hasLength(4));
    expect(find.text(l.officeWaitingBubble), findsNothing);
    await h.dispose(t);
  });

  test('plan kapısı cümlesi: yalnız özetle ve kapı adı yokken de plan', () {
    final plan = l.teamDotPair(l.teamAgentArchitect, l.activityPlanFinished);
    // Ayrıntı okunamadı: özetin kapı adı yeter.
    expect(pendingSentence(l, planSummary(), null, _now), plan);
    // Kapı adı yok (eski köprü): kapıdaki işin aşaması plan.
    expect(pendingSentence(l, planSummary(gate: null), null, _now), plan);
    expect(pendingSentence(l, planSummary(), planGateProject(), _now), plan);
    // Kapsam ve birleştirme cümleleri eskisi gibi.
    expect(
      pendingSentence(l, faturaSummary(), fatura(), _now),
      l.pendingScopeRecommends(l.recommendationWordGo),
    );
    expect(
      pendingSentence(l, faturaSummary(), null, _now),
      l.pendingScopeWritten,
    );
    final merge = mergeGateProject();
    final mergeSummary = summary(
      merge.id,
      phase: TeamPhase.awaitingDecision,
      stage: TeamStage.review,
      gate: 'birlestirme',
    );
    expect(
      pendingSentence(l, mergeSummary, merge, _now),
      l.pendingReviewRecommends(l.verdictWordMergeable),
    );
    expect(
      pendingSentence(l, mergeSummary, null, _now),
      l.pendingReviewWritten,
    );
  });

  /// İnceleme kapısında bekleyen proje; [quality] ve [featureSeq] K3 ile K4'ü
  /// ayırır.
  (TeamProjectSummary, TeamProject) reviewGate({
    TeamQuality? quality,
    int? featureSeq = 1,
  }) => (
    summary(
      'not-defteri',
      name: 'Not Defteri',
      phase: TeamPhase.awaitingDecision,
      stage: TeamStage.review,
      gate: 'birlestirme',
    ),
    project(
      phase: TeamPhase.awaitingDecision,
      stage: TeamStage.review,
      gate: 'birlestirme',
      jobs: [
        job(
          'j-review',
          TeamStage.review,
          TeamJobStatus.waitingGate,
          result: reviewDoc,
          featureSeq: featureSeq,
          quality: quality,
          at: _now.subtract(const Duration(minutes: 5)),
        ),
      ],
    ),
  );

  Finder pendingCard(String id) => find.byKey(ValueKey('pending-$id'));

  testWidgets('Senden beklenen: uzun bekleyen, listede sonra gelse de üstte', (
    t,
  ) async {
    final (reviewSummary, reviewDetail) = reviewGate();
    final h = await open(
      t,
      // Fatura 3 dk, Not Defteri 5 dk bekliyor.
      projects: [faturaSummary(), reviewSummary],
      details: [fatura(), reviewDetail],
    );
    final section = find.ancestor(
      of: find.text(l.todayPendingTitle),
      matching: find.byType(Row),
    );
    expect(
      find.descendant(of: section.first, matching: find.text('2')),
      findsOneWidget,
    );
    expect(
      t.getTopLeft(pendingCard('not-defteri')).dy,
      lessThan(t.getTopLeft(pendingCard('fatura-takibi')).dy),
    );
    await h.dispose(t);
  });

  for (final (name, issues, sentence) in [
    (
      'nedenli, yalnız ilk neden',
      ['test eksik', 'belge eksik'],
      'Kalite eşiği geçmedi: test eksik.',
    ),
    (
      'noktayla biten neden',
      ['Test eksik.'],
      'Kalite eşiği geçmedi: Test eksik.',
    ),
    ('nedensiz', <String>[], 'Kalite eşiği geçmedi.'),
  ]) {
    testWidgets('K4 kalite eşiği cümlesi: $name', (t) async {
      final (s, d) = reviewGate(
        quality: TeamQuality(passed: false, issues: issues),
      );
      final h = await open(t, projects: [s], details: [d]);
      final card = pendingCard('not-defteri');
      for (final text in [
        sentence,
        l.teamPhaseGateMerge,
        l.teamAgoMinutes(5),
        l.todayDecide,
      ]) {
        expect(
          find.descendant(of: card, matching: find.text(text)),
          findsOneWidget,
          reason: text,
        );
      }
      await h.dispose(t);
    });
  }

  for (final (name, quality, featureSeq) in [
    ('eşiği geçen maddeli', const TeamQuality(passed: true, issues: []), 1),
    (
      'maddesiz',
      const TeamQuality(passed: false, issues: ['test eksik']),
      null,
    ),
  ]) {
    testWidgets('$name inceleme K4 cümlesi göstermez', (t) async {
      final (s, d) = reviewGate(quality: quality, featureSeq: featureSeq);
      final h = await open(t, projects: [s], details: [d]);
      expect(
        find.text(l.pendingReviewRecommends(l.verdictWordMergeable)),
        findsOneWidget,
      );
      expect(find.textContaining('Kalite eşiği'), findsNothing);
      await h.dispose(t);
    });
  }

  testWidgets('ayrıntısı okunamayan kapı projesi yine kart alır', (t) async {
    // Odak çalışan projedir; Fatura'nın yalnız özeti vardır.
    final h = await open(
      t,
      projects: [notSummary(), faturaSummary()],
      details: [notDefteri()],
    );
    final card = pendingCard('fatura-takibi');
    for (final text in [l.pendingScopeWritten, l.teamAgoMinutes(3)]) {
      expect(
        find.descendant(of: card, matching: find.text(text)),
        findsOneWidget,
      );
    }
    await h.dispose(t);
  });

  testWidgets('karar kartının ekran okuyucu etiketi ve ayrı düğmesi', (
    t,
  ) async {
    final handle = t.ensureSemantics();
    final h = await open(t, projects: [faturaSummary()], details: [fatura()]);
    expect(
      find.bySemanticsLabel(
        'Fatura Takibi, Kapsam kararı, '
        'Şef kapsamı yazdı ve “go” öneriyor., ${l.teamAgoMinutes(3)}',
      ),
      findsOneWidget,
    );
    expect(
      t.getSemantics(find.widgetWithText(FilledButton, l.todayDecide)),
      isSemantics(label: l.todayDecide, isButton: true, hasTapAction: true),
    );
    handle.dispose();
    await h.dispose(t);
  });

  testWidgets('düşen proje Senden beklenen’de değil, aktif kartta; karar '
      'kartında tek düğme', (t) async {
    final h = await open(
      t,
      projects: [
        summary(
          'not-defteri',
          name: 'Not Defteri',
          phase: TeamPhase.failed,
          stage: TeamStage.verify,
        ),
        faturaSummary(),
      ],
      details: [failedProject(), fatura()],
    );
    expect(pendingCard('not-defteri'), findsNothing);
    expect(
      find.byKey(const ValueKey('active-project-not-defteri')),
      findsOneWidget,
    );
    // Onay ya da ret yok: karttaki tek düğme detaya götürür.
    final buttons = find.descendant(
      of: pendingCard('fatura-takibi'),
      matching: find.bySubtype<ButtonStyleButton>(),
    );
    expect(buttons, findsOneWidget);
    expect(
      find.descendant(of: buttons, matching: find.text(l.todayDecide)),
      findsOneWidget,
    );
    await h.dispose(t);
  });

  testWidgets('takıldı: Ekip takıldı ve hatanın ilk satırı', (t) async {
    final h = await open(
      t,
      projects: [
        summary(
          'not-defteri',
          name: 'Not Defteri',
          phase: TeamPhase.failed,
          stage: TeamStage.verify,
        ),
      ],
      details: [failedProject()],
    );
    expect(find.text(l.officeStuck), findsOneWidget);
    expect(
      find.text(l.teamDotPair('Not Defteri', 'Doğrulama başarısız')),
      findsOneWidget,
    );
    await h.dispose(t);
  });

  testWidgets('boşta: Ekip boşta, ipucu ve Yeni proje; çalışıyor yok', (
    t,
  ) async {
    final h = await open(t);
    expect(find.text(l.officeIdle), findsOneWidget);
    expect(find.text(l.officeIdleHint), findsOneWidget);
    expect(find.textContaining('çalışıyor'), findsNothing);
    expect(find.text(l.todayPendingTitle), findsNothing);
    expect(find.widgetWithText(FilledButton, l.projectsNew), findsOneWidget);

    await t.tap(officeCard());
    await t.pumpAndSettle();
    expect(location(t), '/projeler');
    await h.dispose(t);
  });

  testWidgets('ofis kartına dokununca odak projenin detayı açılır', (t) async {
    final h = await open(
      t,
      projects: [notSummary()],
      details: [notDefteri()],
      history: [developing],
    );
    await t.tap(officeCard());
    await t.pumpAndSettle();
    expect(location(t), '/proje/not-defteri');
    await h.dispose(t);
  });

  testWidgets('aktif proje kartı: ad, etiket, aşama çubuğu; dokununca detay', (
    t,
  ) async {
    final h = await open(
      t,
      projects: [faturaSummary(), notSummary()],
      details: [fatura(), notDefteri()],
    );
    final card = find.byKey(const ValueKey('active-project-not-defteri'));
    expect(card, findsOneWidget);
    expect(
      find.descendant(of: card, matching: find.text('Not Defteri')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: card, matching: find.text(l.teamStageDevelop)),
      findsOneWidget,
    );
    expect(
      find.descendant(of: card, matching: find.byType(StageSegments)),
      findsOneWidget,
    );
    await t.ensureVisible(card);
    await t.tap(card);
    await t.pumpAndSettle();
    expect(location(t), '/proje/not-defteri');
    await h.dispose(t);
  });

  for (final (name, failure, message, action, target) in [
    (
      'ayarsız',
      const NotConfigured(),
      'bridgeNotConfigured',
      'goToSettings',
      '/ayarlar',
    ),
    (
      'belirteç geçersiz',
      const Unauthorized(),
      'bridgeUnauthorized',
      'goToSettings',
      '/ayarlar',
    ),
    (
      'ulaşılamıyor',
      const Unreachable(),
      'bridgeUnreachableHint',
      'retry',
      null,
    ),
  ]) {
    testWidgets('köprü $name: kendi iletisi ve düğmesi, ofis yok', (t) async {
      final texts = {
        'bridgeNotConfigured': l.bridgeNotConfigured,
        'bridgeUnauthorized': l.bridgeUnauthorized,
        'bridgeUnreachableHint': l.bridgeUnreachableHint,
        'goToSettings': l.goToSettings,
        'retry': l.retry,
      };
      final h = await open(t, failure: failure);
      expect(find.text(texts[message]!), findsOneWidget);
      expect(find.byType(OfficeScene), findsNothing);
      expect(find.textContaining('çalışıyor'), findsNothing);
      expect(find.text(l.officeIdle), findsNothing);
      final calls = h.team.listCalls;
      await t.tap(find.text(texts[action]!));
      await t.pumpAndSettle();
      if (target != null) {
        expect(location(t), target);
      } else {
        expect(h.team.listCalls, greaterThan(calls));
      }
      await h.dispose(t);
    });
  }

  testWidgets('320 dp ve metin ölçeği 2.0: taşma yok, balon sahnede', (
    t,
  ) async {
    t.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    final h = AppHarness(_now);
    t.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(t.platformDispatcher.clearAccessibilityFeaturesTestValue);
    h.team
      ..projects = [
        faturaSummary(),
        summary('not-defteri', name: 'Çok uzun bir proje adı ' * 3),
      ]
      ..history.add(developing);
    h.team.details['fatura-takibi'] = fatura();
    h.team.details['not-defteri'] = notDefteri();
    await h.pump(t);
    t.view.physicalSize = const Size(640, 1688);
    await t.pumpAndSettle();
    await t.tap(find.text(l.navToday).last);
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
    expect(t.getSize(find.byType(OfficeScene)).width, 280);
    final scene = t.getRect(find.byType(OfficeScene));
    final bubble = t.getRect(find.byKey(const ValueKey('office-bubble')));
    expect(bubble.left, greaterThanOrEqualTo(scene.left));
    expect(bubble.top, greaterThanOrEqualTo(scene.top));
    expect(bubble.right, lessThanOrEqualTo(scene.right + 0.01));
    expect(bubble.bottom, lessThanOrEqualTo(scene.bottom + 0.01));
    await t.drag(find.byType(TodayScreen), const Offset(0, -2000));
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
    await h.dispose(t);
  });

  testWidgets('arşivlenmiş projeler sayılmaz ve kart olmaz', (t) async {
    TeamProjectSummary archived(String id, TeamPhase phase) =>
        TeamProjectSummary(
          id: id,
          name: id,
          idea: 'Fikir',
          createdAt: _now,
          phase: phase,
          stage: TeamStage.scope,
          gate: phase == TeamPhase.awaitingDecision ? 'kapsam' : null,
          archivedAt: _now,
        );
    final h = await open(
      t,
      projects: [
        faturaSummary(),
        notSummary(),
        archived('eski-calisan', TeamPhase.working),
        archived('eski-karar', TeamPhase.awaitingDecision),
        archived('eski-takilan', TeamPhase.failed),
      ],
      details: [fatura(), notDefteri()],
    );
    expect(find.text(l.projectsActive(2, 2)), findsOneWidget);
    expect(find.byKey(const ValueKey('pending-eski-karar')), findsNothing);
    expect(
      find.byKey(const ValueKey('active-project-eski-calisan')),
      findsNothing,
    );
    expect(
      find.byKey(const ValueKey('active-project-eski-takilan')),
      findsNothing,
    );
    await t.drag(find.byType(TodayScreen), const Offset(0, -1000));
    await t.pumpAndSettle();
    expect(find.text('eski-calisan'), findsNothing);
    expect(find.text('eski-karar'), findsNothing);
    await h.dispose(t);
  });

  testWidgets('390 dp’de sahne 350 genişlikte', (t) async {
    final h = await open(t);
    expect(t.getSize(find.byType(OfficeScene)).width, 350);
    await h.dispose(t);
  });

  testWidgets('başka sekmede ve detay açıkken yoklama ve akış durur', (
    t,
  ) async {
    final h = await open(
      t,
      projects: [notSummary()],
      details: [notDefteri()],
      history: [developing],
    );
    expect(h.team.openStreams, 1);
    final calls = h.team.listCalls;
    await t.pump(const Duration(seconds: 15));
    await t.pumpAndSettle();
    expect(h.team.listCalls, calls + 1);

    await t.tap(find.text(l.navSettings));
    await t.pumpAndSettle();
    expect(h.team.openStreams, 0);
    final hidden = h.team.listCalls;
    await t.pump(const Duration(seconds: 45));
    await t.pumpAndSettle();
    expect(h.team.listCalls, hidden);

    await t.tap(find.text(l.navToday).last);
    await t.pumpAndSettle();
    expect(h.team.listCalls, hidden + 1);
    expect(h.team.openStreams, 1);

    await t.tap(officeCard());
    await t.pumpAndSettle();
    final detailCalls = h.team.listCalls;
    await t.pump(const Duration(seconds: 45));
    await t.pump();
    expect(h.team.listCalls, detailCalls);
    await h.dispose(t);
  });
}
