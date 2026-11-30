import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:founder_os/app/app.dart';
import 'package:founder_os/domain/ideas/idea.dart';
import 'package:founder_os/domain/ideas/idea_repository.dart';
import 'package:founder_os/domain/ideas/idea_status.dart';
import 'package:founder_os/l10n/app_localizations.dart';
import 'package:founder_os/presentation/brief/agent_bridge.dart';
import 'package:founder_os/presentation/common/clock_provider.dart';
import 'package:founder_os/presentation/ideas/idea_providers.dart';
import 'package:founder_os/presentation/evidence/evidence_providers.dart';

import '../../support/fake_evidence.dart';
import '../../support/app_harness.dart';

/// İlk `watchLists` çağrısı hata verir, sonrakiler gerçek depoya gider.
class _FlakyRepo implements IdeaRepository {
  _FlakyRepo(this._inner);

  final IdeaRepository _inner;
  int watchCalls = 0;

  @override
  Stream<IdeaLists> watchLists() => watchCalls++ == 0
      ? Stream.error(StateError('disk okunamadı'))
      : _inner.watchLists();

  @override
  Future<Idea> capture({
    required String title,
    String pitch = '',
    required Importance importance,
  }) => _inner.capture(title: title, pitch: pitch, importance: importance);

  @override
  Future<IdeaLists> lists() => _inner.lists();

  @override
  Stream<Idea?> watchIdea(String id) => _inner.watchIdea(id);

  @override
  Stream<List<IdeaEvent>> watchHistory(String ideaId) =>
      _inner.watchHistory(ideaId);

  @override
  Stream<IdeaDecision?> watchDecision(String ideaId) =>
      _inner.watchDecision(ideaId);

  @override
  Future<Idea> setImportance(String ideaId, Importance importance) =>
      _inner.setImportance(ideaId, importance);

  @override
  Future<GateOutcome> startResearch(
    String ideaId, {
    String? overrideReason,
    IdeaStatus? expectedStatus,
  }) => _inner.startResearch(
    ideaId,
    overrideReason: overrideReason,
    expectedStatus: expectedStatus,
  );

  @override
  Future<GateOutcome> decide(
    String ideaId, {
    required Verdict verdict,
    required String rationale,
    String? rejectedAlternative,
    DateTime? revisitAt,
    String? overrideReason,
    IdeaStatus? expectedStatus,
  }) => _inner.decide(
    ideaId,
    verdict: verdict,
    rationale: rationale,
    rejectedAlternative: rejectedAlternative,
    revisitAt: revisitAt,
    overrideReason: overrideReason,
    expectedStatus: expectedStatus,
  );

  @override
  Future<Idea> reopen(
    String ideaId, {
    required String reason,
    IdeaStatus? expectedStatus,
  }) => _inner.reopen(ideaId, reason: reason, expectedStatus: expectedStatus);
}

void main() {
  final l = lookupAppLocalizations(const Locale('tr'));

  testWidgets('Fikirler yüklenemezse tek satır uyarı ve Yenile; Yenile '
      'listeyi yeniden okur', (tester) async {
    final h = AppHarness(DateTime.utc(2026, 12, 1, 12));
    await h.repo.capture(title: 'Kurtarılan fikir', importance: Importance.low);
    final repo = _FlakyRepo(h.repo);
    tester.view.physicalSize = const Size(780, 1688);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        // Riverpod'un kendi yeniden denemesi kapalı: Yenile'yi sınıyoruz.
        retry: (_, _) => null,
        overrides: [
          clockProvider.overrideWithValue(h.clock),
          ideaRepositoryProvider.overrideWithValue(repo),
          evidenceRepositoryProvider.overrideWithValue(
            FakeEvidenceRepository(),
          ),
          agentBridgeProvider.overrideWithValue(h.bridge),
        ],
        child: const FounderOsApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text(l.unexpectedError('ideas-load')), findsOneWidget);
    expect(find.text('Kurtarılan fikir'), findsNothing);

    await tester.tap(find.text(l.refresh));
    await tester.pumpAndSettle();

    expect(find.text(l.unexpectedError('ideas-load')), findsNothing);
    expect(find.text('Kurtarılan fikir'), findsOneWidget);
    expect(repo.watchCalls, 2);

    await h.dispose(tester);
  });
}
