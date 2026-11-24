import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:founder_os/domain/ideas/idea.dart';
import 'package:founder_os/domain/ideas/idea_repository.dart';
import 'package:founder_os/domain/ideas/idea_status.dart';
import 'package:founder_os/l10n/app_localizations.dart';
import 'package:founder_os/presentation/common/load_failure.dart';
import 'package:founder_os/presentation/ideas/capture_sheet.dart';
import 'package:founder_os/presentation/ideas/idea_providers.dart';

import '../../support/app_harness.dart';
import '../../support/pump_app.dart';

final _now = DateTime.utc(2026, 12, 1, 12);
final _titleField = find.byKey(const ValueKey('capture-title'));

FilledButton _submit(WidgetTester t, AppLocalizations l) =>
    t.widget<FilledButton>(
      find.ancestor(
        of: find.text(l.captureSubmit),
        matching: find.byType(FilledButton),
      ),
    );

Future<void> _openSheet(WidgetTester t, AppLocalizations l) async {
  await t.tap(find.byTooltip(l.navCapture));
  await t.pumpAndSettle();
}

void main() {
  final l = lookupAppLocalizations(const Locale('tr'));

  testWidgets('yakalama: başlık odakta açılır; Havuza at ile fikir havuza '
      'düşer', (tester) async {
    final h = AppHarness(_now);
    await h.pump(tester);
    await _openSheet(tester, l);

    final field = tester.widget<TextField>(_titleField);
    expect(field.focusNode!.hasFocus, isTrue);

    await tester.enterText(_titleField, 'Not uygulamasına sesli özet');
    await tester.pump();
    await tester.tap(find.text(l.captureSubmit));
    await tester.pumpAndSettle();

    expect(find.text(l.captureTitle), findsNothing);
    expect(find.text('Not uygulamasına sesli özet'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('counter-pool')),
        matching: find.text('1'),
      ),
      findsOneWidget,
    );

    await h.dispose(tester);
  });

  testWidgets('yakalama: yalnız boşluk başlıkta Havuza at pasif; 120 '
      'karakterden fazlası yazılmaz', (tester) async {
    final h = AppHarness(_now);
    await h.pump(tester);
    await _openSheet(tester, l);

    expect(_submit(tester, l).onPressed, isNull);

    await tester.enterText(_titleField, '   ');
    await tester.pump();
    expect(_submit(tester, l).onPressed, isNull);

    await tester.enterText(_titleField, 'a' * 130);
    await tester.pump();
    expect(tester.widget<TextField>(_titleField).controller!.text.length, 120);
    expect(_submit(tester, l).onPressed, isNotNull);

    await h.dispose(tester);
  });

  testWidgets('yakalama: klavyedeki Bitti geçerli başlıkla havuza atar', (
    tester,
  ) async {
    final h = AppHarness(_now);
    await h.pump(tester);
    await _openSheet(tester, l);

    await tester.enterText(_titleField, 'Klavyeden fikir');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();

    expect(find.text(l.captureTitle), findsNothing);
    expect(find.text('Klavyeden fikir'), findsOneWidget);

    await h.dispose(tester);
  });

  testWidgets('yakalama: Açıklama ekle alanı açar; açıklama kaydedilir', (
    tester,
  ) async {
    final h = AppHarness(_now);
    await h.pump(tester);
    await _openSheet(tester, l);

    expect(find.byKey(const ValueKey('capture-pitch')), findsNothing);
    await tester.tap(find.text(l.captureAddPitch));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('capture-pitch')), findsOneWidget);

    await tester.enterText(_titleField, 'Açıklamalı fikir');
    await tester.enterText(
      find.byKey(const ValueKey('capture-pitch')),
      'Tek cümle',
    );
    await tester.tap(find.text(l.importanceHigh));
    await tester.tap(find.text(l.captureSubmit));
    await tester.pumpAndSettle();

    final pool = (await h.repo.lists()).pool;
    expect(pool.single.pitch, 'Tek cümle');
    expect(pool.single.importance.name, 'high');
    expect(find.text('Tek cümle'), findsOneWidget);

    await h.dispose(tester);
  });

  testWidgets('yakalama: Vazgeç sayfayı kapatır, hiçbir şey yazılmaz', (
    tester,
  ) async {
    final h = AppHarness(_now);
    await h.pump(tester);
    await _openSheet(tester, l);

    await tester.enterText(_titleField, 'Yazılmayacak');
    await tester.tap(find.text(l.cancel));
    await tester.pumpAndSettle();

    expect(find.text(l.captureTitle), findsNothing);
    expect((await h.repo.lists()).isEmpty, isTrue);

    await h.dispose(tester);
  });

  testWidgets('capture: beklenmeyen hata LoadFailure ve Yenile gösterir', (
    tester,
  ) async {
    final repo = _ThrowingRepository();
    await pumpApp(
      tester,
      const CaptureSheet(),
      overrides: [ideaRepositoryProvider.overrideWithValue(repo)],
    );
    await tester.enterText(_titleField, 'Not uygulamasına sesli özet');
    await tester.pump();
    await tester.tap(find.text(l.captureSubmit));
    await tester.pumpAndSettle();

    expect(repo.calls, 1);
    expect(find.byType(LoadFailure), findsOneWidget);
    expect(find.text(l.unexpectedError('capture')), findsOneWidget);
    expect(find.text(l.refresh), findsOneWidget);
    // Düğme yeniden etkin; yazı korunur.
    expect(_submit(tester, l).onPressed, isNotNull);

    await tester.tap(find.text(l.refresh));
    await tester.pumpAndSettle();
    expect(find.byType(LoadFailure), findsNothing);
    expect(find.text('Not uygulamasına sesli özet'), findsOneWidget);
  });
}

/// `capture` her çağrıda `StateError` (bir `Error`) atar.
class _ThrowingRepository implements IdeaRepository {
  int calls = 0;

  @override
  Future<Idea> capture({
    required String title,
    String pitch = '',
    required Importance importance,
  }) async {
    calls++;
    throw StateError('disk');
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError(invocation.memberName.toString());
}
