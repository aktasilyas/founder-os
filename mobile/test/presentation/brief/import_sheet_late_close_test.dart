import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:founder_os/domain/brief/brief_repository.dart';
import 'package:founder_os/domain/brief/brief_validation.dart';
import 'package:founder_os/l10n/app_localizations.dart';
import 'package:founder_os/presentation/brief/agent_bridge.dart';
import 'package:founder_os/presentation/brief/brief_providers.dart';
import 'package:founder_os/presentation/brief/import_sheet.dart';

import '../../support/brief_fixture.dart';
import '../../support/fake_agent_bridge.dart';
import '../../support/late_close_harness.dart';

/// ALPHA-A3b: içe aktarma sürerken kapatılan sayfa, aktarma geç bitince
/// alttaki ekranı kapatmaz ve fikre yönlendirmez; başarı bildirimi yine
/// görünür (veri değişti).
void main() {
  final l = lookupAppLocalizations(const Locale('tr'));

  Future<(_GatedBriefs, FakeAgentBridge)> open(WidgetTester tester) async {
    final briefs = _GatedBriefs();
    final bridge = FakeAgentBridge(clipboard: agentReply(briefJson('i1')));
    addTearDown(bridge.dispose);
    await pumpBelowScreen(
      tester,
      overrides: [
        briefRepositoryProvider.overrideWithValue(briefs),
        agentBridgeProvider.overrideWithValue(bridge),
      ],
    );
    unawaited(showImportSheet(belowContext(tester)));
    await tester.pumpAndSettle();
    await tester.tap(find.text(l.importFromClipboard));
    await tester.pump();
    await tester.pump();
    expect(briefs.calls, 1);
    return (briefs, bridge);
  }

  Future<void> lateDone(
    WidgetTester tester,
    Future<void> Function(WidgetTester, Type) close,
  ) async {
    final (briefs, _) = await open(tester);
    await close(tester, ImportSheet);
    briefs.gate.complete(const Submitted('s1', 'i1'));
    await tester.pumpAndSettle();
    expectBelowIntact(tester);
    expect(find.text('idea i1'), findsNothing);
    expect(find.text(l.importDone), findsOneWidget);
  }

  testWidgets('başarı: kapanış animasyonunda geç biten aktarma alttaki '
      'ekranı kapatmaz, yönlendirmez; bildirim görünür', (tester) async {
    await lateDone(tester, closeMidAnimation);
  });

  testWidgets('başarı: sayfa söküldükten sonra geç biten aktarma alttaki '
      'ekranı kapatmaz, yönlendirmez; bildirim görünür', (tester) async {
    await lateDone(tester, closeFully);
  });

  final failures = <String, void Function(Completer<SubmitResult>)>{
    'şema hatası': (g) => g.complete(
      const SubmitRejected([BriefIssue('ideaId', 'Fikir bulunamadı')]),
    ),
    'beklenmeyen hata': (g) => g.completeError(StateError('disk')),
  };

  for (final MapEntry(key: name, value: finish) in failures.entries) {
    testWidgets('$name: kapanış animasyonunda geç biten aktarma alttaki '
        'ekranı kapatmaz', (tester) async {
      final (briefs, _) = await open(tester);
      await closeMidAnimation(tester, ImportSheet);
      finish(briefs.gate);
      await tester.pumpAndSettle();
      expectBelowIntact(tester);
      expect(find.text(l.importDone), findsNothing);
    });

    testWidgets('$name: sayfa söküldükten sonra geç biten aktarma alttaki '
        'ekranı kapatmaz', (tester) async {
      final (briefs, _) = await open(tester);
      await closeFully(tester, ImportSheet);
      finish(briefs.gate);
      await tester.pumpAndSettle();
      expectBelowIntact(tester);
      expect(find.text(l.importDone), findsNothing);
    });
  }

  testWidgets('Kapat aktarma beklerken pasif', (tester) async {
    final (briefs, _) = await open(tester);
    final close = find.ancestor(
      of: find.byTooltip(l.close),
      matching: find.byType(IconButton),
    );
    expect(tester.widget<IconButton>(close).onPressed, isNull);

    briefs.gate.complete(const Submitted('s1', 'i1'));
    await tester.pumpAndSettle();
    expect(find.byType(ImportSheet), findsNothing);
    expect(find.text(l.importDone), findsOneWidget);
  });
}

/// `submit` testin tamamladığı [gate]'i bekler.
class _GatedBriefs implements BriefRepository {
  final gate = Completer<SubmitResult>();
  int calls = 0;

  @override
  Future<SubmitResult> submit(Object? json, {required ImportVia via}) {
    calls++;
    return gate.future;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError(invocation.memberName.toString());
}
