import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:founder_os/domain/brief/brief_repository.dart';
import 'package:founder_os/domain/ideas/idea.dart';
import 'package:founder_os/domain/ideas/idea_status.dart';
import 'package:founder_os/l10n/app_localizations.dart';
import 'package:founder_os/presentation/brief/agent_bridge.dart';
import 'package:founder_os/presentation/brief/import_sheet.dart';
import 'package:founder_os/presentation/ideas/idea_detail_screen.dart';

import '../../support/app_harness.dart';
import '../../support/brief_fixture.dart';

final _now = DateTime(2026, 11, 24, 12).toUtc();

final l = lookupAppLocalizations(const Locale('tr'));

Future<(AppHarness, Idea)> _researching() async {
  final h = AppHarness(_now.subtract(const Duration(hours: 26)));
  final idea = await h.repo.capture(
    title: 'Kalem SDK',
    importance: Importance.high,
  );
  h.clock.advance(const Duration(hours: 25));
  await h.repo.startResearch(idea.id);
  h.clock.advance(const Duration(hours: 1));
  return (h, idea);
}

Finder _inSheet(Finder f) =>
    find.descendant(of: find.byType(ImportSheet), matching: f);

void main() {
  testWidgets('paylaşım: soğuk açılışta gelen metin içe alınır ve fikre '
      'gidilir', (tester) async {
    final (h, idea) = await _researching();
    h.bridge.initial = SharedText(agentReply(briefJson(idea.id)));
    await h.pump(tester);

    final detail = find.byType(IdeaDetailScreen);
    expect(detail, findsOneWidget);
    expect(tester.widget<IdeaDetailScreen>(detail).ideaId, idea.id);
    expect(find.text(l.importDone), findsOneWidget);
    expect(h.bridge.resetCount, 1);
    expect(h.bridge.initial, isNull);
    final record = await tester.runAsync(() => h.briefs.current(idea.id));
    expect(record?.status, BriefStatus.pending);
    expect(record?.via, ImportVia.share);

    await h.dispose(tester);
  });

  testWidgets('paylaşım: çalışırken gelen hatalı dosya içe aktarma sayfasını '
      'hatayla açar', (tester) async {
    final (h, idea) = await _researching();
    await h.pump(tester);
    expect(find.byType(ImportSheet), findsNothing);

    h.bridge.emitShare(
      SharedFile('dosya.json', agentReply(briefJsonWithTwoIssues(idea.id))),
    );
    await tester.pumpAndSettle();

    expect(find.byType(ImportSheet), findsOneWidget);
    expect(_inSheet(find.text(l.briefIssuesTitle(2))), findsOneWidget);
    expect(_inSheet(find.text('competitors.0.sourceUrl')), findsOneWidget);
    expect(_inSheet(find.text(l.retry)), findsNothing);
    expect(h.bridge.resetCount, 1);
    final record = await tester.runAsync(() => h.briefs.current(idea.id));
    expect(record, isNull);

    await h.dispose(tester);
  });

  testWidgets('paylaşım: sınırı aşan ve okunamayan paylaşım tek satırla; '
      'akışa bir kez abone olunur', (tester) async {
    final (h, _) = await _researching();
    await h.pump(tester);
    expect(h.bridge.incomingCalls, 1);

    h.bridge.emitShare(const SharedTooLarge());
    await tester.pumpAndSettle();
    expect(_inSheet(find.text(l.importTooLarge)), findsOneWidget);
    await tester.tap(find.byTooltip(l.close));
    await tester.pumpAndSettle();

    h.bridge.emitShare(const SharedUnreadable());
    await tester.pumpAndSettle();
    expect(_inSheet(find.text(l.importShareUnreadable)), findsOneWidget);
    await tester.tap(find.byTooltip(l.close));
    await tester.pumpAndSettle();

    expect(h.bridge.incomingCalls, 1);
    expect(h.bridge.resetCount, 2);

    await h.dispose(tester);
  });

  testWidgets('paylaşım: araştırmada fikir yokken de içe alma denenir; '
      'ideaId hatası kutuda', (tester) async {
    final h = AppHarness(_now);
    await h.pump(tester);

    h.bridge.emitShare(SharedText(agentReply(briefJson('yok'))));
    await tester.pumpAndSettle();

    expect(find.byType(ImportSheet), findsOneWidget);
    expect(_inSheet(find.text('ideaId')), findsOneWidget);

    await h.dispose(tester);
  });
}
