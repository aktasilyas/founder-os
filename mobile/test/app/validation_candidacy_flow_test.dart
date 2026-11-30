import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:founder_os/app/router.dart';
import 'package:founder_os/domain/brief/brief_repository.dart';
import 'package:founder_os/domain/ideas/idea_repository.dart';
import 'package:founder_os/domain/ideas/idea_status.dart';
import 'package:founder_os/l10n/app_localizations.dart';
import 'package:founder_os/presentation/common/app_buttons.dart';
import 'package:founder_os/presentation/ideas/decision_screen.dart';
import 'package:founder_os/presentation/ideas/idea_detail_screen.dart';
import 'package:founder_os/presentation/ideas/ideas_screen.dart';

import '../support/app_harness.dart';
import '../support/brief_fixture.dart';

// ALPHA-A4 sentetik uçtan uca: fikir yakalanır, araştırılır, dosya kabul
// edilir, kanıt toplanır ve Go kararı fikri doğrulamaya aday yapar. Proje
// kendiliğinden açılmaz. Alpha sprint çıkışının kabul kanıtı.

final _now = DateTime.utc(2026, 12, 1, 9);
const _day = Duration(hours: 24);

/// İki güçlü talep sinyali ve bir şikâyet: aktarımda üç destekleyen kanıt
/// (puan 3 + 3 + 1).
Map<String, Object?> _briefWithEvidence(String ideaId) => briefJson(
  ideaId,
  over: {
    'demandSignals': [
      {
        'sourceUrl': 'https://forum.example.com/t/1',
        'accessedAt': '2026-11-24',
        'claim': 'Ekipler açık fiyat istiyor',
        'strength': 'strong',
      },
      {
        'sourceUrl': 'https://forum.example.com/t/2',
        'accessedAt': '2026-11-24',
        'claim': 'Forumda haftada on soru',
        'strength': 'strong',
      },
    ],
    'complaints': [
      {
        'sourceUrl': 'https://reviews.example.com/r',
        'accessedAt': '2026-11-25',
        'theme': 'Fiyat',
        'paraphrase': 'Teklif almak zor',
      },
    ],
  },
);

Finder _inSheet(Finder f) =>
    find.descendant(of: find.byType(BottomSheet), matching: f);

/// Öğeyi ekranın ortasına kaydırır: alt eylem çubuğu kenardaki öğeyi örter.
Future<void> _tap(WidgetTester tester, Finder f) async {
  final target = f.first;
  await tester.runAsync(
    () => Scrollable.ensureVisible(tester.element(target), alignment: 0.5),
  );
  await tester.pumpAndSettle();
  await tester.tap(target);
  await tester.pumpAndSettle();
}

Future<void> _push(WidgetTester tester, String path) async {
  unawaited(
    ProviderScope.containerOf(tester.element(find.byType(IdeasScreen)))
        .read(routerProvider)
        .push(path),
  );
  await tester.pumpAndSettle();
}

Future<String> _captureViaUi(
  WidgetTester tester,
  AppHarness h,
  String title,
  AppLocalizations l,
) async {
  await tester.tap(find.byTooltip(l.navCapture));
  await tester.pumpAndSettle();
  await tester.enterText(find.byKey(const ValueKey('capture-title')), title);
  await tester.pump();
  await tester.tap(find.text(l.captureSubmit));
  await tester.pumpAndSettle();
  final lists = (await tester.runAsync(h.repo.lists))!;
  return lists.pool.singleWhere((i) => i.title == title).id;
}

Future<void> _fillGo(WidgetTester tester, String rationale) async {
  await _tap(tester, find.byKey(const ValueKey('verdict-go')));
  await tester.ensureVisible(find.byKey(const ValueKey('decision-rationale')));
  await tester.enterText(
    find.byKey(const ValueKey('decision-rationale')),
    rationale,
  );
  await tester.ensureVisible(find.byKey(const ValueKey('decision-rejected')));
  await tester.enterText(
    find.byKey(const ValueKey('decision-rejected')),
    'Önce web sürümü',
  );
  await tester.pumpAndSettle();
}

