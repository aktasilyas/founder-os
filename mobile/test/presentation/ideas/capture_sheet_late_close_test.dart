import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:founder_os/domain/ideas/idea.dart';
import 'package:founder_os/domain/ideas/idea_errors.dart';
import 'package:founder_os/domain/ideas/idea_repository.dart';
import 'package:founder_os/domain/ideas/idea_status.dart';
import 'package:founder_os/l10n/app_localizations.dart';
import 'package:founder_os/presentation/ideas/capture_sheet.dart';
import 'package:founder_os/presentation/ideas/idea_providers.dart';

import '../../support/late_close_harness.dart';

final _now = DateTime.utc(2026, 12, 1, 12);

/// ALPHA-A3b: kayıt sürerken kapatılan yakalama sayfası, kayıt geç bitince
/// alttaki ekranı kapatmaz ve yönlendirme yapmaz.
void main() {
  final l = lookupAppLocalizations(const Locale('tr'));

  Idea saved() => Idea(
    id: 'i1',
    title: 'Geç fikir',
    pitch: '',
    importance: Importance.medium,
    status: IdeaStatus.pool,
    revisitAt: null,
    createdAt: _now,
    pooledAt: _now,
    researchStartedAt: null,
    decidedAt: null,
  );

  Future<_GatedIdeas> open(WidgetTester tester) async {
    final repo = _GatedIdeas();
    await pumpBelowScreen(
      tester,
      overrides: [ideaRepositoryProvider.overrideWithValue(repo)],
    );
    unawaited(showCaptureSheet(belowContext(tester)));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('capture-title')),
      'Geç fikir',
    );
    await tester.pump();
    await tester.tap(find.text(l.captureSubmit));
    await tester.pump();
    expect(repo.calls, 1);
    return repo;
  }

  final finishes = <String, void Function(Completer<Idea>)>{
    'başarı': (g) => g.complete(saved()),
    'bulunamadı': (g) => g.completeError(const NotFoundError('i1')),
    'beklenmeyen hata': (g) => g.completeError(StateError('disk')),
  };

  for (final MapEntry(key: name, value: finish) in finishes.entries) {
    testWidgets('$name: kapanış animasyonunda geç biten kayıt alttaki ekranı '
        'kapatmaz', (tester) async {
      final repo = await open(tester);
      await closeMidAnimation(tester, CaptureSheet);
      finish(repo.gate);
      await tester.pumpAndSettle();
      expectBelowIntact(tester);
    });

    testWidgets('$name: sayfa söküldükten sonra geç biten kayıt alttaki '
        'ekranı kapatmaz', (tester) async {
      final repo = await open(tester);
      await closeFully(tester, CaptureSheet);
      finish(repo.gate);
      await tester.pumpAndSettle();
      expectBelowIntact(tester);
    });
  }

  testWidgets('Vazgeç kayıt beklerken pasif', (tester) async {
    final repo = await open(tester);
    final cancel = find.ancestor(
      of: find.text(l.cancel),
      matching: find.byType(TextButton),
    );
    expect(tester.widget<TextButton>(cancel).onPressed, isNull);

    repo.gate.complete(saved());
    await tester.pumpAndSettle();
    expectBelowIntact(tester);
  });
}

/// `capture` testin tamamladığı [gate]'i bekler.
class _GatedIdeas implements IdeaRepository {
  final gate = Completer<Idea>();
  int calls = 0;

  @override
  Future<Idea> capture({
    required String title,
    String pitch = '',
    required Importance importance,
  }) {
    calls++;
    return gate.future;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError(invocation.memberName.toString());
}
