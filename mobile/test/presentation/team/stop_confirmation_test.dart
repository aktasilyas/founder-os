import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:founder_os/domain/team/team_errors.dart';
import 'package:founder_os/domain/team/team_event.dart';
import 'package:founder_os/domain/team/team_job.dart';
import 'package:founder_os/domain/team/team_project.dart';
import 'package:founder_os/l10n/app_localizations.dart';

import '../../support/app_harness.dart';
import '../../support/router_location.dart';
import '../../support/team_details.dart';
import '../../support/team_projects.dart';

final _now = DateTime.utc(2026, 11, 25, 15, 6);

/// DUR-T1a: telefon bir işi "iptal edildi" diye ancak köprüden yeniden
/// okunan durum işi `cancelled` gösterdikten sonra gösterir. İsteğin
/// beklemesi, kabulü (ACK), reddi ya da ağ hatası tek başına iptal göstermez.
///
/// Fikstürler köprüye uyar (`ProjectPhases`: `Cancelled => Failed`): iş
/// `cancelled` ise proje fazı `failed`'dir; `cancelled` + `stopped` kurulmaz.
void main() {
  final l = lookupAppLocalizations(const Locale('tr'));

  /// Başlangıç: `develop` aşamasında koşan iş (`working`).
  const working = 'Geliştirme sürüyor';

  /// Köprünün iptalden sonra döndürdüğü durum: iş `cancelled`, faz `failed`.
  TeamProject cancelledProject() => project(
    phase: TeamPhase.failed,
    jobs: [
      job('j-research', TeamStage.research, TeamJobStatus.done),
      job('j-scope', TeamStage.scope, TeamJobStatus.approved),
      job('j-develop', TeamStage.develop, TeamJobStatus.cancelled),
    ],
  );

  Future<AppHarness> open(WidgetTester t, TeamProject p) async {
    final h = AppHarness(_now);
    h.team
      ..projects = [summary(p.id, name: p.name, phase: p.phase)]
      ..details[p.id] = p;
    await h.pump(t);
    await t.tap(find.text(l.navProjects));
    await t.pumpAndSettle();
    await t.tap(find.text(p.name));
    await t.pumpAndSettle();
    return h;
  }

  /// Menüden "İşi iptal et" ve onay; yanıtı beklemez.
  Future<void> requestCancel(WidgetTester t) async {
    await t.tap(find.byTooltip(l.projectMenu));
    await t.pumpAndSettle();
    await t.tap(find.text(l.projectCancelJob));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('confirm-sheet-ok')));
  }

  /// İptal metni, durdu metni ve iyimser bildirim yok; iş koşuyor görünür.
  void expectStillRunning() {
    expect(find.text(l.failureCancelled), findsNothing);
    expect(find.text(l.teamPhaseStopped), findsNothing);
    expect(find.text(l.teamPhaseFailed), findsNothing);
    expect(find.text(working), findsOneWidget);
  }

  /// Ayrıntıdan listeye döner (liste yeniden okunur).
  Future<void> backToList(WidgetTester t) async {
    await t.tap(find.byTooltip(l.back));
    await t.pumpAndSettle();
    expect(routerLocation(t), '/projeler');
  }

  /// Liste projeyi `failed` fazında gösterir: "Takıldı" grubu ve kartın faz
  /// etiketi (ikisi aynı metin: `projectsGroupFailed` ve `teamPhaseFailed`).
  void expectListFailed() {
    expect(l.projectsGroupFailed, l.teamPhaseFailed);
    expect(find.text(l.teamPhaseFailed), findsNWidgets(2));
    expect(find.text(l.teamPhaseStopped), findsNothing);
  }

  testWidgets('D1a: istek yanıt bekliyor; iptal metni yok, iş koşuyor', (
    t,
  ) async {
    final h = await open(t, workingProject());
    final gate = h.team.actionGate = Completer<void>();
    await requestCancel(t);
    await t.pump();
    await t.pump(const Duration(milliseconds: 300));
    expect(h.team.cancelCalls, ['j-develop']);
    expectStillRunning();
    expect(find.byType(SnackBar), findsNothing);
    gate.complete();
    await t.pumpAndSettle();
    await h.dispose(t);
  });

  /// D1b: istek kabul edildi (ACK), yeniden okunan durumda iş hâlâ koşuyor
  /// (köprü `CancelWait` içinde işin durduğunu göremedi).
  Future<AppHarness> ackedStillRunning(WidgetTester t) async {
    final h = await open(t, workingProject());
    final readsBefore = h.team.getCalls.length;
    await requestCancel(t);
    await t.pumpAndSettle();
    expect(h.team.cancelCalls, ['j-develop']);
    expect(h.team.getCalls.length, greaterThan(readsBefore));
    expectStillRunning();
    expect(find.byType(SnackBar), findsNothing);
    return h;
  }

  testWidgets('D1b: ACK tek başına iptal göstermez; durum yeniden okunur, iş '
      'koşuyor', (t) async {
    final h = await ackedStillRunning(t);
    await backToList(t);
    expect(find.text(l.projectsGroupFailed), findsNothing);
    expect(find.text(l.teamPhaseStopped), findsNothing);
    await h.dispose(t);
  });

  testWidgets('D2: köprü `cancelled` + `failed` olunca durum yeniden okunur '
      've iptal ancak o zaman görünür', (t) async {
    final h = await ackedStillRunning(t);

    // Köprüde iş iptal edildi, ama telefon henüz yeniden okumadı.
    h.team
      ..details['not-defteri'] = cancelledProject()
      ..projects = [
        summary('not-defteri', name: 'Not Defteri', phase: TeamPhase.failed),
      ];
    await t.pump(const Duration(seconds: 1));
    expect(find.text(l.failureCancelled), findsNothing);

    // D2: köprünün işçisi koşuyu durdurunca yolladığı olay (JobWorker
    // `MoveAsync(Running → Cancelled, EventType.Status, "Koşu iptal
    // edildi.")`, ajan `kopru`, aşama aynı). Telefon durumu yeniden okumalı.
    final readsBeforeEvent = h.team.getCalls.length;
    h.team.emit(
      event(
        9,
        jobId: 'j-develop',
        agent: 'kopru',
        type: TeamEventType.status,
        stage: TeamStage.develop,
        text: 'Koşu iptal edildi.',
      ),
    );
    await t.pumpAndSettle();
    expect(h.team.getCalls.length, greaterThan(readsBeforeEvent));
    expect(find.text(l.failureCancelled), findsOneWidget);
    expect(find.text(l.teamPhaseFailed), findsOneWidget);
    expect(find.text(working), findsNothing);
    expect(find.text(l.teamPhaseStopped), findsNothing);

    // Liste aynı durumu gösterir.
    await backToList(t);
    expectListFailed();
    await h.dispose(t);
  });

  testWidgets('D3: köprü reddeder; hata görünür, iptal metni yok, durum '
      'yeniden okunur', (t) async {
    final h = await open(t, workingProject());
    final readsBefore = h.team.getCalls.length;
    h.team.actionFailures.add(const Rejected('Bu iş iptal edilemez.'));
    await requestCancel(t);
    await t.pumpAndSettle();
    expect(h.team.cancelCalls, ['j-develop']);
    expect(find.text('Bu iş iptal edilemez.'), findsOneWidget);
    expect(h.team.getCalls.length, greaterThan(readsBefore));
    expectStillRunning();
    await h.dispose(t);
  });

  testWidgets('D4: ağ hatası ya da zaman aşımı; hata görünür, iptal metni '
      'yok, iş durumu değişmez', (t) async {
    for (final (setUp, message) in [
      (
        (AppHarness h) => h.team.actionFailures.add(const Unreachable()),
        l.bridgeUnreachableHint,
      ),
      (
        (AppHarness h) => h.team.actionError = TimeoutException('iptal'),
        l.unexpectedError('cancel'),
      ),
    ]) {
      final h = await open(t, workingProject());
      setUp(h);
      await requestCancel(t);
      await t.pumpAndSettle();
      expect(h.team.cancelCalls, ['j-develop']);
      expect(find.text(message), findsOneWidget);
      expectStillRunning();
      await backToList(t);
      expect(find.text(l.projectsGroupFailed), findsNothing);
      expect(find.text(l.teamPhaseFailed), findsNothing);
      expect(find.text(l.teamPhaseStopped), findsNothing);
      await h.dispose(t);
    }
  });

  testWidgets('P1: iş baştan `cancelled`, faz `failed`; iptal metni ve '
      'listede `failed`', (t) async {
    final h = await open(t, cancelledProject());
    expect(find.text(l.failureCancelled), findsOneWidget);
    expect(find.text(l.teamPhaseFailed), findsOneWidget);
    expect(find.text(l.teamPhaseStopped), findsNothing);
    await backToList(t);
    expectListFailed();
    await h.dispose(t);
  });
}
