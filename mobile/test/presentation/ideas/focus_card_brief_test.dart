import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:founder_os/app/app.dart';
import 'package:founder_os/domain/brief/brief_repository.dart';
import 'package:founder_os/domain/ideas/idea_status.dart';
import 'package:founder_os/l10n/app_localizations.dart';
import 'package:founder_os/presentation/brief/agent_bridge.dart';
import 'package:founder_os/presentation/brief/brief_providers.dart';
import 'package:founder_os/presentation/common/clock_provider.dart';
import 'package:founder_os/presentation/common/load_failure.dart';
import 'package:founder_os/presentation/ideas/idea_providers.dart';
import 'package:founder_os/presentation/ideas/widgets/focus_card.dart';
import 'package:founder_os/presentation/evidence/evidence_providers.dart';

import '../../support/fake_evidence.dart';
import '../../support/app_harness.dart';

final _now = DateTime(2026, 11, 24, 12).toUtc();

/// Dosya akışı dışarıdan verilen depo; diğer çağrılar gerçek depoya gider.
class _StreamBriefs implements BriefRepository {
  _StreamBriefs(this.inner);

  final BriefRepository inner;
  final controller = StreamController<BriefRecord?>.broadcast();

  @override
  Stream<BriefRecord?> watchCurrent(String ideaId) => controller.stream;

  @override
  Future<BriefRecord?> current(String ideaId) => inner.current(ideaId);

  @override
  Future<SubmitResult> submit(Object? json, {required ImportVia via}) =>
      inner.submit(json, via: via);

  @override
  Future<BriefRecord> accept(String suggestionId) => inner.accept(suggestionId);

  @override
  Future<BriefRecord> reject(String suggestionId, {required String reason}) =>
      inner.reject(suggestionId, reason: reason);
}

Future<(AppHarness, _StreamBriefs)> _pump(WidgetTester tester) async {
  final h = AppHarness(_now.subtract(const Duration(hours: 26)));
  final idea = await h.repo.capture(
    title: 'Kalem SDK',
    importance: Importance.high,
  );
  h.clock.advance(const Duration(hours: 25));
  await h.repo.startResearch(idea.id);
  final briefs = _StreamBriefs(h.briefs);
  tester.view.physicalSize = const Size(780, 1688);
  tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: [
        clockProvider.overrideWithValue(h.clock),
        ideaRepositoryProvider.overrideWithValue(h.repo),
        evidenceRepositoryProvider.overrideWithValue(FakeEvidenceRepository()),
        briefRepositoryProvider.overrideWithValue(briefs),
        agentBridgeProvider.overrideWithValue(h.bridge),
      ],
      child: const FounderOsApp(),
    ),
  );
  await tester.pumpAndSettle();
  return (h, briefs);
}

Finder _inCard(Finder f) =>
    find.descendant(of: find.byType(FocusCard), matching: f);

void main() {
  final l = lookupAppLocalizations(const Locale('tr'));

  testWidgets('odak kartı: dosya akışı yüklenirken "bekleniyor" ve Ajana ver '
      'görünmez', (tester) async {
    final (h, briefs) = await _pump(tester);

    expect(find.byType(FocusCard), findsOneWidget);
    expect(_inCard(find.text(l.briefWaiting)), findsNothing);
    expect(_inCard(find.text(l.handToAgent)), findsNothing);
    expect(_inCard(find.text(l.decide)), findsOneWidget);

    briefs.controller.add(null);
    await tester.pumpAndSettle();
    expect(_inCard(find.text(l.briefWaiting)), findsOneWidget);
    expect(_inCard(find.text(l.handToAgent)), findsOneWidget);

    await briefs.controller.close();
    await h.dispose(tester);
  });

  testWidgets('odak kartı: dosya akışı hata verirse hata görünür, Ajana ver '
      'görünmez', (tester) async {
    final (h, briefs) = await _pump(tester);

    briefs.controller.addError(StateError('okunamadı'));
    await tester.pumpAndSettle();

    expect(_inCard(find.byType(LoadFailure)), findsOneWidget);
    expect(_inCard(find.text(l.unexpectedError('brief-load'))), findsOne);
    expect(_inCard(find.text(l.briefWaiting)), findsNothing);
    expect(_inCard(find.text(l.handToAgent)), findsNothing);

    await briefs.controller.close();
    await h.dispose(tester);
  });
}
