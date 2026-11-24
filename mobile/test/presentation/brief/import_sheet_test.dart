import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:founder_os/app/router.dart';
import 'package:founder_os/domain/brief/brief_repository.dart';
import 'package:founder_os/domain/brief/brief_validation.dart';
import 'package:founder_os/domain/ideas/idea.dart';
import 'package:founder_os/domain/ideas/idea_repository.dart';
import 'package:founder_os/domain/ideas/idea_status.dart';
import 'package:founder_os/l10n/app_localizations.dart';
import 'package:founder_os/presentation/brief/agent_bridge.dart';
import 'package:founder_os/presentation/brief/brief_card.dart';
import 'package:founder_os/presentation/brief/import_flow.dart';
import 'package:founder_os/presentation/brief/import_sheet.dart';
import 'package:founder_os/presentation/ideas/idea_detail_screen.dart';
import 'package:founder_os/presentation/ideas/ideas_screen.dart';

import '../../support/app_harness.dart';
import '../../support/brief_fixture.dart';

final _now = DateTime(2026, 11, 24, 12).toUtc();

/// Araştırmadaki bir fikir (bekleme süresi dolmuş); [second] verilirse ikinci
/// fikir de K1 aşılarak araştırmaya alınır.
Future<(AppHarness, Idea, Idea?)> _researching({String? second}) async {
  final h = AppHarness(_now.subtract(const Duration(hours: 26)));
  final idea = await h.repo.capture(
    title: 'Kalem SDK',
    importance: Importance.high,
  );
  final other = second == null
      ? null
      : await h.repo.capture(title: second, importance: Importance.low);
  h.clock.advance(const Duration(hours: 25));
  expect(await h.repo.startResearch(idea.id), isA<Applied>());
  if (other != null) {
    expect(
      await h.repo.startResearch(other.id, overrideReason: 'İkisi birden'),
      isA<Applied>(),
    );
  }
  h.clock.advance(const Duration(hours: 1));
  return (h, idea, other);
}

Future<void> _openDetail(WidgetTester tester, String ideaId) async {
  unawaited(
    ProviderScope.containerOf(tester.element(find.byType(IdeasScreen)))
        .read(routerProvider)
        .push('/fikir/$ideaId'),
  );
  await tester.pumpAndSettle();
}

Finder _inSheet(Finder f) =>
    find.descendant(of: find.byType(ImportSheet), matching: f);

Future<void> _tap(WidgetTester tester, Finder f) async {
  await tester.ensureVisible(f);
  await tester.tap(f);
  await tester.pumpAndSettle();
}

/// Detayı açar, A5'teki "İçe aktar" ile A6'yı açar.
Future<void> _openSheet(WidgetTester tester, AppHarness h, Idea idea) async {
  await h.pump(tester);
  await _openDetail(tester, idea.id);
  await _tap(tester, find.text(l10n.importAction));
  expect(find.byType(ImportSheet), findsOneWidget);
}

final l10n = lookupAppLocalizations(const Locale('tr'));

Future<BriefRecord?> _current(WidgetTester tester, AppHarness h, String id) =>
    tester.runAsync<BriefRecord?>(() => h.briefs.current(id));

