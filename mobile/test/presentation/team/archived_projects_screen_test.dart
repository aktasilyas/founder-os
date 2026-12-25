import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:founder_os/domain/team/team_errors.dart';
import 'package:founder_os/domain/team/team_job.dart';
import 'package:founder_os/domain/team/team_project.dart';
import 'package:founder_os/l10n/app_localizations.dart';
import 'package:founder_os/presentation/common/format.dart';
import 'package:founder_os/presentation/team/archived_projects_screen.dart';
import 'package:founder_os/presentation/team/project_detail_screen.dart';

import '../../support/app_harness.dart';
import '../../support/router_location.dart';
import '../../support/team_details.dart';
import '../../support/team_projects.dart';

final _now = DateTime.utc(2026, 11, 30, 12);

void main() {
  final l = lookupAppLocalizations(const Locale('tr'));

  Finder archiveLink() => find.byKey(const ValueKey('projects-archive-link'));

  Future<AppHarness> open(
    WidgetTester t, {
    List<TeamProjectSummary> projects = const [],
    List<TeamProjectSummary> archived = const [],
    TeamFailure? archivedFailure,
  }) async {
    final h = AppHarness(_now);
    h.team.projects = projects;
    h.team.archivedProjects = archived;
    h.team.archivedFailure = archivedFailure;
    await h.pump(t);
    await t.tap(find.text(l.navProjects));
    await t.pumpAndSettle();
    await t.ensureVisible(archiveLink());
    await t.pumpAndSettle();
    await t.tap(archiveLink());
    await t.pumpAndSettle();
    return h;
  }

  testWidgets('bağlantı "Yeni proje"nin altında; dokununca arşiv açılır', (
    t,
  ) async {
    final h = AppHarness(_now);
    h.team.projects = [summary('a', name: 'Süren')];
    await h.pump(t);
    await t.tap(find.text(l.navProjects));
    await t.pumpAndSettle();
    final newButton = find.widgetWithText(FilledButton, l.projectsNew);
    expect(
      t.getTopLeft(archiveLink()).dy,
      greaterThan(t.getTopLeft(newButton).dy),
    );
    expect(find.text(l.archiveLink), findsOneWidget);
    await t.tap(archiveLink());
    await t.pumpAndSettle();
    expect(find.byType(ArchivedProjectsScreen), findsOneWidget);
    expect(routerLocation(t), '/projeler/arsiv');
    expect(find.text(l.archiveTitle), findsOneWidget);
    expect(h.team.archivedCalls, 1);
    await h.dispose(t);
  });

  testWidgets('proje listesi boşken de bağlantı görünür', (t) async {
    final h = await open(t);
    expect(find.byType(ArchivedProjectsScreen), findsOneWidget);
    await h.dispose(t);
  });

  testWidgets('liste: ad, fikrin ilk satırı, kaldırılma tarihi, son evre; '
      'köprü sırası korunur', (t) async {
    final archivedAt = DateTime.utc(2026, 11, 28, 9);
    final h = await open(
      t,
      archived: [
        summary(
          'not-defteri',
          name: 'Not Defteri',
          idea: 'Tek ekranlı not defteri.\nİkinci satır görünmez.',
          phase: TeamPhase.merged,
          stage: TeamStage.merge,
          archivedAt: archivedAt,
        ),
        summary(
          'butce',
          name: 'Bütçe',
          stage: TeamStage.develop,
          phase: TeamPhase.stopped,
          archivedAt: DateTime.utc(2026, 11, 29, 9),
        ),
      ],
    );
    expect(find.text('Not Defteri'), findsOneWidget);
    expect(find.text('Tek ekranlı not defteri.'), findsOneWidget);
    expect(find.textContaining('İkinci satır'), findsNothing);
    expect(
      find.text(l.archiveArchivedOn(shortDate(archivedAt))),
      findsOneWidget,
    );
    expect(find.text(l.archiveLastStage(l.teamStageMerge)), findsOneWidget);
    expect(find.text(l.archiveLastStage(l.teamStageDevelop)), findsOneWidget);
    expect(
      t.getTopLeft(find.text('Not Defteri')).dy,
      lessThan(t.getTopLeft(find.text('Bütçe')).dy),
    );
    await h.dispose(t);
  });

  testWidgets('archivedAt boşsa tarih satırı yok, çökmez', (t) async {
    final h = await open(t, archived: [summary('x', name: 'Tarihsiz')]);
    expect(t.takeException(), isNull);
    expect(find.text('Tarihsiz'), findsOneWidget);
    expect(find.textContaining(l.archiveArchivedOn('')), findsNothing);
    await h.dispose(t);
  });

  testWidgets('satıra dokunmak proje detayını açar; geri dönünce arşiv', (
    t,
  ) async {
    final h = await open(t, archived: [summary('x', name: 'Eski')]);
    h.team.details['x'] = project(id: 'x', name: 'Eski');
    await t.tap(find.text('Eski'));
    await t.pumpAndSettle();
    expect(routerLocation(t), '/proje/x');
    expect(find.byType(ProjectDetailScreen), findsOneWidget);
    expect(h.team.getCalls, ['x']);
    await t.tap(find.byTooltip(l.back));
    await t.pumpAndSettle();
    expect(routerLocation(t), '/projeler/arsiv');
    expect(find.byType(ArchivedProjectsScreen), findsOneWidget);
    expect(find.text('Eski'), findsOneWidget);
    await h.dispose(t);
  });

  testWidgets('satır ekran okuyucuda dokunulabilir düğme olarak okunur', (
    t,
  ) async {
    final handle = t.ensureSemantics();
    final h = await open(t, archived: [summary('x', name: 'Eski')]);
    final node = t.getSemantics(find.text('Eski'));
    final data = node.getSemanticsData();
    expect(data.hasAction(SemanticsAction.tap), isTrue);
    expect(data.flagsCollection.isButton, isTrue);
    expect(data.label, contains('Eski'));
    expect(data.label, contains(l.archiveLastStage(l.teamStageDevelop)));
    await h.dispose(t);
    handle.dispose();
  });

  testWidgets('boş durum tek satır', (t) async {
    final h = await open(t);
    expect(find.text(l.archiveEmpty), findsOneWidget);
    await h.dispose(t);
  });

  testWidgets('hata: LoadFailure, yenile yeniden ister', (t) async {
    final h = await open(t, archivedFailure: const Unreachable());
    expect(find.text(l.unexpectedError('projects-archive')), findsOneWidget);
    expect(h.team.archivedCalls, 1);
    h.team.archivedFailure = null;
    h.team.archivedProjects = [summary('geri', name: 'Geldi')];
    await t.tap(find.text(l.refresh));
    await t.pumpAndSettle();
    expect(h.team.archivedCalls, 2);
    expect(find.text('Geldi'), findsOneWidget);
    await h.dispose(t);
  });

  testWidgets('390 dp ve metin ölçeği 2.0: taşma yok', (t) async {
    final h = await open(
      t,
      archived: [
        summary(
          'uzun',
          name: 'Çok uzun bir proje adı ' * 4,
          idea: 'Uzun bir fikir cümlesi ' * 10,
          archivedAt: DateTime.utc(2026, 11, 28),
          stage: TeamStage.review,
        ),
      ],
    );
    t.platformDispatcher.textScaleFactorTestValue = 2;
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
    t.platformDispatcher.clearTextScaleFactorTestValue();
    await h.dispose(t);
  });
}
