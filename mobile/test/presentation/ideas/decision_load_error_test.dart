import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:founder_os/domain/ideas/idea.dart';
import 'package:founder_os/domain/ideas/idea_repository.dart';
import 'package:founder_os/domain/ideas/idea_status.dart';
import 'package:founder_os/l10n/app_localizations.dart';
import 'package:founder_os/presentation/common/app_buttons.dart';
import 'package:founder_os/presentation/common/clock_provider.dart';
import 'package:founder_os/presentation/common/stale_notice.dart';
import 'package:founder_os/presentation/ideas/decided_ideas_screen.dart';
import 'package:founder_os/presentation/ideas/decision_screen.dart';
import 'package:founder_os/presentation/ideas/idea_providers.dart';
import 'package:founder_os/presentation/ideas/widgets/verdict_selector.dart';
import 'package:founder_os/presentation/theme/app_theme.dart';
import 'package:founder_os/presentation/evidence/evidence_providers.dart';

import '../../support/fake_evidence.dart';
import '../../support/fixed_clock.dart';

final _now = DateTime.utc(2026, 12, 1, 12);

final _idea = Idea(
  id: 'x',
  title: 'Kurtarılan fikir',
  pitch: '',
  importance: Importance.medium,
  status: IdeaStatus.researching,
  revisitAt: null,
  createdAt: _now,
  pooledAt: _now,
  researchStartedAt: _now,
  decidedAt: null,
);

/// İlk aboneliği `first`, sonrakileri `then` verir; abonelikleri sayar.
class _Repo implements IdeaRepository {
  _Repo({this.ideaFirst, this.listsFirst});

  final Stream<Idea?> Function()? ideaFirst;
  final Stream<IdeaLists> Function()? listsFirst;
  int ideaCalls = 0;
  int listsCalls = 0;

  @override
  Stream<Idea?> watchIdea(String id) => ideaCalls++ == 0 && ideaFirst != null
      ? ideaFirst!()
      : Stream.value(_idea);

  @override
  Stream<IdeaLists> watchLists() => listsCalls++ == 0 && listsFirst != null
      ? listsFirst!()
      : Stream.value(IdeaLists(const [], const [], const []));

  @override
  Stream<IdeaDecision?> watchDecision(String ideaId) => Stream.value(null);

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError(invocation.memberName.toString());
}

Future<void> _pump(WidgetTester t, Widget screen, IdeaRepository repo) async {
  await t.pumpWidget(
    ProviderScope(
      // Riverpod'un kendi yeniden denemesi kapalı: Yenile'yi sınıyoruz.
      retry: (_, _) => null,
      overrides: [
        ideaRepositoryProvider.overrideWithValue(repo),
        evidenceRepositoryProvider.overrideWithValue(FakeEvidenceRepository()),
        clockProvider.overrideWithValue(FixedClock(_now)),
      ],
      child: MaterialApp(
        locale: const Locale('tr'),
        supportedLocales: const [Locale('tr')],
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        theme: buildAppTheme(),
        home: screen,
      ),
    ),
  );
  await t.pumpAndSettle();
}

void main() {
  final l = lookupAppLocalizations(const Locale('tr'));

  testWidgets('A9: fikir yüklenemezse uyarı ve Yenile; Yenile yeniden okur', (
    tester,
  ) async {
    final repo = _Repo(ideaFirst: () => Stream.error(StateError('disk')));
    await _pump(tester, const DecisionScreen(ideaId: 'x'), repo);

    expect(find.text(l.unexpectedError('decision-load')), findsOneWidget);
    expect(find.byType(VerdictSelector), findsNothing);
    expect(find.widgetWithText(PrimaryButton, l.decisionSubmit), findsNothing);

    await tester.tap(find.text(l.refresh));
    await tester.pumpAndSettle();

    expect(find.text(l.unexpectedError('decision-load')), findsNothing);
    expect(find.text('Kurtarılan fikir'), findsOneWidget);
    expect(find.byType(VerdictSelector), findsOneWidget);
    expect(repo.ideaCalls, 2);
  });

  testWidgets('A9: fikir yoksa (silinmiş) bayat durum uyarısı görünür', (
    tester,
  ) async {
    final repo = _Repo(ideaFirst: () => Stream.value(null));
    await _pump(tester, const DecisionScreen(ideaId: 'x'), repo);

    expect(find.byType(StaleNotice), findsOneWidget);
    expect(find.text(l.staleIdea), findsOneWidget);
    expect(find.byType(VerdictSelector), findsNothing);

    await tester.tap(find.text(l.refresh));
    await tester.pumpAndSettle();
    expect(find.byType(StaleNotice), findsNothing);
    expect(find.byType(VerdictSelector), findsOneWidget);
  });

  testWidgets('A10: liste yüklenemezse uyarı ve Yenile; Yenile yeniden okur', (
    tester,
  ) async {
    final repo = _Repo(listsFirst: () => Stream.error(StateError('disk')));
    await _pump(tester, const DecidedIdeasScreen(), repo);

    expect(find.text(l.unexpectedError('decided-load')), findsOneWidget);
    expect(find.text(l.emptyDecided), findsNothing);

    await tester.tap(find.text(l.refresh));
    await tester.pumpAndSettle();

    expect(find.text(l.unexpectedError('decided-load')), findsNothing);
    expect(find.text(l.emptyDecided), findsOneWidget);
    expect(repo.listsCalls, 2);
  });
}