void main() {
  final l = l10n;

  testWidgets(
    'panodan: ajanın tüm yanıtı yapıştırılınca dosya içe alınır ve kart '
    'bekleyen duruma geçer',
    (tester) async {
      final (h, idea, _) = await _researching();
      h.bridge.clipboard = agentReply(briefJson(idea.id));
      await _openSheet(tester, h, idea);

      expect(_inSheet(find.text(l.importSheetTitle)), findsOneWidget);
      await _tap(tester, _inSheet(find.text(l.importFromClipboard)));

      expect(find.byType(ImportSheet), findsNothing);
      expect(find.text(l.importDone), findsOneWidget);
      expect(find.byType(IdeaDetailScreen), findsOneWidget);
      expect(find.byType(BriefStepsCard), findsNothing);
      expect(find.text(l.briefTagSuggested), findsOneWidget);
      final record = await _current(tester, h, idea.id);
      expect(record?.status, BriefStatus.pending);
      expect(record?.via, ImportVia.clipboard);

      await h.dispose(tester);
    },
  );

  testWidgets(
    'panodan: şema hataları kutuda yol ve mesajla; Hataları kopyala §5.3 '
    'metnini panoya koyar',
    (tester) async {
      final (h, idea, _) = await _researching();
      h.bridge.clipboard = agentReply(briefJsonWithTwoIssues(idea.id));
      await _openSheet(tester, h, idea);
      await _tap(tester, _inSheet(find.text(l.importFromClipboard)));

      expect(find.byType(ImportSheet), findsOneWidget);
      expect(_inSheet(find.text(l.briefIssuesTitle(2))), findsOneWidget);
      expect(_inSheet(find.text('competitors.0.sourceUrl')), findsOneWidget);
      expect(_inSheet(find.text(msgSourceUrl)), findsOneWidget);
      expect(_inSheet(find.text('recommendation.rationale')), findsOneWidget);
      expect(_inSheet(find.text('Öneri gerekçesi boş olamaz')), findsOneWidget);
      expect(_inSheet(find.text(l.briefIssuesHint)), findsOneWidget);
      expect(await _current(tester, h, idea.id), isNull);

      await _tap(tester, _inSheet(find.text(l.copyIssues)));
      expect(
        h.bridge.copied.last,
        'Founder OS araştırma dosyası doğrulamadan geçmedi (2 hata). Düzeltip '
        'JSON bloğunu yeniden ver:\n'
        '- competitors.0.sourceUrl: Kaynak linki http(s) ile başlayan tam bir '
        'adres olmalı\n'
        '- recommendation.rationale: Öneri gerekçesi boş olamaz',
      );
      expect(find.text(l.copied), findsOneWidget);

      await h.dispose(tester);
    },
  );

  testWidgets('Yeniden dene son yöntemi tekrar çalıştırır', (tester) async {
    final (h, idea, _) = await _researching();
    h.bridge.clipboard = agentReply(briefJsonWithTwoIssues(idea.id));
    await _openSheet(tester, h, idea);
    await _tap(tester, _inSheet(find.text(l.importFromClipboard)));
    expect(_inSheet(find.text(l.briefIssuesTitle(2))), findsOneWidget);
    expect(h.bridge.clipboardReads, 1);

    h.bridge.clipboard = agentReply(briefJson(idea.id));
    await _tap(tester, _inSheet(find.text(l.retry)));

    expect(h.bridge.clipboardReads, 2);
    expect(h.bridge.pickCount, 0);
    expect(find.byType(ImportSheet), findsNothing);
    expect(find.text(l.importDone), findsOneWidget);
    expect((await _current(tester, h, idea.id))?.status, BriefStatus.pending);

    await h.dispose(tester);
  });

  testWidgets('dosya seçiminden vazgeçmek Yeniden dene hedefini ve vurguyu '
      'değiştirmez', (tester) async {
    final (h, idea, _) = await _researching();
    h.bridge.clipboard = agentReply(briefJsonWithTwoIssues(idea.id));
    await _openSheet(tester, h, idea);
    await _tap(tester, _inSheet(find.text(l.importFromClipboard)));
    expect(_inSheet(find.text(l.briefIssuesTitle(2))), findsOneWidget);

    bool selected(String label) => tester
        .widget<Semantics>(
          find
              .ancestor(
                of: _inSheet(find.text(label)),
                matching: find.byWidgetPredicate(
                  (w) => w is Semantics && w.properties.selected != null,
                ),
              )
              .first,
        )
        .properties
        .selected!;
    expect(selected(l.importFromClipboard), isTrue);

    h.bridge.picked = null;
    await _tap(tester, _inSheet(find.text(l.importPickFile)));
    expect(h.bridge.pickCount, 1);
    expect(_inSheet(find.text(l.briefIssuesTitle(2))), findsOneWidget);
    expect(selected(l.importFromClipboard), isTrue);
    expect(selected(l.importPickFile), isFalse);

    await _tap(tester, _inSheet(find.text(l.retry)));
    expect(h.bridge.clipboardReads, 2);
    expect(h.bridge.pickCount, 1);

    await h.dispose(tester);
  });

  testWidgets('boş pano, blok yok, bozuk JSON, büyük dosya tek satırlık hata '
      'verir', (tester) async {
    final (h, idea, _) = await _researching();
    await _openSheet(tester, h, idea);

    final big = '{"a": "${'x' * (1024 * 1024)}"}';
    final clipboardCases = <(String?, String)>[
      (null, l.importClipboardEmpty),
      ('   ', l.importEmpty),
      ('Araştırma bitti, dosya yok.', l.importNoJsonBlock),
      ('Yanıt:\n```json\n{"ideaId": \n```', l.importInvalidJson),
      (big, l.importTooLarge),
    ];
    for (final (text, message) in clipboardCases) {
      h.bridge.clipboard = text;
      await _tap(tester, _inSheet(find.text(l.importFromClipboard)));
      expect(
        _inSheet(find.text(message)),
        findsOneWidget,
        reason: 'pano: ${text?.substring(0, text.length.clamp(0, 30))}',
      );
      expect(_inSheet(find.text(l.copyIssues)), findsNothing);
    }

    h.bridge.pickTooLarge = true;
    await _tap(tester, _inSheet(find.text(l.importPickFile)));
    expect(_inSheet(find.text(l.importTooLarge)), findsOneWidget);

    h.bridge
      ..pickTooLarge = false
      ..pickUnreadable = true;
    await _tap(tester, _inSheet(find.text(l.importPickFile)));
    expect(_inSheet(find.text(l.importFileUnreadable)), findsOneWidget);

    expect(await _current(tester, h, idea.id), isNull);
    await h.dispose(tester);
  });

  testWidgets('dosya seç: seçilen dosya içe alınır; vazgeçilirse hiçbir şey '
      'olmaz', (tester) async {
    final (h, idea, _) = await _researching();
    await _openSheet(tester, h, idea);

    h.bridge.picked = null;
    await _tap(tester, _inSheet(find.text(l.importPickFile)));
    expect(h.bridge.pickCount, 1);
    expect(find.byType(ImportSheet), findsOneWidget);
    expect(find.text(l.importDone), findsNothing);
    expect(await _current(tester, h, idea.id), isNull);

    // BOM'lu düz JSON dosyası (PowerShell 5.1).
    h.bridge.picked = PickedFile(
      'brief.json',
      '\uFEFF${jsonEncode(briefJson(idea.id))}',
    );
    await _tap(tester, _inSheet(find.text(l.importPickFile)));
    expect(find.byType(ImportSheet), findsNothing);
    expect(find.text(l.importDone), findsOneWidget);
    final record = await _current(tester, h, idea.id);
    expect(record?.status, BriefStatus.pending);
    expect(record?.via, ImportVia.file);

    await h.dispose(tester);
  });

  testWidgets('başka fikrin dosyası o fikre yönlendirir', (tester) async {
    final (h, idea, other) = await _researching(second: 'Fabric bekçisi');
    h.bridge.clipboard = agentReply(briefJson(other!.id));
    await _openSheet(tester, h, idea);
    await _tap(tester, _inSheet(find.text(l.importFromClipboard)));

    expect(find.byType(ImportSheet), findsNothing);
    expect(find.text(l.importDone), findsOneWidget);
    final detail = tester.widget<IdeaDetailScreen>(
      find.byType(IdeaDetailScreen).last,
    );
    expect(detail.ideaId, other.id);
    expect(
      find.descendant(
        of: find.byType(IdeaDetailScreen).last,
        matching: find.text('Fabric bekçisi'),
      ),
      findsOneWidget,
    );
    expect(find.text(l.briefTagSuggested), findsOneWidget);

    final otherRecord = await _current(tester, h, other.id);
    expect(otherRecord?.ideaId, other.id);
    expect(otherRecord?.status, BriefStatus.pending);
    expect(await _current(tester, h, idea.id), isNull);

    // Geri: açık olan fikrin adımlar kartı yerinde.
    await _tap(tester, find.byTooltip(l.back).last);
    expect(find.byType(BriefStepsCard), findsOneWidget);

    await h.dispose(tester);
  });

  testWidgets('araştırmada olmayan fikrin dosyası ideaId hatası verir', (
    tester,
  ) async {
    final (h, idea, _) = await _researching();
    final pooled = await h.repo.capture(
      title: 'Havuzdaki',
      importance: Importance.low,
    );
    h.bridge.clipboard = jsonEncode(briefJson(pooled.id));
    await _openSheet(tester, h, idea);
    await _tap(tester, _inSheet(find.text(l.importFromClipboard)));

    expect(_inSheet(find.text(l.briefIssuesTitle(1))), findsOneWidget);
    expect(_inSheet(find.text('ideaId')), findsOneWidget);
    expect(_inSheet(find.text(msgNotResearching)), findsOneWidget);

    await h.dispose(tester);
  });

  testWidgets('başlangıç sonucu: paylaşım hatası sayfada tek satır; '
      'Yeniden dene yok', (tester) async {
    final (h, idea, _) = await _researching();
    await h.pump(tester);
    await _openDetail(tester, idea.id);
    unawaited(
      showImportSheet(
        tester.element(find.byType(IdeaDetailScreen)),
        initial: const ImportFailed(ShareUnreadable()),
      ),
    );
    await tester.pumpAndSettle();

    expect(_inSheet(find.text(l.importShareUnreadable)), findsOneWidget);
    expect(_inSheet(find.text(l.retry)), findsNothing);

    await _tap(tester, find.byTooltip(l.close));
    expect(find.byType(ImportSheet), findsNothing);
    await h.dispose(tester);
  });

  test('issuesForAgent kök hatada yolu yazmaz', () {
    expect(
      issuesForAgent(l, const [BriefIssue('', 'Nesne olmalı')]),
      'Founder OS araştırma dosyası doğrulamadan geçmedi (1 hata). Düzeltip '
      'JSON bloğunu yeniden ver:\n'
      '- Nesne olmalı',
    );
  });
}
