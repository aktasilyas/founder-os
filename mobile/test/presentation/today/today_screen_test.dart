import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:founder_os/domain/team/goal.dart';
import 'package:founder_os/domain/team/roadmap.dart';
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
    List<Goal>? goals,
    TeamFailure? failure,
    int? limit = 2,
    bool disableAnimations = true,
    double height = 1688,
  }) async {
    if (disableAnimations) {
      t.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(t.platformDispatcher.clearAccessibilityFeaturesTestValue);
    }
    final h = AppHarness(_now);
    h.team
      ..projects = projects
      ..goals = goals
      ..listFailure = failure
      ..activeLimit = limit
      ..history.addAll(history);
    for (final p in details) {
      h.team.details[p.id] = p;
    }
    await h.pump(t);
    if (height != 1688) t.view.physicalSize = Size(780, height);
    await t.pumpAndSettle();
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
    // Karar bekleyen proje planda yok; plan boşken başlık da yok.
    expect(find.byType(StageSegments), findsNothing);
    expect(find.text('Bugünün planı'), findsNothing);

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
    String id = 'not-defteri',
    String name = 'Not Defteri',
  }) => (
    summary(
      id,
      name: name,
      phase: TeamPhase.awaitingDecision,
      stage: TeamStage.review,
      gate: 'birlestirme',
    ),
    project(
      id: id,
      name: name,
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
  Finder planCard(String id) => find.byKey(ValueKey('active-project-$id'));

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

  TeamProjectSummary fallenSummary({TeamStage stage = TeamStage.verify}) =>
      summary(
        'not-defteri',
        name: 'Not Defteri',
        phase: TeamPhase.failed,
        stage: stage,
        lastEventAt: _now.subtract(const Duration(minutes: 9)),
      );

  /// Son işi düşen ya da durdurulan proje; 9 dakikadır bekliyor.
  TeamProject fallen({
    TeamStage stage = TeamStage.develop,
    TeamJobStatus status = TeamJobStatus.failed,
    String? error,
  }) => project(
    phase: TeamPhase.failed,
    stage: stage,
    jobs: [
      job(
        'j-last',
        stage,
        status,
        error: error,
        at: _now.subtract(const Duration(minutes: 9)),
      ),
    ],
  );

  testWidgets('düşen proje Senden beklenen’de, aktif kart yok; karttaki tek '
      'düğme detaya götürür', (t) async {
    final h = await open(
      t,
      projects: [fallenSummary(), faturaSummary()],
      details: [failedProject(), fatura()],
    );
    expect(pendingCard('not-defteri'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('active-project-not-defteri')),
      findsNothing,
    );
    expect(find.byType(StageSegments), findsNothing);
    expect(find.text('Bugünün planı'), findsNothing);
    // Onay ya da ret yok: her kartta tek düğme vardır.
    for (final (id, label) in [
      ('fatura-takibi', 'Kararı ver'),
      ('not-defteri', 'Ne yapacağını seç'),
    ]) {
      final buttons = find.descendant(
        of: pendingCard(id),
        matching: find.bySubtype<ButtonStyleButton>(),
      );
      expect(buttons, findsOneWidget, reason: id);
      expect(
        find.descendant(of: buttons, matching: find.text(label)),
        findsOneWidget,
        reason: id,
      );
    }
    final choose = find.text('Ne yapacağını seç');
    await t.ensureVisible(choose);
    await t.pumpAndSettle();
    await t.tap(choose);
    await t.pumpAndSettle();
    expect(location(t), '/proje/not-defteri');
    await h.dispose(t);
  });

  testWidgets('iki kapı kalemi ve düşen kalem: kapılar önde, düşen en uzun '
      'beklese de sonda', (t) async {
    final (reviewSummary, reviewDetail) = reviewGate(
      id: 'kasa-defteri',
      name: 'Kasa Defteri',
      quality: const TeamQuality(passed: false, issues: ['test eksik']),
    );
    final h = await open(
      t,
      projects: [fallenSummary(), faturaSummary(), reviewSummary],
      details: [
        fallen(error: 'Derleme düştü\nayrıntı'),
        fatura(),
        reviewDetail,
      ],
      height: 2600,
    );
    final section = find.ancestor(
      of: find.text(l.todayPendingTitle),
      matching: find.byType(Row),
    );
    expect(
      find.descendant(of: section.first, matching: find.text('3')),
      findsOneWidget,
    );
    final tops = <double>[];
    for (final (id, texts) in [
      (
        'kasa-defteri',
        [
          'Birleştirme kararı',
          'Kalite eşiği geçmedi: test eksik.',
          l.teamAgoMinutes(5),
          'Kararı ver',
        ],
      ),
      (
        'fatura-takibi',
        [
          'Kapsam kararı',
          'Şef kapsamı yazdı ve “go” öneriyor.',
          l.teamAgoMinutes(3),
          'Kararı ver',
        ],
      ),
      (
        'not-defteri',
        [
          'Takıldı',
          'Geliştirici takıldı: Derleme düştü.',
          l.teamAgoMinutes(9),
          'Ne yapacağını seç',
        ],
      ),
    ]) {
      for (final text in texts) {
        expect(
          find.descendant(of: pendingCard(id), matching: find.text(text)),
          findsOneWidget,
          reason: '$id: $text',
        );
      }
      tops.add(t.getTopLeft(pendingCard(id)).dy);
    }
    expect(tops, [...tops]..sort());
    await h.dispose(t);
  });

  for (final (name, detail, sentence) in [
    (
      'K5 nedenli, yalnız ilk satır',
      fallen(error: 'Derleme düştü\nikinci satır'),
      'Geliştirici takıldı: Derleme düştü.',
    ),
    (
      'K5 noktayla biten neden',
      fallen(error: 'Değişiklik yok.'),
      'Geliştirici takıldı: Değişiklik yok.',
    ),
    ('K5 nedensiz', fallen(), 'Geliştirici takıldı.'),
    // Rol özetin (doğrulama) değil, son işin aşamasından gelir.
    (
      'K5 rolü son işten',
      fallen(stage: TeamStage.review),
      'İnceleyici takıldı.',
    ),
    ('K5 ayrıntıda iş yok', project(phase: TeamPhase.failed), 'Köprü takıldı.'),
    (
      'K6 durdurulan',
      fallen(status: TeamJobStatus.cancelled, error: 'Koşu iptal edildi.'),
      'İşi durdurdun. Yeniden başlatabilir ya da arşivleyebilirsin.',
    ),
  ]) {
    testWidgets('$name: cümle, etiket, zaman ve düğme', (t) async {
      final h = await open(t, projects: [fallenSummary()], details: [detail]);
      for (final text in [
        sentence,
        'Takıldı',
        l.teamAgoMinutes(9),
        'Ne yapacağını seç',
      ]) {
        expect(
          find.descendant(
            of: pendingCard('not-defteri'),
            matching: find.text(text),
          ),
          findsOneWidget,
          reason: text,
        );
      }
      await h.dispose(t);
    });
  }

  testWidgets('ayrıntısı okunamayan düşen proje yine kart alır; rol özetin '
      'aşamasından', (t) async {
    // Odak çalışan projedir; düşenin yalnız özeti vardır.
    final h = await open(
      t,
      projects: [
        summary('calisan', name: 'Çalışan'),
        fallenSummary(stage: TeamStage.develop),
      ],
      details: [
        project(
          id: 'calisan',
          name: 'Çalışan',
          jobs: [
            job(
              'c-develop',
              TeamStage.develop,
              TeamJobStatus.running,
              projectId: 'calisan',
            ),
          ],
        ),
      ],
    );
    for (final text in ['Geliştirici takıldı.', l.teamAgoMinutes(9)]) {
      expect(
        find.descendant(
          of: pendingCard('not-defteri'),
          matching: find.text(text),
        ),
        findsOneWidget,
        reason: text,
      );
    }
    await h.dispose(t);
  });

  testWidgets('düşen kartın ekran okuyucu etiketi ve ayrı düğmesi', (t) async {
    final handle = t.ensureSemantics();
    final h = await open(
      t,
      projects: [fallenSummary()],
      details: [fallen(error: 'Derleme düştü')],
    );
    expect(
      find.bySemanticsLabel(
        'Not Defteri, Takıldı, Geliştirici takıldı: Derleme düştü., '
        '${l.teamAgoMinutes(9)}',
      ),
      findsOneWidget,
    );
    expect(
      t.getSemantics(find.widgetWithText(FilledButton, 'Ne yapacağını seç')),
      isSemantics(
        label: 'Ne yapacağını seç',
        isButton: true,
        hasTapAction: true,
      ),
    );
    handle.dispose();
    await h.dispose(t);
  });

  testWidgets('kuyruk boşken (yalnız çalışan proje) bölüm başlığı yok', (
    t,
  ) async {
    final h = await open(t, projects: [notSummary()], details: [notDefteri()]);
    expect(find.text(l.todayPendingTitle), findsNothing);
    expect(find.byType(PendingDecisionCard), findsNothing);
    expect(
      find.byKey(const ValueKey('active-project-not-defteri')),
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
    expect(find.text('Bugünün planı'), findsNothing);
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

  testWidgets('plan kartı: ad, etiket, aşama çubuğu, cümle; düğme yok, '
      'dokununca detay', (t) async {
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
    expect(
      find.descendant(of: card, matching: find.text('Geliştirici çalışıyor.')),
      findsOneWidget,
    );
    // Yol haritası yok: ikinci satır yok. Kart hiçbir iş başlatmaz.
    expect(
      find.descendant(of: card, matching: find.textContaining('birleşti')),
      findsNothing,
    );
    expect(
      find.descendant(of: card, matching: find.bySubtype<ButtonStyleButton>()),
      findsNothing,
    );
    // Karar bekleyen proje yalnız "Senden beklenen"dedir.
    expect(pendingCard('fatura-takibi'), findsOneWidget);
    expect(planCard('fatura-takibi'), findsNothing);
    expect(pendingCard('not-defteri'), findsNothing);
    await t.ensureVisible(card);
    await t.tap(card);
    await t.pumpAndSettle();
    expect(location(t), '/proje/not-defteri');
    await h.dispose(t);
  });

  /// Plandaki çalışan proje: son işi [status], aşaması [stage]. [current] ve
  /// [next] verilirse 5 maddelik, 2'si birleşmiş yol haritası taşır.
  (TeamProjectSummary, TeamProject) planned(
    String id,
    String name, {
    TeamStage stage = TeamStage.develop,
    TeamJobStatus status = TeamJobStatus.running,
    bool roadmap = false,
    String? current,
    String? next,
    int minutesAgo = 5,
  }) {
    final at = _now.subtract(Duration(minutes: minutesAgo));
    final counts = roadmap
        ? TeamRoadmap(
            total: 5,
            merged: 2,
            current: current == null
                ? null
                : TeamRoadmapCurrent(
                    seq: 3,
                    title: current,
                    kind: TeamFeatureKind.feature,
                  ),
          )
        : null;
    return (
      TeamProjectSummary(
        id: id,
        name: name,
        idea: 'Fikir',
        createdAt: at,
        phase: TeamPhase.working,
        stage: stage,
        lastEventAt: at,
        roadmap: counts,
      ),
      project(
        id: id,
        name: name,
        stage: stage,
        roadmap: counts,
        features: [
          if (next != null)
            TeamFeature(
              seq: 4,
              kind: TeamFeatureKind.feature,
              title: next,
              state: TeamFeatureState.pending,
            ),
        ],
        jobs: [job('$id-son', stage, status, projectId: id, at: at)],
      ),
    );
  }

  void expectIn(Finder card, List<String> texts) {
    for (final text in texts) {
      expect(
        find.descendant(of: card, matching: find.text(text)),
        findsOneWidget,
        reason: text,
      );
    }
  }

  testWidgets('Bugünün planı: koşan önde, sonra sıradaki ve ara an; Senden '
      'beklenen ile Hedefler arasında', (t) async {
    final (idleS, idleD) = planned(
      'ara-an',
      'Ara An',
      stage: TeamStage.verify,
      status: TeamJobStatus.done,
      minutesAgo: 30,
    );
    final (queuedS, queuedD) = planned(
      'kasa-defteri',
      'Kasa Defteri',
      stage: TeamStage.review,
      status: TeamJobStatus.queued,
      minutesAgo: 20,
    );
    final (runningS, runningD) = planned(
      'not-defteri',
      'Not Defteri',
      roadmap: true,
      current: 'Ödendi işaretleme',
      next: 'Vade hatırlatması',
    );
    final h = await open(
      t,
      projects: [faturaSummary(), idleS, queuedS, runningS],
      details: [fatura(), idleD, queuedD, runningD],
      goals: [],
      height: 3000,
    );
    final title = find.text('Bugünün planı');
    final section = find.ancestor(of: title, matching: find.byType(Row));
    expect(
      find.descendant(of: section.first, matching: find.text('3')),
      findsOneWidget,
    );
    expectIn(planCard('not-defteri'), [
      'Not Defteri',
      'Geliştirme',
      'Geliştirici çalışıyor: Ödendi işaretleme.',
      '2/5 iş birleşti · Sırada: Vade hatırlatması',
    ]);
    expectIn(planCard('kasa-defteri'), [
      'Kasa Defteri',
      'Sırada',
      'Önceki iş bitince inceleyici başlar.',
    ]);
    expectIn(planCard('ara-an'), ['Ara An', 'Doğrulama sürüyor.']);
    final tops = [
      for (final f in [
        pendingCard('fatura-takibi'),
        title,
        planCard('not-defteri'),
        planCard('kasa-defteri'),
        planCard('ara-an'),
        find.text(l.goalsTitle),
      ])
        t.getTopLeft(f).dy,
    ];
    expect(tops, [...tops]..sort());
    expect(find.byKey(const ValueKey('plan-more')), findsNothing);
    await h.dispose(t);
  });

  for (final (name, stage, status, current, tag, sentence) in [
    (
      'P1 ajan, maddesiz',
      TeamStage.scope,
      TeamJobStatus.running,
      null,
      'Kapsam',
      'Şef çalışıyor.',
    ),
    (
      'P1 noktayla biten madde',
      TeamStage.develop,
      TeamJobStatus.running,
      'Not listeleme.',
      'Geliştirme',
      'Geliştirici çalışıyor: Not listeleme.',
    ),
    (
      'P1 köprü, maddeli',
      TeamStage.verify,
      TeamJobStatus.running,
      'Not listeleme',
      'Doğrulama',
      'Köprü çalışıyor: Not listeleme.',
    ),
    (
      'P1 köprü, maddesiz',
      TeamStage.merge,
      TeamJobStatus.running,
      null,
      'Birleştirme',
      'Köprü çalışıyor.',
    ),
    (
      'P2 ajan',
      TeamStage.review,
      TeamJobStatus.queued,
      'Not listeleme',
      'Sırada',
      'Önceki iş bitince inceleyici başlar.',
    ),
    (
      'P2 köprü (doğrulama)',
      TeamStage.verify,
      TeamJobStatus.queued,
      null,
      'Sırada',
      'Önceki iş bitince köprü başlar.',
    ),
    (
      'P2 köprü (birleştirme)',
      TeamStage.merge,
      TeamJobStatus.queued,
      null,
      'Sırada',
      'Önceki iş bitince köprü başlar.',
    ),
    (
      'P3 ara an',
      TeamStage.develop,
      TeamJobStatus.done,
      'Not listeleme',
      'Geliştirme',
      'Geliştirme sürüyor.',
    ),
  ]) {
    testWidgets('$name: etiket ve cümle', (t) async {
      final (s, d) = planned(
        'not-defteri',
        'Not Defteri',
        stage: stage,
        status: status,
        roadmap: current != null,
        current: current,
      );
      final h = await open(t, projects: [s], details: [d]);
      expectIn(planCard('not-defteri'), [tag, sentence]);
      await h.dispose(t);
    });
  }

  for (final (name, roadmap, next, line) in [
    ('yol haritası yok', false, null, null),
    ('yol haritası var', true, null, '2/5 iş birleşti'),
    (
      'bekleyen madde var',
      true,
      'Vade hatırlatması',
      '2/5 iş birleşti · Sırada: Vade hatırlatması',
    ),
  ]) {
    testWidgets('ikinci satır: $name', (t) async {
      final (s, d) = planned(
        'not-defteri',
        'Not Defteri',
        roadmap: roadmap,
        next: next,
      );
      final h = await open(t, projects: [s], details: [d]);
      final lines = find.descendant(
        of: planCard('not-defteri'),
        matching: find.textContaining('iş birleşti'),
      );
      expect([for (final w in t.widgetList<Text>(lines)) w.data], [?line]);
      await h.dispose(t);
    });
  }

  testWidgets('altı çalışan proje: beş kart ve "+1 proje daha"; dokununca '
      'Projeler', (t) async {
    final plans = [
      for (var i = 1; i <= 6; i++)
        planned('p$i', 'Proje $i', minutesAgo: 60 - i),
    ];
    final h = await open(
      t,
      projects: [for (final (s, _) in plans) s],
      details: [for (final (_, d) in plans) d],
      height: 4000,
    );
    for (var i = 1; i <= 5; i++) {
      expect(planCard('p$i'), findsOneWidget, reason: 'p$i');
    }
    expect(planCard('p6'), findsNothing);
    final section = find.ancestor(
      of: find.text('Bugünün planı'),
      matching: find.byType(Row),
    );
    expect(
      find.descendant(of: section.first, matching: find.text('5')),
      findsOneWidget,
    );
    final more = find.byKey(const ValueKey('plan-more'));
    expectIn(more, ['+1 proje daha']);
    expect(t.getSize(more).height, greaterThanOrEqualTo(48));
    expect(t.getSize(more).width, greaterThanOrEqualTo(48));
    expect(
      t.getTopLeft(more).dy,
      greaterThanOrEqualTo(t.getBottomLeft(planCard('p5')).dy),
    );
    await t.tap(more);
    await t.pumpAndSettle();
    expect(location(t), '/projeler');
    await h.dispose(t);
  });

  for (final (name, roadmap, label) in [
    (
      'iki satırlı',
      true,
      'Not Defteri, Geliştirme, '
          'Geliştirici çalışıyor: Ödendi işaretleme., '
          '2/5 iş birleşti · Sırada: Vade hatırlatması',
    ),
    ('tek satırlı', false, 'Not Defteri, Geliştirme, Geliştirici çalışıyor.'),
  ]) {
    testWidgets('plan kartının ekran okuyucu etiketi, $name', (t) async {
      final handle = t.ensureSemantics();
      final (s, d) = planned(
        'not-defteri',
        'Not Defteri',
        roadmap: roadmap,
        current: roadmap ? 'Ödendi işaretleme' : null,
        next: roadmap ? 'Vade hatırlatması' : null,
      );
      final h = await open(t, projects: [s], details: [d]);
      final node = find.bySemanticsLabel(label);
      expect(node, findsOneWidget);
      expect(
        t.getSemantics(node),
        isSemantics(label: label, hasTapAction: true),
      );
      // Etiket tektir: cümle ayrı düğüm olarak okunmaz.
      expect(find.bySemanticsLabel('Geliştirici çalışıyor.'), findsNothing);
      handle.dispose();
      await h.dispose(t);
    });
  }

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
    expect(find.byKey(const ValueKey('pending-eski-takilan')), findsNothing);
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
    expect(find.text('eski-takilan'), findsNothing);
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