void main() {
  final l = lookupAppLocalizations(const Locale('tr'));

  testWidgets(
    'uçtan uca: yakala, araştır, dosyayı kabul et, kanıt topla; Go fikri '
    'doğrulamaya aday yapar, olay kanıt özetini taşır, proje açılmaz',
    (tester) async {
      final h = AppHarness(_now);
      await h.pump(tester);

      // 1. Yakala, 24 saat bekle, araştırmaya al.
      final id = await _captureViaUi(tester, h, 'Kalem SDK', l);
      h.clock.advance(_day + const Duration(hours: 1));
      await _push(tester, '/fikir/$id');
      await _tap(tester, find.text(l.startResearch));
      expect(find.byType(BottomSheet), findsNothing);

      // 2. Ajan dosyayı gönderir (K7: yalnız öneri); kurucu kabul eder.
      h.clock.advance(const Duration(hours: 1));
      await tester.runAsync(
        () => h.briefs.submit(_briefWithEvidence(id), via: ImportVia.clipboard),
      );
      await tester.pumpAndSettle();
      await _tap(tester, find.widgetWithText(PrimaryButton, l.briefAccept));
      expect(find.text(l.briefAcceptedNotice), findsOneWidget);

      // 3. Kanıtlar dosyadan aktarılır.
      await _tap(tester, find.byKey(const ValueKey('evidence-import')));
      expect(find.text(l.evidenceSummary(3, 0, 7)), findsOneWidget);

      // 4. Çelişen bir kanıt elle girilir.
      await _tap(tester, find.byKey(const ValueKey('evidence-add')));
      await _tap(tester, _inSheet(find.text(l.evidenceContradicts)));
      await _tap(tester, _inSheet(find.text(l.evidenceStrength('medium'))));
      await tester.enterText(
        find.byKey(const ValueKey('evidence-claim')),
        'Ücretsiz paketler temel işaretlemeyi karşılıyor',
      );
      await tester.enterText(
        find.byKey(const ValueKey('evidence-source')),
        'Görüşme 2',
      );
      await tester.pump();
      await _tap(tester, _inSheet(find.text(l.evidenceSubmit)));
      expect(find.text(l.evidenceSummary(3, 1, 5)), findsOneWidget);

      // 5. Karar ekranı: özet, çelişen iddia, Go'nun anlamı ve not.
      await _tap(tester, find.widgetWithText(PrimaryButton, l.decide));
      expect(find.byType(DecisionScreen), findsOneWidget);
      expect(find.text(l.decisionEvidenceCounts(3, 1, 5)), findsOneWidget);
      expect(
        find.text('Ücretsiz paketler temel işaretlemeyi karşılıyor'),
        findsOneWidget,
      );
      expect(find.text(l.decisionEvidenceGoMeaning), findsOneWidget);
      await _fillGo(
        tester,
        'Talep güçlü; ücretsiz paketlerin eksiğini doğrulama deneyi ölçecek',
      );
      expect(find.text(l.decisionEvidenceContradictNote(1)), findsOneWidget);
      await _tap(tester, find.text(l.decisionSubmit));

      // Kural sayfası açılmaz: dosya kabul edilmiş, destekleyen kanıt var.
      expect(find.byType(BottomSheet), findsNothing);
      expect(find.byType(DecisionScreen), findsNothing);

      // 6. Fikir go; karar olayı kanıt özetini taşır; aşma yok.
      final idea = (await tester.runAsync(() => h.repo.watchIdea(id).first))!;
      expect(idea.status, IdeaStatus.go);
      final history = (await tester.runAsync(
        () => h.repo.watchHistory(id).first,
      ))!;
      final decided = history.lastWhere((e) => e.type == 'idea.decided');
      expect(decided.payload['verdict'], 'go');
      expect(decided.payload['evidence'], {
        'supports': 3,
        'contradicts': 1,
        'score': 5,
      });
      expect(history.where((e) => e.type == 'limit.overridden'), isEmpty);

      // 7. Proje kendiliğinden açılmaz; "Projeye dönüştür" görünür ama
      // dokunulmaz.
      await _push(tester, '/fikir/$id');
      expect(find.byType(IdeaDetailScreen), findsOneWidget);
      expect(find.byKey(const ValueKey('convert-to-project')), findsOneWidget);
      expect(h.team.createCalls, isEmpty);

      await h.dispose(tester);
    },
  );

  testWidgets(
    'uçtan uca: kanıtsız fikirde Go engellenir; gerekçeyle geçilir ve aşma '
    'olay kaydına yazılır',
    (tester) async {
      final h = AppHarness(_now.subtract(_day + const Duration(hours: 2)));
      final idea = await h.repo.capture(
        title: 'Mağaza uyum kiti',
        importance: Importance.medium,
      );
      h.clock.advance(_day + const Duration(hours: 1));
      expect(await h.repo.startResearch(idea.id), isA<Applied>());
      h.clock.advance(const Duration(hours: 1));
      final s = await h.briefs.submit(
        briefJson(idea.id),
        via: ImportVia.clipboard,
      ) as Submitted;
      await h.briefs.accept(s.suggestionId);
      await h.pump(tester);

      await _push(tester, '/fikir/${idea.id}/karar');
      expect(find.text(l.decisionEvidenceNone), findsOneWidget);
      await _fillGo(tester, 'Pazar penceresi kısa');
      await _tap(tester, find.text(l.decisionSubmit));

      // Engel: yalnız KANIT; karar yazılmadı.
      expect(_inSheet(find.text(l.ruleKanitTitle)), findsOneWidget);
      expect(find.text(l.ruleK3Title), findsNothing);
      final before = (await tester.runAsync(
        () => h.repo.watchIdea(idea.id).first,
      ))!;
      expect(before.status, IdeaStatus.researching);

      await tester.enterText(
        _inSheet(find.byType(TextField)),
        'Görüşmeler bu hafta; aday olarak işaretliyorum',
      );
      await tester.pumpAndSettle();
      await _tap(tester, find.text(l.ruleOverride));
      expect(find.byType(DecisionScreen), findsNothing);

      final after = (await tester.runAsync(
        () => h.repo.watchIdea(idea.id).first,
      ))!;
      expect(after.status, IdeaStatus.go);
      final history = (await tester.runAsync(
        () => h.repo.watchHistory(idea.id).first,
      ))!;
      final types = history.map((e) => e.type).toList();
      expect(types.sublist(types.length - 2), [
        'idea.decided',
        'limit.overridden',
      ]);
      expect(history[history.length - 2].payload['evidence'], {
        'supports': 0,
        'contradicts': 0,
        'score': 0,
      });
      expect(history.last.payload, {
        'rule': 'KANIT',
        'reason': 'Görüşmeler bu hafta; aday olarak işaretliyorum',
      });
      expect(h.team.createCalls, isEmpty);
      await h.dispose(tester);
    },
  );
}
